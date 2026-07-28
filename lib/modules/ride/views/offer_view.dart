import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/services/auth_service.dart';
import '../../../../core/services/database_service.dart';

class OfferView extends StatefulWidget {
  final String origin;
  final String destination;
  final double? originLat;
  final double? originLng;
  final double? destLat;
  final double? destLng;

  const OfferView({
    super.key,
    this.origin = 'Mi ubicación actual',
    this.destination = 'Destino seleccionado',
    this.originLat,
    this.originLng,
    this.destLat,
    this.destLng,
  });

  @override
  State<OfferView> createState() => _OfferViewState();
}

class _OfferViewState extends State<OfferView> {
  double _offerAmount = 15.0; // Sugerido inicial
  String _selectedVehicle = 'Taxi';
  String _selectedPayment = 'Yape';
  final TextEditingController _offerController = TextEditingController(text: '15.0');
  final TextEditingController _cashController = TextEditingController();
  bool _isLoading = false;

  @override
  void dispose() {
    _offerController.dispose();
    _cashController.dispose();
    super.dispose();
  }

  void _adjustOffer(double percentage) {
    setState(() {
      _offerAmount = _offerAmount + (_offerAmount * percentage);
      _offerController.text = _offerAmount.toStringAsFixed(1);
    });
  }

  Future<void> _requestRide() async {
    final user = AuthService().currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Error: No has iniciado sesión')),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final rideData = await DatabaseService().createRideRequest(
        uid: user.id,
        origin: widget.origin,
        destination: widget.destination,
        offerPrice: 'S/ ${_offerAmount.toStringAsFixed(1)}',
        vehicleCategory: _selectedVehicle,
        originLat: widget.originLat,
        originLng: widget.originLng,
        destLat: widget.destLat,
        destLng: widget.destLng,
      );
      
      if (mounted) {
        context.push('/ride/searching', extra: rideData['id']);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al crear viaje: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Configurar Oferta')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Resumen de la ruta
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.my_location, color: Colors.blue),
                        const SizedBox(width: 8),
                        Expanded(child: Text('Origen: ${widget.origin}')),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Icon(Icons.location_on, color: Colors.red),
                        const SizedBox(width: 8),
                        Expanded(child: Text('Destino: ${widget.destination}')),
                      ],
                    ),
                    const Divider(),
                    const Text('Distancia: 5.2 km  •  Tiempo estimado: 15 min', style: TextStyle(color: Colors.grey)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            // Selector de vehículo
            const Text('Tipo de Vehículo', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  {'type': 'Mototaxi', 'icon': Icons.two_wheeler, 'price': 8.0},
                  {'type': 'Taxi', 'icon': Icons.local_taxi, 'price': 15.0},
                  {'type': 'Minivan', 'icon': Icons.airport_shuttle, 'price': 25.0},
                ].map((vehicle) {
                  final type = vehicle['type'] as String;
                  final icon = vehicle['icon'] as IconData;
                  final price = vehicle['price'] as double;
                  final isSelected = _selectedVehicle == type;
                  return GestureDetector(
                    onTap: () {
                      setState(() {
                        _selectedVehicle = type;
                        _offerAmount = price;
                        _offerController.text = _offerAmount.toStringAsFixed(1);
                      });
                    },
                    child: Container(
                      margin: const EdgeInsets.only(right: 12.0),
                      padding: const EdgeInsets.symmetric(vertical: 12.0, horizontal: 16.0),
                      decoration: BoxDecoration(
                        color: isSelected ? const Color(0xFFFFD700).withOpacity(0.2) : const Color(0xFF1E1E1E),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isSelected ? const Color(0xFFFFD700) : Colors.grey.shade800,
                          width: 2,
                        ),
                      ),
                      child: Column(
                        children: [
                          Icon(icon, size: 32, color: isSelected ? const Color(0xFFFFD700) : Colors.grey),
                          const SizedBox(height: 8),
                          Text(
                            type,
                            style: TextStyle(
                              color: isSelected ? const Color(0xFFFFD700) : Colors.grey,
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
            const SizedBox(height: 24),
            // Campo numérico para monto
            const Text('Tu Oferta (S/ )', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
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
                        color: isSelected ? const Color(0xFFFFD700).withOpacity(0.2) : const Color(0xFF1E1E1E),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isSelected ? const Color(0xFFFFD700) : Colors.grey.shade800,
                          width: 2,
                        ),
                      ),
                      child: Column(
                        children: [
                          Icon(icon, size: 32, color: isSelected ? const Color(0xFFFFD700) : Colors.grey),
                          const SizedBox(height: 8),
                          Text(
                            method,
                            style: TextStyle(
                              color: isSelected ? const Color(0xFFFFD700) : Colors.grey,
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
            const SizedBox(height: 24),
            const TextField(
              decoration: InputDecoration(
                labelText: 'Comentarios adicionales (opcional)',
                hintText: 'Ej. Llevo mascota',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 32),
            ElevatedButton(
              onPressed: _isLoading ? null : _requestRide,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                backgroundColor: Colors.blue,
              ),
              child: _isLoading 
                ? const CircularProgressIndicator(color: Colors.white)
                : const Text('Solicitar Viaje', style: TextStyle(color: Colors.white, fontSize: 18)),
            ),
          ],
        ),
      ),
    );
  }
}
