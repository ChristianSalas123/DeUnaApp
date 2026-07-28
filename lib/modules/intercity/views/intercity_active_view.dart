import 'dart:async';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../../../../core/services/database_service.dart';
import '../../../../core/services/auth_service.dart';
import '../../../../core/services/chat_overlay_manager.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class IntercityActiveView extends StatefulWidget {
  final Map<String, dynamic>? requestData;
  const IntercityActiveView({super.key, this.requestData});

  @override
  State<IntercityActiveView> createState() => _IntercityActiveViewState();
}

class _IntercityActiveViewState extends State<IntercityActiveView> {
  StreamSubscription? _requestSubscription;
  Map<String, dynamic>? _vehicle;
  Map<String, dynamic>? _driverProfile;
  String _status = 'ACCEPTED';
  bool _isLoading = false;
  StreamSubscription? _messagesSubscription;
  int _unreadCount = 0;

  @override
  void initState() {
    super.initState();
    if (widget.requestData != null) {
      final requestId = widget.requestData!['id'] as int;
      final driverUid = widget.requestData!['driver_uid'] as String?;
      
      if (driverUid != null) {
        DatabaseService().getDriverVehicle(driverUid, mode: 'Chofer').then((vehicle) {
          if (mounted && vehicle != null) {
            setState(() => _vehicle = vehicle);
          }
        });
        DatabaseService().getUserProfile(driverUid).then((profile) {
          if (mounted && profile != null) {
            setState(() => _driverProfile = profile);
          }
        });
      }

      _requestSubscription = DatabaseService().listenToIntercityRequest(requestId).listen((data) {
        if (data.isNotEmpty) {
          final request = data.first;
          setState(() {
            _status = request['status'] ?? 'ACCEPTED';
          });
          
          final streamDriverUid = request['driver_uid'] as String?;
          if (streamDriverUid != null && _driverProfile == null) {
            DatabaseService().getDriverVehicle(streamDriverUid, mode: 'Chofer').then((vehicle) {
              if (mounted && vehicle != null) setState(() => _vehicle = vehicle);
            });
            DatabaseService().getDriverVehicle(streamDriverUid, mode: 'Repartidor').then((vehicle) {
              if (mounted && vehicle != null && _vehicle == null) setState(() => _vehicle = vehicle);
            });
            DatabaseService().getUserProfile(streamDriverUid).then((profile) {
              if (mounted && profile != null) setState(() => _driverProfile = profile);
            });
          }
          
          if (request['status'] == 'COMPLETED') {
            _requestSubscription?.cancel();
            if (mounted) {
              context.push('/ride/rating', extra: widget.requestData);
            }
          }
        }
      });

      final currentUser = Supabase.instance.client.auth.currentUser;
      if (currentUser != null) {
        _messagesSubscription = DatabaseService().getMessages(requestId, 'ride').listen((msgs) {
          final unread = msgs.where((m) => m['receiver_uid'] == currentUser.id && m['is_read'] == false).toList();
          if (mounted) {
            setState(() => _unreadCount = unread.length);
          }

          if (unread.isNotEmpty && !ChatOverlayManager().isMinimized.value && ChatOverlayManager().activeSession.value == null) {
            if (_driverProfile != null) {
              ChatOverlayManager().openChat(
                referenceId: requestId,
                category: 'ride',
                otherUserId: _driverProfile!['id'],
                otherUserName: _driverProfile!['name'] ?? 'Conductor',
                otherUserPhoto: _driverProfile!['profile_url'],
                reason: 'Viaje Interprovincial',
              );
              
              if (widget.requestData?['timing'] == 'Programar') {
                if (mounted) context.go('/home');
              }
            }
          }
        });
      }
    }
  }

  @override
  void dispose() {
    _requestSubscription?.cancel();
    _messagesSubscription?.cancel();
    super.dispose();
  }

  Future<void> _finishRide() async {
    if (widget.requestData == null) {
      context.go('/home');
      return;
    }

    setState(() => _isLoading = true);
    try {
      final requestId = widget.requestData!['id'] as int;
      await DatabaseService().updateIntercityStatus(requestId, 'COMPLETED');
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
        setState(() => _isLoading = false);
      }
    }
  }

  String _getStatusText() {
    switch (_status) {
      case 'ACCEPTED': return 'El chofer está en camino o preparándose';
      case 'ARRIVED': return 'El chofer te está esperando';
      case 'IN_PROGRESS': return 'En viaje interprovincial';
      case 'COMPLETED': return 'Llegaste a tu destino';
      default: return 'Esperando...';
    }
  }

  double _getProgressValue() {
    switch (_status) {
      case 'ACCEPTED': return 0.3;
      case 'ARRIVED': return 0.5;
      case 'IN_PROGRESS': return 0.8;
      case 'COMPLETED': return 1.0;
      default: return 0.1;
    }
  }

  @override
  Widget build(BuildContext context) {
    final driverName = _driverProfile?['name'] ?? 'Conductor Asignado';
    final rating = (_driverProfile?['rating'] as num?)?.toStringAsFixed(1) ?? 'Nuevo';
    
    return Scaffold(
      body: Stack(
        children: [
          // Fondo del mapa
          if (widget.requestData != null && 
              widget.requestData!['origin_lat'] != null && 
              widget.requestData!['origin_lng'] != null &&
              widget.requestData!['dest_lat'] != null &&
              widget.requestData!['dest_lng'] != null)
            FlutterMap(
              options: MapOptions(
                initialCenter: LatLng(
                  widget.requestData!['origin_lat'],
                  widget.requestData!['origin_lng'],
                ),
                initialZoom: 13.0,
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.duna.app',
                ),
                PolylineLayer(
                  polylines: [
                    Polyline(
                      points: [
                        LatLng(widget.requestData!['origin_lat'], widget.requestData!['origin_lng']),
                        LatLng(widget.requestData!['dest_lat'], widget.requestData!['dest_lng']),
                      ],
                      strokeWidth: 4.0,
                      color: Colors.blue.shade800,
                    ),
                  ],
                ),
                MarkerLayer(
                  markers: [
                    Marker(
                      point: LatLng(widget.requestData!['origin_lat'], widget.requestData!['origin_lng']),
                      width: 40,
                      height: 40,
                      child: const Icon(Icons.location_pin, color: Colors.yellow, size: 40),
                    ),
                    Marker(
                      point: LatLng(widget.requestData!['dest_lat'], widget.requestData!['dest_lng']),
                      width: 40,
                      height: 40,
                      child: const Icon(Icons.location_pin, color: Colors.green, size: 40),
                    ),
                  ],
                ),
              ],
            )
          else
            Container(color: Colors.grey[300]),
          // Tarjeta superior (Progreso)
          Positioned(
            top: 50,
            left: 16,
            right: 16,
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    Text(_getStatusText(), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black)),
                    const SizedBox(height: 8),
                    LinearProgressIndicator(value: _getProgressValue()),
                  ],
                ),
              ),
            ),
          ),
          // Botón SOS permanente
          Positioned(
            top: 150,
            right: 16,
            child: FloatingActionButton(
              heroTag: 'sos_btn',
              onPressed: () {},
              backgroundColor: Colors.red,
              child: const Icon(Icons.sos, color: Colors.white),
            ),
          ),
          // Tarjeta inferior (Info Conductor)
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Card(
              margin: EdgeInsets.zero,
              shape: const RoundedRectangleBorder(
                borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ListTile(
                      leading: _driverProfile != null && _driverProfile!['profile_url'] != null
                          ? CircleAvatar(
                              backgroundImage: NetworkImage(_driverProfile!['profile_url']),
                              radius: 24,
                            )
                          : const CircleAvatar(child: Icon(Icons.person)),
                      title: Text('$driverName - $rating ★', style: const TextStyle(color: Colors.black)),
                      subtitle: _vehicle != null  
                          ? Text('${_vehicle!['model']} • Placa: ${_vehicle!['plate']}', style: const TextStyle(color: Colors.grey))
                          : const Text('Buscando detalles del vehículo...', style: TextStyle(color: Colors.grey)),
                      trailing: const Icon(Icons.directions_bus, size: 40, color: Colors.blue),
                    ),
                    const Divider(),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        IconButton(icon: const Icon(Icons.call, color: Colors.green), onPressed: () {}),
                        Stack(
                          clipBehavior: Clip.none,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.chat, color: Colors.blue), 
                              onPressed: () {
                                if (_driverProfile != null && widget.requestData?['id'] != null) {
                                  ChatOverlayManager().openChat(
                                    referenceId: widget.requestData!['id'],
                                    category: 'ride',
                                    otherUserId: _driverProfile!['id'],
                                    otherUserName: _driverProfile!['name'] ?? 'Conductor',
                                    otherUserPhoto: _driverProfile!['profile_url'],
                                    reason: 'Viaje Interprovincial',
                                  );

                                  if (widget.requestData?['timing'] == 'Programar') {
                                    context.go('/home');
                                  }
                                }
                              },
                            ),
                            if (_unreadCount > 0)
                              Positioned(
                                right: 0,
                                top: 0,
                                child: Container(
                                  padding: const EdgeInsets.all(4),
                                  decoration: const BoxDecoration(
                                    color: Colors.red,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Text(
                                    '$_unreadCount',
                                    style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                                  ),
                                ),
                              ),
                          ],
                        ),
                        IconButton(icon: const Icon(Icons.share, color: Colors.orange), onPressed: () {}),
                      ],
                    ),
                    const SizedBox(height: 16),
                    if (widget.requestData!['uid'] != AuthService().currentUser?.id)
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: _isLoading ? null : _finishRide,
                          style: ElevatedButton.styleFrom(backgroundColor: Colors.blue),
                          child: _isLoading 
                            ? const CircularProgressIndicator(color: Colors.white)
                            : const Text('Finalizar Viaje', style: TextStyle(color: Colors.white)),
                        ),
                      ),
                    TextButton(
                      onPressed: () {
                        context.go('/home');
                      },
                      child: const Text('Cancelar viaje', style: TextStyle(color: Colors.red)),
                    )
                  ],
                ),
              ),
            ),
          )
        ],
      ),
    );
  }
}
