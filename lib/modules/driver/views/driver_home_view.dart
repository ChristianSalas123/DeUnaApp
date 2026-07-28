import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:go_router/go_router.dart';
import 'dart:async';
import '../../../../core/services/database_service.dart';
import '../../../../core/services/auth_service.dart';
import 'package:flutter_animate/flutter_animate.dart';

class DriverHomeView extends StatefulWidget {
  final String mode; // 'Chofer' o 'Repartidor'
  const DriverHomeView({super.key, this.mode = 'Chofer'});

  @override
  State<DriverHomeView> createState() => _DriverHomeViewState();
}

class _DriverHomeViewState extends State<DriverHomeView> {
  final MapController _mapController = MapController();
  final LatLng _initialCenter = const LatLng(-12.046374, -77.042793);
  bool _isOnline = false;
  bool _isIntercityMode = false;
  String _driverCategory = 'Taxi'; // Default, we will fetch it
  bool _isLoadingCategory = true;
  final Set<String> _ignoredRequests = {};
  Timer? _refreshTimer;
  Stream<List<Map<String, dynamic>>>? _requestsStream;

  @override
  void initState() {
    super.initState();
    _updateStream();
    _loadDriverCategory();
    _refreshTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  void _updateStream() {
    if (widget.mode == 'Repartidor') {
      _requestsStream = DatabaseService().getAvailableCourierRequests();
    } else {
      if (_isIntercityMode) {
        _requestsStream = DatabaseService().getAvailableIntercityRequests();
      } else {
        _requestsStream = DatabaseService().getAvailableRides(_driverCategory);
      }
    }
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    _mapController.dispose();
    super.dispose();
  }

  Future<void> _loadDriverCategory() async {
    final user = AuthService().currentUser;
    if (user != null) {
      final vehicle = await DatabaseService().getDriverVehicle(user.id, mode: widget.mode);
      if (vehicle == null) {
        if (mounted) {
          context.push('/driver/vehicle_registration', extra: widget.mode);
        }
      } else {
        if (mounted) {
          setState(() {
            _driverCategory = vehicle['category'] ?? 'Taxi';
            _isLoadingCategory = false;
            _updateStream();
          });
        }
      }
    } else {
      if (mounted) setState(() => _isLoadingCategory = false);
    }
  }

  void _removeRequest(String id) {
    if (mounted) {
      setState(() {
        _ignoredRequests.add(id);
      });
    }
  }

  void _showOfferDialog(Map<String, dynamic> request) {
    final TextEditingController offerController = TextEditingController(text: request['offer_price'].toString().replaceAll(RegExp(r'[^0-9.]'), ''));
    showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.all(24.0).copyWith(bottom: MediaQuery.of(context).viewInsets.bottom + 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Contraofertar', style: TextStyle(color: Theme.of(context).colorScheme.onSurface, fontSize: 20, fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              TextField(
                controller: offerController,
                keyboardType: TextInputType.number,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 40, fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.onSurface),
                decoration: const InputDecoration(
                  prefixText: 'S/ ',
                  prefixStyle: TextStyle(fontSize: 24, color: Colors.grey),
                  enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Colors.grey)),
                  focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: Colors.blue)),
                ),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: const BorderSide(color: Colors.white),
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                      child: const Text('Cancelar'),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.pop(context);
                        _submitOffer(request, 'S/ ${offerController.text}');
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blue,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                      child: const Text('Enviar Oferta'),
                    ),
                  ),
                ],
              )
            ],
          ),
        );
      },
    );
  }

  void _submitOffer(Map<String, dynamic> request, String price) async {
    final currentUser = AuthService().currentUser;
    if (currentUser == null) return;
    
    // Mostramos dialogo de espera
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return AlertDialog(
          backgroundColor: Theme.of(context).colorScheme.surface,
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(color: Theme.of(context).primaryColor),
              const SizedBox(height: 16),
              Text('Esperando respuesta de ${request['userName']}...', style: TextStyle(color: Theme.of(context).colorScheme.onSurface)),
              const SizedBox(height: 16),
              TextButton(
                onPressed: () => Navigator.pop(context), // cancelar espera visual
                child: const Text('Ocultar', style: TextStyle(color: Colors.grey)),
              )
            ],
          ),
        );
      },
    );

    try {
      if (widget.mode == 'Repartidor') {
        await DatabaseService().createCourierOffer(
          requestId: request['id'],
          driverUid: currentUser.id,
          offerPrice: price,
        );
        // Escuchar el estado de su propia oferta
        StreamSubscription? sub;
        sub = DatabaseService().listenToDriverCourierOfferStatus(request['id'], currentUser.id).listen((data) {
          if (data.isNotEmpty) {
            final status = data.first['status'];
            if (status == 'ACCEPTED') {
              sub?.cancel();
              if (mounted) {
                Navigator.pop(context); // cerrar dialogo de espera
                context.push('/driver/active', extra: request);
              }
            } else if (status == 'REJECTED') {
              sub?.cancel();
              if (mounted) {
                Navigator.pop(context); // cerrar dialogo
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Tu oferta fue rechazada')));
              }
            }
          }
        });
      } else if (_isIntercityMode) {
        await DatabaseService().createIntercityOffer(
          requestId: request['id'],
          driverUid: currentUser.id,
          offerPrice: price,
        );
        if (request['timing'] == 'Programar') {
          await DatabaseService().createNotification(
            uid: request['uid'],
            title: '¡Nueva Oferta de Viaje!',
            message: 'Un conductor ha enviado una contraoferta para tu viaje programado.',
            category: 'intercity',
            referenceId: request['id'],
          );
        }
        StreamSubscription? sub;
        sub = DatabaseService().listenToDriverIntercityOfferStatus(request['id'], currentUser.id).listen((data) {
          if (data.isNotEmpty) {
            final status = data.first['status'];
            if (status == 'ACCEPTED') {
              sub?.cancel();
              if (mounted) {
                Navigator.pop(context);
                if (request['timing'] == 'Ahora') {
                  request['is_intercity'] = true;
                  context.push('/driver/active', extra: request);
                } else {
                  context.push('/intercity/active', extra: request);
                }
              }
            } else if (status == 'REJECTED') {
              sub?.cancel();
              if (mounted) {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Tu oferta fue rechazada')));
              }
            }
          }
        });
      } else {
        await DatabaseService().createRideOffer(
          requestId: request['id'],
          driverUid: currentUser.id,
          offerPrice: price,
        );

        // Escuchar el estado de su propia oferta
        StreamSubscription? sub;
        sub = DatabaseService().listenToDriverOfferStatus(request['id'], currentUser.id).listen((data) {
          if (data.isNotEmpty) {
            final status = data.first['status'];
            if (status == 'ACCEPTED') {
              sub?.cancel();
              if (mounted) {
                Navigator.pop(context); // cerrar dialogo de espera
                context.push('/driver/active', extra: request);
              }
            } else if (status == 'REJECTED') {
              sub?.cancel();
              if (mounted) {
                Navigator.pop(context); // cerrar dialogo
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Tu oferta fue rechazada')));
              }
            }
          }
        });
      }
    } catch (e) {
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error al ofertar: $e')));
      }
    }
  }

  void _acceptRide(Map<String, dynamic> request) {
    // Aceptar viaje directamente manda la oferta con el precio original
    _submitOffer(request, request['offer_price'] ?? 'S/ 0.0');
  }

  Widget _buildRequestCard(Map<String, dynamic> request) {
    // Parse values from Supabase DB
    final id = request['id'].toString();
    final origin = request['origin'] ?? 'Desconocido';
    final dest = request['destination'] ?? 'Desconocido';
    final priceStr = request['offer_price'] ?? 'S/ 0.0';
    
    return Dismissible(
      key: Key(id),
      direction: DismissDirection.horizontal,
      onDismissed: (direction) {
        _removeRequest(id);
      },
      background: Container(
        color: Colors.red,
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: const Icon(Icons.delete, color: Colors.white),
      ),
      secondaryBackground: Container(
        color: Colors.red,
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: const Icon(Icons.delete, color: Colors.white),
      ),
      child: FutureBuilder<Map<String, dynamic>?>(
        future: DatabaseService().getUserProfile(request['uid'] ?? ''),
        builder: (context, userSnapshot) {
          final clientName = userSnapshot.data?['name'] ?? 'Cliente';
          final profileUrl = userSnapshot.data?['profile_url'];
          // Agregamos el userName al request para pasarlo a active_ride_view
          request['userName'] = clientName;
          if (profileUrl != null) request['profile_url'] = profileUrl;
          
          return Card(
        margin: const EdgeInsets.only(bottom: 12),
        color: Theme.of(context).colorScheme.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        elevation: 2,
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Icon(widget.mode == 'Repartidor' ? Icons.local_shipping : (_isIntercityMode ? Icons.directions_bus : Icons.directions_car), color: widget.mode == 'Repartidor' ? Colors.orange : Theme.of(context).primaryColor, size: 20)
                          .animate(onPlay: (c) => c.repeat(reverse: true))
                          .scaleXY(end: 1.1, duration: 800.ms),
                      const SizedBox(width: 8),
                      Text(widget.mode == 'Repartidor' ? 'Envío Solicitado' : (_isIntercityMode ? 'Viaje Interprovincial' : 'Viaje Solicitado'), style: TextStyle(color: widget.mode == 'Repartidor' ? Colors.orange : Theme.of(context).primaryColor, fontWeight: FontWeight.bold)),
                    ],
                  ),
                  const Text('Nuevo', style: TextStyle(color: Colors.green, fontSize: 12)).animate().fadeIn().moveY(begin: -5),
                ],
              ),
              const Divider(color: Colors.grey),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 16,
                        backgroundColor: Colors.grey,
                        backgroundImage: profileUrl != null ? NetworkImage(profileUrl) : null,
                        child: profileUrl == null ? const Icon(Icons.person, color: Colors.white, size: 20) : null,
                      ),
                      const SizedBox(width: 8),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(clientName, style: TextStyle(color: Theme.of(context).colorScheme.onSurface, fontWeight: FontWeight.bold)),
                          const Row(
                            children: [
                              Icon(Icons.star, color: Colors.amber, size: 14),
                              SizedBox(width: 4),
                              Text('Nuevo', style: TextStyle(color: Colors.grey, fontSize: 12)),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                  Text(
                    priceStr,
                    style: TextStyle(color: Theme.of(context).primaryColor, fontSize: 24, fontWeight: FontWeight.bold),
                  ).animate().scale(delay: 200.ms, curve: Curves.easeOutBack),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  const Icon(Icons.my_location, color: Colors.blue, size: 16),
                  const SizedBox(width: 8),
                  Expanded(child: Text(origin, style: TextStyle(color: Theme.of(context).colorScheme.onSurface, fontSize: 14), maxLines: 1, overflow: TextOverflow.ellipsis)),
                ],
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  const Icon(Icons.location_on, color: Colors.red, size: 16),
                  const SizedBox(width: 8),
                  Expanded(child: Text(dest, style: TextStyle(color: Theme.of(context).colorScheme.onSurface, fontSize: 14), maxLines: 1, overflow: TextOverflow.ellipsis)),
                ],
              ),
              if (_isIntercityMode && request['timing'] == 'Programar' && request['travel_date'] != null) ...[
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(Icons.calendar_month, color: Colors.amber, size: 16),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Fecha: ${request['travel_date'].split('T').first} ${request['travel_date'].split('T').last.substring(0, 5)}', 
                        style: TextStyle(color: Theme.of(context).colorScheme.onSurface, fontSize: 14), 
                        maxLines: 1, 
                        overflow: TextOverflow.ellipsis
                      )
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 16),
              if (widget.mode == 'Repartidor') ...[
                if (request['package_details'] != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8.0),
                    child: Row(
                      children: [
                        const Icon(Icons.inventory_2, color: Colors.orange, size: 16),
                        const SizedBox(width: 8),
                        Expanded(child: Text(request['package_details'], style: const TextStyle(color: Colors.grey, fontSize: 14))),
                      ],
                    ),
                  ),
                if (request['recipient_name'] != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16.0),
                    child: Row(
                      children: [
                        const Icon(Icons.person_pin, color: Colors.orange, size: 16),
                        const SizedBox(width: 8),
                        Expanded(child: Text('${request['recipient_name']} - ${request['recipient_phone'] ?? ''}', style: const TextStyle(color: Colors.grey, fontSize: 14))),
                      ],
                    ),
                  ),
                if (request['package_photo_url'] != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16.0),
                    child: GestureDetector(
                      onTap: () {
                        showDialog(
                          context: context,
                          builder: (ctx) => Dialog(
                            child: Stack(
                              children: [
                                Image.network(request['package_photo_url']),
                                Positioned(
                                  right: 8,
                                  top: 8,
                                  child: IconButton(
                                    icon: const Icon(Icons.close, color: Colors.black, size: 30),
                                    onPressed: () => Navigator.pop(ctx),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                      child: Row(
                        children: [
                          const Icon(Icons.image, color: Colors.orange, size: 16),
                          const SizedBox(width: 8),
                          const Text('Ver foto del paquete', style: TextStyle(color: Colors.orange, decoration: TextDecoration.underline)),
                          const SizedBox(width: 8),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: Image.network(request['package_photo_url'], width: 40, height: 40, fit: BoxFit.cover),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => _removeRequest(request['id'].toString()),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Theme.of(context).colorScheme.onSurface,
                        side: BorderSide(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.5)),
                      ),
                      child: const Text('Ignorar'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {
                        _showOfferDialog(request);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blue,
                        foregroundColor: Colors.white,
                      ),
                      child: const Text('Enviar Oferta'),
                    ),
                  ),
                  if (!(_isIntercityMode && request['timing'] == 'Programar')) ...[
                    const SizedBox(width: 8),
                    Expanded(
                      flex: 2,
                      child: ElevatedButton(
                        onPressed: () => _acceptRide(request),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Theme.of(context).primaryColor,
                          foregroundColor: Colors.white,
                        ),
                        child: const Text('Aceptar', style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      );
      },
    ),
  );
}

  List<Marker> _buildMarkers(List<Map<String, dynamic>> requests) {
    final markers = <Marker>[
      Marker(
        point: _initialCenter, // Posición central o inicial por defecto
        width: 40,
        height: 40,
        child: const Icon(Icons.location_on, color: Colors.green, size: 40),
      )
    ];

    // Mostrar usuarios en búsqueda (solicitudes pendientes)
    for (final req in requests) {
      if (req['status'] == 'SEARCHING' || req['status'] == 'PENDING') {
        final lat = req['origin_lat'];
        final lng = req['origin_lng'];
        if (lat != null && lng != null) {
          markers.add(
            Marker(
              point: LatLng((lat as num).toDouble(), (lng as num).toDouble()),
              width: 30,
              height: 30,
              child: const Icon(Icons.person_pin_circle, color: Colors.blue, size: 30),
            )
          );
        }
      }
    }

    return markers;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const CircleAvatar(
            backgroundColor: Colors.white,
            child: Icon(Icons.arrow_back, color: Colors.black, size: 20),
          ),
          onPressed: () {
            context.go('/home'); // Volver al modo usuario
          },
        ),
        actions: [
          StreamBuilder<int>(
            stream: DatabaseService().getUnreadNotificationsCount(AuthService().currentUser?.id ?? ''),
            builder: (context, snapshot) {
              final unreadCount = snapshot.data ?? 0;
              return Stack(
                alignment: Alignment.center,
                children: [
                  Container(
                    margin: const EdgeInsets.only(right: 8),
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                    child: IconButton(
                      icon: const Icon(Icons.notifications, color: Colors.black, size: 20)
                          .animate(onPlay: (c) => c.repeat(reverse: true))
                          .scaleXY(end: 1.1, duration: 1000.ms),
                      onPressed: () => context.push('/profile/notifications'),
                      constraints: const BoxConstraints(),
                      padding: const EdgeInsets.all(8),
                    ),
                  ),
                  if (unreadCount > 0)
                    Positioned(
                      right: 4,
                      top: 4,
                      child: Container(
                        padding: const EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          color: Colors.red,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        constraints: const BoxConstraints(
                          minWidth: 16,
                          minHeight: 16,
                        ),
                        child: Text(
                          '$unreadCount',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
          Padding(
            padding: const EdgeInsets.only(right: 16.0),
            child: Switch(
              value: _isOnline,
              activeColor: Colors.green,
              onChanged: (val) async {
                if (val) {
                  // Ir a LocationPicker
                  final result = await context.push<LatLng>('/driver/location_picker');
                  if (result != null) {
                    setState(() {
                      _isOnline = true;
                      // Update markers could be done here if needed
                    });
                  }
                } else {
                  setState(() {
                    _isOnline = false;
                  });
                }
              },
            ),
          ),
        ],
      ),
      body: _requestsStream == null 
        ? const Center(child: CircularProgressIndicator()) 
        : StreamBuilder<List<Map<String, dynamic>>>(
            stream: _requestsStream,
            builder: (context, snapshot) {
              final rawRequests = snapshot.data ?? [];
              
              return Stack(
                children: [
                  FlutterMap(
                    mapController: _mapController,
                    options: MapOptions(
                      initialCenter: _initialCenter,
                      initialZoom: 14.0,
                    ),
                    children: [
                      TileLayer(
                        urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                        userAgentPackageName: 'com.duna.app',
                      ),
                      MarkerLayer(markers: _buildMarkers(rawRequests)),
                    ],
                  ),
          
          // Indicador de conexión
          Positioned(
            top: 50,
            left: 0,
            right: 0,
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                decoration: BoxDecoration(
                  color: _isOnline ? Colors.green : Colors.grey.shade800,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Text(
                  _isOnline ? 'CONECTADO - MODO ${widget.mode.toUpperCase()}' : 'DESCONECTADO',
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ),

          // Bottom Sheet de Solicitudes
          if (_isOnline)
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: Container(
                height: MediaQuery.of(context).size.height * 0.55,
                decoration: BoxDecoration(
                  color: Theme.of(context).scaffoldBackgroundColor,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                  boxShadow: const [
                    BoxShadow(color: Colors.black12, blurRadius: 10, offset: Offset(0, -5)),
                  ],
                ),
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey, borderRadius: BorderRadius.circular(2))),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Solicitudes Cercanas', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.onSurface)),
                        Icon(Icons.refresh, color: Colors.grey),
                      ],
                    ),
                    const SizedBox(height: 16),
                    if (widget.mode == 'Chofer')
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12.0),
                        child: Row(
                          children: [
                            Expanded(
                              child: ChoiceChip(
                                label: const Text('Urbanos'),
                                selected: !_isIntercityMode,
                                onSelected: (val) {
                                  if (val) {
                                    setState(() {
                                      _isIntercityMode = false;
                                      _updateStream();
                                    });
                                  }
                                },
                                selectedColor: Colors.blue.withOpacity(0.3),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: ChoiceChip(
                                label: const Text('Interprovinciales'),
                                selected: _isIntercityMode,
                                onSelected: (val) {
                                  if (val) {
                                    setState(() {
                                      _isIntercityMode = true;
                                      _updateStream();
                                    });
                                  }
                                },
                                selectedColor: Colors.blue.withOpacity(0.3),
                              ),
                            ),
                          ],
                        ),
                      ),
                    Expanded(
                      child: _isLoadingCategory || _requestsStream == null
                        ? const Center(child: CircularProgressIndicator())
                        : StreamBuilder<List<Map<String, dynamic>>>(
                        stream: _requestsStream,
                        builder: (context, snapshot) {
                          if (snapshot.connectionState == ConnectionState.waiting) {
                            return const Center(child: CircularProgressIndicator());
                          }

                          if (snapshot.hasError) {
                            return Center(
                              child: Padding(
                                padding: const EdgeInsets.all(16.0),
                                child: Text('Error al cargar datos: ${snapshot.error}', style: const TextStyle(color: Colors.red), textAlign: TextAlign.center),
                              ),
                            );
                          }
                          
                          // Ya tenemos los rawRequests del StreamBuilder superior
                          final requests = rawRequests.where((r) {
                            if (r['status'] != 'SEARCHING' && r['status'] != 'PENDING') return false;
                            if (_ignoredRequests.contains(r['id'].toString())) return false;
                            
                            // Ignorar solicitudes mayores a 60 segundos
                            if (r['created_at'] != null) {
                              final created = DateTime.tryParse(r['created_at'].toString());
                              if (created != null) {
                                final diff = DateTime.now().difference(created).inSeconds;
                                // Si es mayor a 60 segundos y NO es un viaje interprovincial programado, se oculta
                                if (diff > 60 && r['timing'] != 'Programar') {
                                  return false;
                                }
                              }
                            }
                            
                            return true;
                          }).toList();
                          
                          if (requests.isEmpty) {
                            return const Center(child: Text('No hay solicitudes nuevas', style: TextStyle(color: Colors.grey)));
                          }
                          
                          return ListView.builder(
                            padding: EdgeInsets.zero,
                            itemCount: requests.length,
                            itemBuilder: (context, index) {
                              return _buildRequestCard(requests[index]);
                            },
                          );
                        }
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      );
    }),
    );
  }
}
