import 'dart:async';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../../../../core/services/database_service.dart';

class SearchingView extends StatefulWidget {
  final int? rideId;
  const SearchingView({super.key, this.rideId});

  @override
  State<SearchingView> createState() => _SearchingViewState();
}

class _SearchingViewState extends State<SearchingView> with SingleTickerProviderStateMixin {
  late AnimationController _radarController;
  int _secondsPassed = 0;
  bool _showColdZoneModal = false;
  bool _autoAcceptFirst = false;
  StreamSubscription? _offersSubscription;
  List<Map<String, dynamic>> _offers = [];
  final Map<String, Map<String, dynamic>> _vehicleData = {};
  final Map<String, Map<String, dynamic>> _driverProfiles = {};
  bool _isBottomSheetOpen = false;

  @override
  void initState() {
    super.initState();
    _radarController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();

    _startTimer();

    
    if (widget.rideId != null) {
      _offersSubscription = DatabaseService().listenToRideOffers(widget.rideId!).listen((data) async {
        if (!mounted) return;

        setState(() {
          _offers = data;
        });

        // Fetch vehicle info
          for (var offer in data) {
            final driverUid = offer['driver_uid'];
            if (driverUid != null) {
              if (!_vehicleData.containsKey(driverUid)) {
                final vehicle = await DatabaseService().getDriverVehicle(driverUid, mode: 'Chofer');
                if (mounted && vehicle != null) {
                  setState(() => _vehicleData[driverUid] = vehicle);
                }
              }
              if (!_driverProfiles.containsKey(driverUid)) {
                final profile = await DatabaseService().getUserProfile(driverUid);
                if (mounted && profile != null) {
                  setState(() => _driverProfiles[driverUid] = profile);
                }
              }
            }
          }

        if (_offers.isNotEmpty) {
          if (_autoAcceptFirst) {
            _acceptOffer(_offers.first);
          } else {
            _showOffersBottomSheet();
          }
        }
      });
    }
  }

  void _acceptOffer(Map<String, dynamic> offer) async {
    _offersSubscription?.cancel();
    _timer?.cancel();
    
    // Update the offer status
    await DatabaseService().updateRideOfferStatus(offer['id'], 'ACCEPTED');
    // Update the ride status
    await DatabaseService().acceptRide(widget.rideId!, offer['driver_uid'], offer['offer_price']);
    
    // Rechazar las demás ofertas
    for (var o in _offers) {
      if (o['id'] != offer['id']) {
        await DatabaseService().updateRideOfferStatus(o['id'], 'REJECTED');
      }
    }

    if (mounted) {
      if (_isBottomSheetOpen) {
        Navigator.pop(context); // Cerrar bottom sheet
      }
      context.push('/ride/active', extra: offer);
    }
  }

  void _showOffersBottomSheet() {
    if (_isBottomSheetOpen) return;
    _isBottomSheetOpen = true;

    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1E1E1E),
      barrierColor: Colors.black.withOpacity(0.5),
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setModalState) {
            // Se puede actualizar la lista en tiempo real
            final offersList = _offers;
            
            return Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: 16),
                      decoration: BoxDecoration(color: Colors.grey, borderRadius: BorderRadius.circular(2)),
                    ),
                  ),
                  const Text('Ofertas recibidas', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 16),
                  if (offersList.isEmpty)
                    const Text('Esperando ofertas...', style: TextStyle(color: Colors.grey)),
                  ...offersList.map((offer) {
                    final driverUid = offer['driver_uid'];
                    final vehicle = _vehicleData[driverUid];
                    final profile = _driverProfiles[driverUid];
                    final profileUrl = profile?['profile_url'];
                    final driverName = profile?['name'] ?? 'Conductor';
                    
                    return Card(
                      color: const Color(0xFF2C2C2C),
                      margin: const EdgeInsets.only(bottom: 12),
                      child: ListTile(
                        leading: profileUrl != null
                            ? CircleAvatar(
                                backgroundImage: NetworkImage(profileUrl),
                                radius: 24,
                              )
                            : const CircleAvatar(backgroundColor: Colors.grey, child: Icon(Icons.person, color: Colors.white)),
                        title: Text(driverName, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('4.8 ⭐ • A 2 min', style: TextStyle(color: Colors.grey, fontSize: 12)),
                            if (vehicle != null)
                              Text('${vehicle['model']} • ${vehicle['plate']}', style: const TextStyle(color: Colors.blueAccent, fontSize: 12)),
                          ],
                        ),
                        trailing: Text(offer['offer_price'], style: const TextStyle(color: Colors.greenAccent, fontSize: 20, fontWeight: FontWeight.bold)),
                        onTap: () {
                          _acceptOffer(offer);
                        },
                      ),
                    );
                  }).toList(),
                  const SizedBox(height: 16),
                ],
              ),
            );
          },
        );
      },
    ).whenComplete(() {
      _isBottomSheetOpen = false;
    });
  }

  Timer? _timer;

  void _startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (mounted) {
        setState(() {
          _secondsPassed++;
        });
        if (_secondsPassed == 60) {
          _showTimeoutOptions();
        }
      }
    });
  }

  void _showTimeoutOptions() {
    // Opciones en caso de demora (simplificado)
    if (Navigator.canPop(context)) {
      Navigator.pop(context);
    }
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return AlertDialog(
          backgroundColor: const Color(0xFF1E1E1E),
          title: const Text('Búsqueda prolongada', style: TextStyle(color: Colors.white)),
          content: const Text(
            'Los conductores están tardando en responder. ¿Deseas seguir esperando o cancelar?',
            style: TextStyle(color: Colors.grey),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context); // Cierra dialog
                context.pop(); // Vuelve atrás (cancela)
              },
              child: const Text('Cancelar', style: TextStyle(color: Colors.red)),
            ),
            ElevatedButton(
              onPressed: () {
                if (widget.rideId != null) {
                  DatabaseService().refreshRequestTime(widget.rideId!, 'ride');
                }
                Navigator.pop(context);
              },
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFFFD700)),
              child: const Text('Seguir esperando', style: TextStyle(color: Colors.black)),
            ),
          ],
        );
      }
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    _offersSubscription?.cancel();
    _radarController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // Fondo del mapa
          FlutterMap(
            options: const MapOptions(
              initialCenter: LatLng(-12.046374, -77.042793), // Lima default
              initialZoom: 14.0,
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.duna.app',
              ),
              MarkerLayer(
                markers: _driverProfiles.entries.map((entry) {
                  final profile = entry.value;
                  final lat = profile['current_lat'];
                  final lng = profile['current_lng'];
                  if (lat != null && lng != null) {
                    return Marker(
                      point: LatLng((lat as num).toDouble(), (lng as num).toDouble()),
                      width: 40,
                      height: 40,
                      child: const Icon(Icons.directions_car, color: Colors.blue, size: 40),
                    );
                  }
                  return null;
                }).whereType<Marker>().toList(),
              ),
            ],
          ),
          Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ScaleTransition(
                  scale: _radarController,
                  child: Container(
                    width: 200,
                    height: 200,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.blue.withOpacity(0.2),
                    ),
                  ),
                ),
                const SizedBox(height: 32),
                Text('Buscando conductor... $_secondsPassed s', style: const TextStyle(fontSize: 18)),
                if (_secondsPassed > 10)
                  const Padding(
                    padding: EdgeInsets.only(top: 8.0),
                    child: Text('Esto está tomando un poco más de lo usual', style: TextStyle(color: Colors.grey)),
                  )
              ],
            ),
          ),
          Positioned(
            bottom: 30,
            left: 16,
            right: 16,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ElevatedButton(
                  onPressed: () {
                    setState(() {
                      _autoAcceptFirst = true;
                    });
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Se aceptará la primera oferta automáticamente')));
                    
                    if (_offers.isNotEmpty) {
                      _acceptOffer(_offers.first);
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _autoAcceptFirst ? Colors.green : const Color(0xFF1E1E1E),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    side: BorderSide(color: _autoAcceptFirst ? Colors.green : const Color(0xFFFFD700)),
                  ),
                  child: Text(
                    _autoAcceptFirst ? 'Auto-aceptar activado' : 'Aceptar el 1er vehículo más cercano',
                    style: TextStyle(color: _autoAcceptFirst ? Colors.white : const Color(0xFFFFD700), fontWeight: FontWeight.bold),
                    textAlign: TextAlign.center,
                  ),
                ),
                const SizedBox(height: 12),
                ElevatedButton(
                  onPressed: () {
                    context.pop();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  child: const Text('Cancelar Búsqueda', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          )
        ],
      ),
    );
  }
}
