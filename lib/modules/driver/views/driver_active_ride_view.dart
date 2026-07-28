import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../core/services/database_service.dart';
import '../../../../core/services/chat_overlay_manager.dart';
import 'dart:async';
import 'package:supabase_flutter/supabase_flutter.dart';

class DriverActiveRideView extends StatefulWidget {
  final Map<String, dynamic>? request;
  
  const DriverActiveRideView({super.key, this.request});

  @override
  State<DriverActiveRideView> createState() => _DriverActiveRideViewState();
}

class _DriverActiveRideViewState extends State<DriverActiveRideView> {
  final MapController _mapController = MapController();
  final LatLng _driverLocation = const LatLng(-12.046374, -77.042793);
  LatLng? _originLocation;
  LatLng? _destLocation;
  
  bool _hasArrived = false;
  bool _rideStarted = false;
  bool _isUploading = false;
  StreamSubscription? _messagesSubscription;
  int _unreadCount = 0;

  @override
  void initState() {
    super.initState();
    if (widget.request != null) {
      if (widget.request!['origin_lat'] != null && widget.request!['origin_lng'] != null) {
        _originLocation = LatLng(
          (widget.request!['origin_lat'] as num).toDouble(), 
          (widget.request!['origin_lng'] as num).toDouble()
        );
      }
      if (widget.request!['dest_lat'] != null && widget.request!['dest_lng'] != null) {
        _destLocation = LatLng(
          (widget.request!['dest_lat'] as num).toDouble(), 
          (widget.request!['dest_lng'] as num).toDouble()
        );
      }
      
      final rideId = widget.request!['id'] as int?;
      final currentUser = Supabase.instance.client.auth.currentUser;
      if (rideId != null && currentUser != null) {
        _messagesSubscription = DatabaseService().getMessages(rideId, 'ride').listen((msgs) {
          final unread = msgs.where((m) => m['receiver_uid'] == currentUser.id && m['is_read'] == false).toList();
          if (mounted) {
            setState(() => _unreadCount = unread.length);
          }

          if (unread.isNotEmpty && !ChatOverlayManager().isMinimized.value && ChatOverlayManager().activeSession.value == null) {
            ChatOverlayManager().openChat(
              referenceId: rideId,
              category: 'ride',
              otherUserId: widget.request!['uid'],
              otherUserName: widget.request!['userName'] ?? 'Pasajero',
              otherUserPhoto: widget.request!['profile_url'],
              reason: widget.request?['is_intercity'] == true ? 'Viaje Interprovincial' : 'Viaje en progreso',
            );
            
            if (widget.request?['is_intercity'] == true && widget.request?['timing'] == 'Programar') {
              if (mounted) context.go('/driver/home');
            }
          }
        });
      }
    }
  }

  @override
  void dispose() {
    _messagesSubscription?.cancel();
    super.dispose();
  }

  List<Marker> _buildMarkers() {
    return [
      Marker(
        point: _driverLocation,
        width: 40,
        height: 40,
        child: const Icon(Icons.directions_car, color: Colors.blue, size: 40),
      ),
      if (_originLocation != null)
        Marker(
          point: _originLocation!,
          width: 40,
          height: 40,
          child: const Icon(Icons.location_pin, color: Colors.yellow, size: 40),
        ),
      if (_destLocation != null)
        Marker(
          point: _destLocation!,
          width: 40,
          height: 40,
          child: const Icon(Icons.location_pin, color: Colors.green, size: 40),
        ),
    ];
  }

  List<Polyline> _buildPolylines() {
    final points = <LatLng>[_driverLocation];
    if (_originLocation != null) points.add(_originLocation!);
    if (_destLocation != null) points.add(_destLocation!);

    return [
      Polyline(
        color: Colors.blue,
        strokeWidth: 4,
        points: points,
      )
    ];
  }

  void _onMainButtonPressed() async {
    final rideId = widget.request?['id'];
    if (rideId == null) return;
    
    final isCourier = widget.request?['package_details'] != null;
    final isIntercity = widget.request?['is_intercity'] == true;

    if (!_hasArrived) {
      if (isCourier) {
        await DatabaseService().updateCourierStatus(rideId, 'ARRIVED');
      } else if (isIntercity) {
        await DatabaseService().updateIntercityStatus(rideId, 'ARRIVED');
      } else {
        await DatabaseService().updateRideStatus(rideId, 'ARRIVED');
      }
      setState(() {
        _hasArrived = true;
      });
    } else if (!_rideStarted) {
      if (isCourier) {
        await DatabaseService().updateCourierStatus(rideId, 'IN_PROGRESS');
      } else if (isIntercity) {
        await DatabaseService().updateIntercityStatus(rideId, 'IN_PROGRESS');
      } else {
        await DatabaseService().updateRideStatus(rideId, 'IN_PROGRESS');
      }
      setState(() {
        _rideStarted = true;
      });
    } else {
      if (isCourier) {
        // Logica para tomar foto y entregar
        _captureAndUploadProof(rideId);
      } else {
        // Finalizar viaje normal o interprovincial
        if (isIntercity) {
          await DatabaseService().updateIntercityStatus(rideId, 'COMPLETED');
        } else {
          await DatabaseService().updateRideStatus(rideId, 'COMPLETED');
        }
        if (mounted) context.push('/driver/rating', extra: widget.request);
      }
    }
  }

  Future<void> _captureAndUploadProof(int requestId) async {
    final ImagePicker picker = ImagePicker();
    final XFile? image = await picker.pickImage(source: ImageSource.camera, imageQuality: 70);
    
    if (image != null) {
      setState(() => _isUploading = true);
      try {
        final bytes = await image.readAsBytes();
        final ext = image.name.split('.').last;
        final proofUrl = await DatabaseService().uploadDeliveryProofBytes(bytes, ext, requestId);
        await DatabaseService().completeCourierRequest(requestId, proofUrl: proofUrl);
        if (mounted) {
          context.push('/driver/rating', extra: widget.request);
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error al subir foto: $e')));
        }
      } finally {
        if (mounted) setState(() => _isUploading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final req = widget.request ?? {
      'userName': 'Pasajero',
      'origin': 'Punto de recojo',
      'destination': 'Destino',
    };

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const CircleAvatar(
            backgroundColor: Colors.white,
            child: Icon(Icons.close, color: Colors.black, size: 20),
          ),
          onPressed: () {
            context.go('/driver/home');
          },
        ),
      ),
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: _driverLocation,
              initialZoom: 15.0,
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.duna.app',
              ),
              PolylineLayer(polylines: _buildPolylines()),
              MarkerLayer(markers: _buildMarkers()),
            ],
          ),
          
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              decoration: const BoxDecoration(
                color: Color(0xFF121212),
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                boxShadow: [BoxShadow(color: Colors.black54, blurRadius: 10, offset: Offset(0, -5))],
              ),
              padding: const EdgeInsets.all(24.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 24,
                        backgroundColor: Colors.grey,
                        backgroundImage: req['profile_url'] != null ? NetworkImage(req['profile_url']) : null,
                        child: req['profile_url'] == null ? const Icon(Icons.person, color: Colors.white, size: 30) : null,
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(req['userName'] ?? 'Pasajero', style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                            const SizedBox(height: 4),
                            const Row(
                              children: [
                                Icon(Icons.star, color: Colors.amber, size: 16),
                                SizedBox(width: 4),
                                Text('4.8', style: TextStyle(color: Colors.grey)),
                              ],
                            ),
                          ],
                        ),
                      ),
                      Stack(
                        clipBehavior: Clip.none,
                        children: [
                          IconButton(
                            icon: const CircleAvatar(backgroundColor: Colors.blue, child: Icon(Icons.message, color: Colors.white, size: 18)),
                            onPressed: () {
                              if (req != null && widget.request?['id'] != null) {
                                ChatOverlayManager().openChat(
                                  referenceId: widget.request!['id'],
                                  category: 'ride',
                                  otherUserId: req['uid'],
                                  otherUserName: req['userName'] ?? 'Pasajero',
                                  otherUserPhoto: req['profile_url'],
                                  reason: widget.request?['is_intercity'] == true ? 'Viaje Interprovincial' : 'Viaje en progreso',
                                );
                                
                                if (widget.request?['is_intercity'] == true && widget.request?['timing'] == 'Programar') {
                                  context.go('/driver/home');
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
                      IconButton(
                        icon: const CircleAvatar(backgroundColor: Colors.green, child: Icon(Icons.call, color: Colors.white, size: 18)),
                        onPressed: () {},
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Divider(color: Colors.grey),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      const Icon(Icons.my_location, color: Colors.blue, size: 16),
                      const SizedBox(width: 8),
                      Expanded(child: Text(req['origin'], style: const TextStyle(color: Colors.white, fontSize: 14))),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Icon(Icons.location_on, color: Colors.red, size: 16),
                      const SizedBox(width: 8),
                      Expanded(child: Text(req['destination'], style: const TextStyle(color: Colors.white, fontSize: 14))),
                    ],
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton(
                    onPressed: _isUploading ? null : _onMainButtonPressed,
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      backgroundColor: _rideStarted 
                          ? Colors.red 
                          : (_hasArrived ? Colors.blue : const Color(0xFFFFD700)),
                      foregroundColor: _rideStarted ? Colors.white : Colors.black,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: _isUploading 
                      ? const CircularProgressIndicator(color: Colors.white)
                      : Text(
                      _rideStarted 
                          ? (req['package_details'] != null ? 'Tomar Foto y Entregar' : 'Finalizar Viaje')
                          : (_hasArrived ? 'Iniciar Viaje' : 'Llegué al lugar'),
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
