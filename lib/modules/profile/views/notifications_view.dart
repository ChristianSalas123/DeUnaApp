import 'package:flutter/material.dart';
import '../../../../core/services/database_service.dart';
import '../../../../core/services/auth_service.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../chat/views/chat_overlay_widget.dart';
import '../../../../core/services/chat_overlay_manager.dart';

class NotificationsView extends StatelessWidget {
  const NotificationsView({super.key});

  IconData _getIconForCategory(String category) {
    switch(category.toLowerCase()) {
      case 'driver': return Icons.directions_car;
      case 'passenger': return Icons.person;
      case 'courier': return Icons.local_shipping;
      case 'rental': return Icons.car_rental;
      default: return Icons.notifications;
    }
  }

  Color _getColorForCategory(String category) {
    switch(category.toLowerCase()) {
      case 'driver': return Colors.blue;
      case 'passenger': return Colors.green;
      case 'courier': return Colors.orange;
      case 'rental': return Colors.purple;
      default: return const Color(0xFFFFD700);
    }
  }

  String _formatDate(String isoDate) {
    try {
      final date = DateTime.parse(isoDate).toLocal();
      return '${date.day.toString().padLeft(2,'0')}/${date.month.toString().padLeft(2,'0')} ${date.hour.toString().padLeft(2,'0')}:${date.minute.toString().padLeft(2,'0')}';
    } catch(e) {
      return '';
    }
  }

  Future<void> _showNotificationDetails(BuildContext context, Map<String, dynamic> notif, String status) async {
    final int referenceId = notif['reference_id'];
    final String category = notif['category'] ?? '';
    final String title = notif['title'] ?? 'Notificación';
    final String message = notif['message'] ?? '';
    
    String otherUid = '';
    String reason = title;
    bool isProgramado = false;
    
    // Buscar con quien chatear según la categoría
    try {
      final supabase = Supabase.instance.client;
      final currentUser = AuthService().currentUser?.id;
      
      if (category.toLowerCase() == 'passenger' || category.toLowerCase() == 'driver') {
        final req = await supabase.from('ride_requests').select().eq('id', referenceId).maybeSingle();
        if (req != null) {
          otherUid = currentUser == req['uid'] ? (req['driver_uid'] ?? '') : (req['uid'] ?? '');
          reason = 'Viaje: ${req['origin']} a ${req['destination']}';
        }
      } else if (category.toLowerCase() == 'courier') {
        final req = await supabase.from('courier_requests').select().eq('id', referenceId).maybeSingle();
        if (req != null) {
          otherUid = currentUser == req['uid'] ? (req['driver_uid'] ?? '') : (req['uid'] ?? '');
          reason = 'Envío: ${req['package_type']}';
        }
      } else if (category.toLowerCase() == 'rental') {
        final req = await supabase.from('rental_requests').select().eq('id', referenceId).maybeSingle();
        if (req != null) {
          otherUid = currentUser == req['client_uid'] ? (req['owner_uid'] ?? '') : (req['client_uid'] ?? '');
          reason = 'Alquiler: ${req['search_info'] ?? ''}';
        }
      } else if (category.toLowerCase() == 'intercity') {
        final req = await supabase.from('intercity_requests').select().eq('id', referenceId).maybeSingle();
        if (req != null) {
          isProgramado = req['timing'] == 'Programar';
          if (req['driver_uid'] != null) {
            otherUid = currentUser == req['uid'] ? (req['driver_uid'] ?? '') : (req['uid'] ?? '');
          } else if (isProgramado && currentUser == req['uid']) {
            // Buscamos el conductor de la última oferta
            final offer = await supabase.from('intercity_offers').select().eq('request_id', referenceId).order('created_at', ascending: false).limit(1).maybeSingle();
            if (offer != null) {
              otherUid = offer['driver_uid'] ?? '';
            }
          } else {
            otherUid = req['uid'] ?? '';
          }
          reason = 'Viaje Interprovincial: ${req['origin']} a ${req['destination']}';
        }
      }
    } catch (e) {
      print('Error finding other user: $e');
    }
    
    String otherName = 'Usuario';
    String? otherPhoto;
    if (otherUid.isNotEmpty) {
      final profile = await DatabaseService().getUserProfile(otherUid);
      if (profile != null) {
        otherName = profile['name'] ?? 'Usuario';
        otherPhoto = profile['profile_url'];
      }
    }

    if (!context.mounted) return;

    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1E1E1E),
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.all(24.0).copyWith(bottom: MediaQuery.of(context).viewInsets.bottom + 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(title, style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              
              CircleAvatar(
                radius: 40,
                backgroundColor: _getColorForCategory(category).withOpacity(0.2),
                child: Icon(_getIconForCategory(category), color: _getColorForCategory(category), size: 40),
              ),
              
              const SizedBox(height: 16),
              Text(message, style: const TextStyle(color: Colors.grey, fontSize: 16), textAlign: TextAlign.center),
              const SizedBox(height: 16),
              
              if (otherUid.isNotEmpty)
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: Colors.black26, borderRadius: BorderRadius.circular(12)),
                  child: Row(
                    children: [
                      CircleAvatar(
                        backgroundColor: Colors.teal,
                        child: const Icon(Icons.person, color: Colors.white),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(otherName, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                            Text('Involucrado', style: const TextStyle(color: Colors.grey, fontSize: 12)),
                          ],
                        ),
                      )
                    ],
                  ),
                ),
              
              const SizedBox(height: 32),
              Row(
                children: [
                  Expanded(
                    child: isProgramado
                      ? OutlinedButton.icon(
                          onPressed: () {
                            Navigator.pop(context);
                            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Notificación ignorada')));
                          },
                          icon: const Icon(Icons.close, color: Colors.grey),
                          label: const Text('Ignorar', style: TextStyle(color: Colors.grey)),
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: Colors.grey),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                        )
                      : OutlinedButton.icon(
                          onPressed: () {
                            Navigator.pop(context);
                            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Reporte enviado')));
                          },
                          icon: const Icon(Icons.report_problem, color: Colors.red),
                          label: const Text('Reportar', style: TextStyle(color: Colors.red)),
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: Colors.red),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                        ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () {
                        Navigator.pop(context);
                        if (otherUid.isNotEmpty) {
                          ChatOverlayManager().openChat(
                            referenceId: referenceId,
                            category: 'ride',
                            otherUserId: otherUid,
                            otherUserName: otherName,
                            otherUserPhoto: otherPhoto,
                            reason: reason,
                          );
                        } else {
                          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No hay contraparte para iniciar chat')));
                        }
                      },
                      icon: const Icon(Icons.message, color: Colors.white),
                      label: const Text('Mensaje', style: TextStyle(color: Colors.white)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.teal,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: TextButton(
                  onPressed: () => Navigator.pop(context),
                  style: TextButton.styleFrom(foregroundColor: Colors.grey),
                  child: const Text('Marcar como Leído / Cerrar'),
                ),
              ),
              
              const SizedBox(height: 12),
              // Botón de Ir al Viaje
              if (status != 'COMPLETED' && status != 'CANCELLED' && status != 'DELIVERED')
                 SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: () {
                      Navigator.pop(context);
                      _navigateToActive(context, category, referenceId);
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.teal,
                      side: const BorderSide(color: Colors.teal),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    child: const Text('Ver Detalles / Ir a la Actividad'),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  void _navigateToActive(BuildContext context, String category, int referenceId) async {
    if (category.toLowerCase() == 'passenger') {
      context.push('/ride/active', extra: referenceId);
    } else if (category.toLowerCase() == 'driver') {
      context.push('/driver/active_ride', extra: referenceId);
    } else if (category.toLowerCase() == 'courier') {
      context.push('/courier/active', extra: referenceId);
    } else if (category.toLowerCase() == 'intercity') {
      try {
        final requestData = await DatabaseService().getIntercityRequestById(referenceId);
        if (context.mounted) {
          if (requestData['status'] == 'SEARCHING') {
            if (requestData['timing'] == 'Programar') {
              context.push('/intercity/scheduled_offers', extra: referenceId);
            } else {
              context.push('/intercity/searching', extra: referenceId);
            }
          } else {
            context.push('/intercity/active', extra: requestData);
          }
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No se pudo encontrar el viaje programado')));
        }
      }
    }
  }

  Future<void> _handleNotificationTap(BuildContext context, Map<String, dynamic> notif) async {
    final bool isRead = notif['is_read'] ?? true;
    if (!isRead) {
      await DatabaseService().markNotificationAsRead(notif['id']);
    }

    final int? referenceId = notif['reference_id'];
    final String category = notif['category'] ?? '';

    if (referenceId != null) {
      if (notif['title'] == 'Nuevo Mensaje') {
        // Obtenemos otherUid según la categoría para abrir el chat directamente
        String otherUid = '';
        String reason = 'Chat';
        final currentUser = AuthService().currentUser?.id;
        final supabase = Supabase.instance.client;
        try {
          if (category.toLowerCase() == 'passenger' || category.toLowerCase() == 'driver' || category.toLowerCase() == 'ride') {
            final req = await supabase.from('ride_requests').select().eq('id', referenceId).maybeSingle();
            if (req != null) {
              otherUid = currentUser == req['uid'] ? (req['driver_uid'] ?? '') : (req['uid'] ?? '');
            }
          } else if (category.toLowerCase() == 'courier') {
            final req = await supabase.from('courier_requests').select().eq('id', referenceId).maybeSingle();
            if (req != null) {
              otherUid = currentUser == req['uid'] ? (req['driver_uid'] ?? '') : (req['uid'] ?? '');
            }
          } else if (category.toLowerCase() == 'rental') {
            final req = await supabase.from('rental_requests').select().eq('id', referenceId).maybeSingle();
            if (req != null) {
              otherUid = currentUser == req['client_uid'] ? (req['owner_uid'] ?? '') : (req['client_uid'] ?? '');
            }
          } else if (category.toLowerCase() == 'intercity') {
            final req = await supabase.from('intercity_requests').select().eq('id', referenceId).maybeSingle();
            if (req != null) {
              if (req['driver_uid'] != null) {
                otherUid = currentUser == req['uid'] ? (req['driver_uid'] ?? '') : (req['uid'] ?? '');
              } else if (req['timing'] == 'Programar' && currentUser == req['uid']) {
                final offer = await supabase.from('intercity_offers').select().eq('request_id', referenceId).order('created_at', ascending: false).limit(1).maybeSingle();
                if (offer != null) {
                  otherUid = offer['driver_uid'] ?? '';
                }
              } else {
                otherUid = req['uid'] ?? '';
              }
            }
          }
        } catch (e) {}

        if (otherUid.isNotEmpty) {
          String otherName = 'Usuario';
          final profile = await DatabaseService().getUserProfile(otherUid);
          if (profile != null) {
            otherName = profile['name'] ?? 'Usuario';
          }
          if (context.mounted) {
            ChatOverlayManager().openChat(
              referenceId: referenceId,
              category: category,
              otherUserId: otherUid,
              otherUserName: otherName,
              otherUserPhoto: null,
              reason: reason,
            );
          }
        }
        return;
      }

      final status = await DatabaseService().getRequestStatus(referenceId, category);
      
      if (!context.mounted) return;

      _showNotificationDetails(context, notif, status ?? '');
    }
  }

  @override
  Widget build(BuildContext context) {
    final uid = AuthService().currentUser?.id;

    if (uid == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Notificaciones')),
        body: const Center(child: Text('Debes iniciar sesión para ver notificaciones')),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notificaciones'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.pop(),
        ),
      ),
      body: StreamBuilder<List<Map<String, dynamic>>>(
        stream: DatabaseService().getNotifications(uid),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }

          final notifications = snapshot.data;

          if (notifications == null || notifications.isEmpty) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.notifications_off, size: 64, color: Colors.grey),
                  SizedBox(height: 16),
                  Text('No tienes notificaciones', style: TextStyle(color: Colors.grey, fontSize: 16)),
                ],
              ),
            );
          }

          return ListView.builder(
            itemCount: notifications.length,
            itemBuilder: (context, index) {
              final notif = notifications[index];
              final bool isRead = notif['is_read'] ?? true;
              final category = notif['category'] ?? 'General';

              return ListTile(
                  tileColor: isRead ? Colors.transparent : Colors.grey.withOpacity(0.2),
                  leading: CircleAvatar(
                    backgroundColor: _getColorForCategory(category).withOpacity(0.2),
                    child: Icon(_getIconForCategory(category), color: _getColorForCategory(category)),
                  ),
                  title: Text(
                    notif['title'] ?? '',
                    style: TextStyle(
                      fontWeight: isRead ? FontWeight.normal : FontWeight.bold,
                    ),
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 4),
                      Text(notif['body'] ?? ''),
                      const SizedBox(height: 4),
                      Text(
                        '${category.toUpperCase()} • ${_formatDate(notif['created_at'] ?? '')}',
                        style: const TextStyle(fontSize: 12, color: Colors.grey),
                      ),
                    ],
                  ),
                  onTap: () => _handleNotificationTap(context, notif),
                );
            },
          );
        },
      ),
    );
  }
}
