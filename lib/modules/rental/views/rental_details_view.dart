import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/services/auth_service.dart';
import '../../../../core/services/database_service.dart';
import '../../../../core/services/chat_overlay_manager.dart';

class RentalDetailsView extends StatefulWidget {
  final Map<String, dynamic> rentalData;
  const RentalDetailsView({super.key, required this.rentalData});

  @override
  State<RentalDetailsView> createState() => _RentalDetailsViewState();
}

class _RentalDetailsViewState extends State<RentalDetailsView> {
  bool _isLoading = false;

  int _calculateDays(String startStr, String endStr) {
    try {
      final start = DateTime.parse(startStr);
      final end = DateTime.parse(endStr);
      final diff = end.difference(start).inDays;
      return diff > 0 ? diff : 1; // Mínimo 1 día
    } catch (e) {
      return 1;
    }
  }

  Future<void> _bookRental() async {
    final user = AuthService().currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Inicia sesión primero')));
      return;
    }

    final vehicle = widget.rentalData['vehicle'] as Map<String, dynamic>? ?? {};
    final searchArgs = widget.rentalData['searchArgs'] as Map<String, dynamic>? ?? {};
    
    final startDate = searchArgs['startDate'] ?? DateTime.now().toIso8601String();
    final endDate = searchArgs['endDate'] ?? DateTime.now().add(const Duration(days: 1)).toIso8601String();
    
    final days = _calculateDays(startDate, endDate);
    final basePriceDay = double.tryParse(vehicle['price_per_day']?.toString() ?? '0') ?? 0.0;
    final basePriceWeek = double.tryParse(vehicle['price_per_week']?.toString() ?? '0') ?? 0.0;
    
    double totalAlquiler = 0.0;
    if (days >= 7 && basePriceWeek > 0) {
      final weeks = days ~/ 7;
      final remainingDays = days % 7;
      totalAlquiler = (weeks * basePriceWeek) + (remainingDays * basePriceDay);
    } else {
      totalAlquiler = basePriceDay * days;
    }
    
    final securityDeposit = double.tryParse(vehicle['security_deposit']?.toString() ?? '0') ?? 0.0;
    final totalPagar = totalAlquiler + securityDeposit;

    setState(() => _isLoading = true);
    try {
      final requestId = await DatabaseService().bookRentalVehicle(
        uid: user.id,
        ownerUid: vehicle['owner_uid'] ?? '',
        vehicleId: vehicle['id'] as int? ?? 0,
        startDate: startDate,
        endDate: endDate,
        totalPrice: totalPagar,
      );
      
      final ownerUid = vehicle['owner_uid'];
      String ownerPhone = '';
      String ownerName = 'Propietario';
      if (ownerUid != null) {
        final profile = await DatabaseService().getUserProfile(ownerUid);
        ownerPhone = profile?['phone'] ?? '';
        ownerName = profile?['name'] ?? 'Propietario';
      }

      if (mounted) {
        _showContactDialog(context, ownerPhone, requestId, ownerUid ?? '', ownerName);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final vehicle = widget.rentalData['vehicle'] as Map<String, dynamic>? ?? {};
    final searchArgs = widget.rentalData['searchArgs'] as Map<String, dynamic>? ?? {};
    
    final startDate = searchArgs['startDate'] ?? DateTime.now().toIso8601String();
    final endDate = searchArgs['endDate'] ?? DateTime.now().add(const Duration(days: 1)).toIso8601String();
    final days = _calculateDays(startDate, endDate);
    
    final String title = '${vehicle['brand'] ?? 'Auto'} ${vehicle['model'] ?? ''}'.trim();
    final basePriceDay = double.tryParse(vehicle['price_per_day']?.toString() ?? '0') ?? 0.0;
    final basePriceWeek = double.tryParse(vehicle['price_per_week']?.toString() ?? '0') ?? 0.0;
    
    double totalAlquiler = 0.0;
    if (days >= 7 && basePriceWeek > 0) {
      final weeks = days ~/ 7;
      final remainingDays = days % 7;
      totalAlquiler = (weeks * basePriceWeek) + (remainingDays * basePriceDay);
    } else {
      totalAlquiler = basePriceDay * days;
    }
    
    final securityDeposit = double.tryParse(vehicle['security_deposit']?.toString() ?? '0') ?? 0.0;
    final totalPagar = totalAlquiler + securityDeposit;

    return Scaffold(
      appBar: AppBar(title: const Text('Detalles del Vehículo')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              height: 200,
              decoration: BoxDecoration(
                color: Colors.grey,
                image: DecorationImage(
                  image: NetworkImage(vehicle['front_photo_url'] ?? 'https://images.unsplash.com/photo-1549317661-bd32c8ce0db2?auto=format&fit=crop&w=500&q=60'),
                  fit: BoxFit.cover,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(title, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
            Text('S/ $basePriceDay / día', style: const TextStyle(fontSize: 20, color: Colors.teal, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            if (vehicle['owner_uid'] != null)
              FutureBuilder<Map<String, dynamic>?>(
                future: DatabaseService().getUserProfile(vehicle['owner_uid']),
                builder: (context, snapshot) {
                  final ownerName = snapshot.data?['name'] ?? 'Propietario';
                  return Row(
                    children: [
                      const CircleAvatar(radius: 12, child: Icon(Icons.person, size: 16)),
                      const SizedBox(width: 8),
                      Text('Dueño: $ownerName', style: const TextStyle(color: Colors.grey)),
                    ],
                  );
                }
              ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Documentos del Vehículo', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                    const Divider(),
                    if (vehicle['property_card_url'] != null)
                      ListTile(
                        leading: const Icon(Icons.badge, color: Colors.teal),
                        title: const Text('Tarjeta de Propiedad'),
                        subtitle: const Text('Verificada'),
                        trailing: const Icon(Icons.check_circle, color: Colors.green),
                      )
                    else
                      const Text('• Tarjeta de Propiedad: Pendiente'),
                    if (vehicle['soat_url'] != null)
                      ListTile(
                        leading: const Icon(Icons.security, color: Colors.teal),
                        title: const Text('SOAT / Seguro'),
                        subtitle: const Text('Verificado'),
                        trailing: const Icon(Icons.check_circle, color: Colors.green),
                      )
                    else
                      const Text('• SOAT: Pendiente'),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Condiciones del Alquiler', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                    const Divider(),
                    Text('• Depósito de garantía: S/ $securityDeposit (retornado al finalizar)'),
                    const Text('• Kilometraje libre: Sí'),
                    const Text('• Seguro a todo riesgo incluido'),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Resumen de Reserva', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                    const Divider(),
                    Text('Inicio: ${DateTime.parse(startDate).toString().substring(0, 10)}'),
                    Text('Fin: ${DateTime.parse(endDate).toString().substring(0, 10)} ($days días)'),
                    const SizedBox(height: 8),
                    Text('Total Alquiler: S/ $totalAlquiler', style: const TextStyle(fontWeight: FontWeight.bold)),
                    Text('Total a pagar hoy (incluye depósito): S/ $totalPagar', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.teal)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 32),
            ElevatedButton(
              onPressed: _isLoading ? null : _bookRental,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                backgroundColor: Colors.teal,
              ),
              child: _isLoading 
                  ? const CircularProgressIndicator(color: Colors.white)
                  : const Text('Confirmar y Contactar', style: TextStyle(color: Colors.white, fontSize: 18)),
            ),
          ],
        ),
      ),
    );
  }

  void _showContactDialog(BuildContext context, String phone, int requestId, String ownerUid, String ownerName) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1E1E1E),
        title: const Text('Reserva Confirmada', style: TextStyle(color: Colors.white)),
        content: const Text(
          'Tu reserva ha sido enviada al propietario. Puedes usar el chat integrado para conversar sobre el alquiler o contactarlo por WhatsApp.',
          style: TextStyle(color: Colors.grey),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              context.go('/home');
            },
            child: const Text('Cerrar', style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton.icon(
            onPressed: () {
              Navigator.pop(context);
              ChatOverlayManager().openChat(
                referenceId: requestId,
                category: 'rental',
                otherUserId: ownerUid,
                otherUserName: ownerName,
                otherUserPhoto: null,
                reason: 'Coordinar Alquiler',
              );
              // Notificaciones ya fueron enviadas en bookRentalVehicle
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.teal),
            icon: const Icon(Icons.chat_bubble, color: Colors.white),
            label: const Text('Chat Integrado', style: TextStyle(color: Colors.white)),
          ),
          ElevatedButton.icon(
            onPressed: () async {
              final cleanPhone = phone.replaceAll(RegExp(r'[^0-9]'), '');
              final url = Uri.parse('whatsapp://send?phone=$cleanPhone&text=Hola, he reservado tu vehículo en D-Una.');
              if (await canLaunchUrl(url)) {
                await launchUrl(url);
              } else {
                final webUrl = Uri.parse('https://wa.me/$cleanPhone?text=Hola, he reservado tu vehículo en D-Una.');
                if (await canLaunchUrl(webUrl)) {
                  await launchUrl(webUrl);
                }
              }
              if (mounted) {
                Navigator.pop(context);
                context.go('/home');
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
            icon: const Icon(Icons.chat, color: Colors.white),
            label: const Text('Contactar por WhatsApp', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }
}
