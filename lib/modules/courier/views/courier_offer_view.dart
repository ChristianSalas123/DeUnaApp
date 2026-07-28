import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/services/auth_service.dart';
import '../../../../core/services/database_service.dart';
import '../models/courier_request_data.dart';

class CourierOfferView extends StatefulWidget {
  const CourierOfferView({super.key});

  @override
  State<CourierOfferView> createState() => _CourierOfferViewState();
}

class _CourierOfferViewState extends State<CourierOfferView> {
  double _offerAmount = 18.0; // Tarifa base para courier
  String _selectedPayment = 'Yape';
  final TextEditingController _offerController = TextEditingController(text: '18.0');
  final TextEditingController _cashController = TextEditingController();
  bool _isLoading = false;

  @override
  void dispose() {
    _offerController.dispose();
    _cashController.dispose();
    super.dispose();
  }

  Future<void> _requestCourier() async {
    final user = AuthService().currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Error: No has iniciado sesión')));
      return;
    }

    setState(() => _isLoading = true);
    
    try {
      final data = CourierRequestData();
      String? packagePhotoUrl;
      
      if (data.packagePhotoBytes != null && data.packagePhotoExt != null) {
        packagePhotoUrl = await DatabaseService().uploadPackagePhotoBytes(
          data.packagePhotoBytes!, 
          data.packagePhotoExt!, 
          user.id,
        );
      }

      final reqData = await DatabaseService().createCourierRequest(
        uid: user.id,
        origin: data.origin,
        destination: data.destination,
        packageDetails: data.packageDetails,
        recipientName: data.recipientName,
        recipientPhone: data.recipientPhone,
        offerPrice: 'S/ ${_offerAmount.toStringAsFixed(1)}',
        packagePhotoUrl: packagePhotoUrl,
        originLat: data.originLat,
        originLng: data.originLng,
        destLat: data.destLat,
        destLng: data.destLng,
      );
      
      if (mounted) {
        context.push('/courier/searching', extra: reqData['id']);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error al crear pedido: $e')));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Oferta y Confirmación')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Resumen del Envío', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    const Divider(),
                    Text('📦 Paquete: ${CourierRequestData().packageDetails}'),
                    const SizedBox(height: 8),
                    Text('📍 Origen: ${CourierRequestData().origin}'),
                    const SizedBox(height: 8),
                    Text('🏁 Destino: ${CourierRequestData().destination}'),
                    const SizedBox(height: 8),
                    Text('👤 Destinatario: ${CourierRequestData().recipientName} (${CourierRequestData().recipientPhone})'),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 32),
            const Text('Tarifa Sugerida (S/ )', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold), textAlign: TextAlign.center),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 64.0),
              child: TextField(
                controller: _offerController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 48, fontWeight: FontWeight.bold),
                decoration: const InputDecoration(
                  border: UnderlineInputBorder(),
                  prefixText: 'S/ ',
                  prefixStyle: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.grey),
                ),
                onChanged: (value) {
                  final parsed = double.tryParse(value);
                  if (parsed != null) {
                    _offerAmount = parsed;
                  }
                },
              ),
            ),
            const SizedBox(height: 24),
            // Método de Pago
            const Text('Método de Pago', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  {'method': 'Plin', 'icon': Icons.qr_code},
                  {'method': 'Yape', 'icon': Icons.qr_code_2},
                  {'method': 'Efectivo', 'icon': Icons.payments},
                ].map((item) {
                  final method = item['method'] as String;
                  final icon = item['icon'] as IconData;
                  final isSelected = _selectedPayment == method;
                  return GestureDetector(
                    onTap: () {
                      setState(() {
                        _selectedPayment = method;
                      });
                    },
                    child: Container(
                      margin: const EdgeInsets.only(right: 12.0),
                      padding: const EdgeInsets.symmetric(vertical: 12.0, horizontal: 16.0),
                      decoration: BoxDecoration(
                        color: isSelected ? Colors.orange.withOpacity(0.2) : const Color(0xFF1E1E1E),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isSelected ? Colors.orange : Colors.grey.shade800,
                          width: 2,
                        ),
                      ),
                      child: Column(
                        children: [
                          Icon(icon, size: 32, color: isSelected ? Colors.orange : Colors.grey),
                          const SizedBox(height: 8),
                          Text(
                            method,
                            style: TextStyle(
                              color: isSelected ? Colors.orange : Colors.grey,
                              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
            if (_selectedPayment == 'Efectivo') ...[
              const SizedBox(height: 16),
              TextField(
                controller: _cashController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: '¿Con cuánto vas a pagar? (S/)',
                  hintText: 'Ej. 50 (o deja vacío si es exacto)',
                  border: OutlineInputBorder(),
                  prefixText: 'S/ ',
                ),
              ),
            ],
            const SizedBox(height: 32),
            ElevatedButton(
              onPressed: _isLoading ? null : _requestCourier,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                backgroundColor: Colors.orange,
                foregroundColor: Colors.white,
              ),
              child: _isLoading 
                ? const CircularProgressIndicator(color: Colors.white)
                : const Text('Buscar repartidor', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
  }
}
