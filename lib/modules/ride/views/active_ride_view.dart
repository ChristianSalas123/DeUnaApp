import 'dart:async';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/services/database_service.dart';
import '../../../../core/services/chat_overlay_manager.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ActiveRideView extends StatefulWidget {
  final Map<String, dynamic>? rideData;
  const ActiveRideView({super.key, this.rideData});

  @override
  State<ActiveRideView> createState() => _ActiveRideViewState();
}

class _ActiveRideViewState extends State<ActiveRideView> {
  StreamSubscription? _rideSubscription;
  StreamSubscription? _messagesSubscription;
  Map<String, dynamic>? _vehicle;
  Map<String, dynamic>? _driverProfile;
  String _status = 'ACCEPTED';
  bool _isLoading = false;
  int _unreadCount = 0;

  @override
  void initState() {
    super.initState();
    if (widget.rideData != null) {
      final rideId = (widget.rideData!['request_id'] ?? widget.rideData!['id']) as int;
      final driverUid = widget.rideData!['driver_uid'] as String?;
      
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

      _rideSubscription = DatabaseService().listenToRideStatus(rideId).listen((data) {
        if (data.isNotEmpty) {
          final ride = data.first;
          setState(() {
            _status = ride['status'] ?? 'ACCEPTED';
          });
          
          if (ride['status'] == 'COMPLETED') {
            _rideSubscription?.cancel();
            if (mounted) {
              context.push('/ride/rating', extra: widget.rideData);
            }
          }
        }
      });

      final currentUser = Supabase.instance.client.auth.currentUser;
      if (currentUser != null) {
        _messagesSubscription = DatabaseService().getMessages(rideId, 'ride').listen((msgs) {
          final unread = msgs.where((m) => m['receiver_uid'] == currentUser.id && m['is_read'] == false).toList();
          if (mounted) {
            setState(() => _unreadCount = unread.length);
          }

          if (unread.isNotEmpty && !ChatOverlayManager().isMinimized.value && ChatOverlayManager().activeSession.value == null) {
            if (_driverProfile != null) {
              ChatOverlayManager().openChat(
                referenceId: rideId,
                category: 'ride',
                otherUserId: _driverProfile!['id'],
                otherUserName: _driverProfile!['name'] ?? 'Conductor',
                otherUserPhoto: _driverProfile!['profile_url'],
                reason: 'Viaje en progreso',
              );
            }
          }
        });
      }
    }
  }

  @override
  void dispose() {
    _rideSubscription?.cancel();
    _messagesSubscription?.cancel();
    super.dispose();
  }

  Future<void> _finishRide() async {
    if (widget.rideData == null) {
      context.push('/ride/rating', extra: widget.rideData);
      return;
    }

    setState(() => _isLoading = true);
    try {
      final rideId = widget.rideData!['id'] as int;
      await DatabaseService().completeRide(rideId);
      // La redirección ocurrirá por el stream listener de arriba
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
        setState(() => _isLoading = false);
      }
    }
  }

  String _getStatusText() {
    switch (_status) {
      case 'ACCEPTED': return 'Llegando en 3 min';
      case 'ARRIVED': return 'El conductor está esperando afuera';
      case 'IN_PROGRESS': return 'En viaje al destino';
      case 'COMPLETED': return 'Viaje finalizado';
      default: return 'Buscando conductor...';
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
          // Fondo del mapa (mock)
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
                    Text(_getStatusText(), style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    SizedBox(height: 8),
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
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Alerta de SOS enviada al administrador.'),
                    backgroundColor: Colors.red,
                  ),
                );
              },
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
                      title: Text('$driverName - $rating ⭐'),
                      subtitle: _vehicle != null  
                          ? Text('${_vehicle!['model']} • Placa: ${_vehicle!['plate']}')
                          : const Text('Buscando detalles del vehículo...'),
                      trailing: const Icon(Icons.directions_car, size: 40),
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
                                if (_driverProfile != null && (widget.rideData?['request_id'] != null || widget.rideData?['id'] != null)) {
                                  ChatOverlayManager().openChat(
                                    referenceId: (widget.rideData!['request_id'] ?? widget.rideData!['id']) as int,
                                    category: 'ride',
                                    otherUserId: _driverProfile!['id'],
                                    otherUserName: _driverProfile!['name'] ?? 'Conductor',
                                    otherUserPhoto: _driverProfile!['profile_url'],
                                    reason: 'Viaje en progreso',
                                  );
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
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton(
                        onPressed: () {
                          _showCancelDialog(context);
                        },
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.red,
                          side: const BorderSide(color: Colors.red),
                        ),
                        child: const Text('Cancelar viaje'),
                      ),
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

  void _showCancelDialog(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(ctx).viewInsets.bottom,
            left: 24,
            right: 24,
            top: 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Cancelar y Reportar',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              const Text(
                '¿Por qué deseas cancelar el viaje? Califica tu experiencia hasta ahora y envíanos tu reporte.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(5, (index) => const Icon(Icons.star_border, size: 32, color: Colors.amber)),
              ),
              const SizedBox(height: 16),
              const TextField(
                maxLines: 3,
                decoration: InputDecoration(
                  hintText: 'Escribe tu reporte (opcional)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(ctx);
                    context.go('/ride/map');
                  },
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                  child: const Text('Enviar reporte y cancelar', style: TextStyle(color: Colors.white)),
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        );
      },
    );
  }
}
