import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/services/auth_service.dart';
import '../../../../core/services/database_service.dart';

class IntercityBookingView extends StatefulWidget {
  final Map<String, dynamic> tripData;
  const IntercityBookingView({super.key, required this.tripData});

  @override
  State<IntercityBookingView> createState() => _IntercityBookingViewState();
}

class _IntercityBookingViewState extends State<IntercityBookingView> {
  int _seats = 1;
  late double _offer;
  late TextEditingController _offerController;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _offer = (widget.tripData['price_per_seat'] as num?)?.toDouble() ?? 45.0;
    _offerController = TextEditingController(text: _offer.toString());
  }

  @override
  void dispose() {
    _offerController.dispose();
    super.dispose();
  }

  Future<void> _bookTrip() async {
    final user = AuthService().currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Inicia sesión primero')));
      return;
    }

    setState(() => _isLoading = true);
    try {
      final tripId = widget.tripData['id'] as int;
      await DatabaseService().bookIntercityTrip(
        tripId: tripId,
        uid: user.id,
        seats: _seats,
        totalPrice: _offer,
      );
      if (mounted) {
        _showConfirmationDialog(context);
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
    return Scaffold(
      appBar: AppBar(title: const Text('Detalle y Reserva')),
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
                    const Text('Info del Viaje', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    const Divider(),
                    Text('Ruta: ${widget.tripData['origin']} -> ${widget.tripData['destination']}'),
                    Text('Fecha: ${DateTime.parse(widget.tripData['departure_time']).toString().substring(0, 16)}'),
                    Text('Vehículo: ${widget.tripData['vehicle_details']}'),
                    Text('Precio base: S/ ${widget.tripData['price_per_seat']} por asiento'),
                    Text('Asientos disponibles: ${widget.tripData['available_seats']}'),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            const Text('Asientos a reservar', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  icon: const Icon(Icons.remove_circle_outline, size: 32),
                  onPressed: () => setState(() { if (_seats > 1) _seats--; }),
                ),
                Text('$_seats', style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold)),
                IconButton(
                  icon: const Icon(Icons.add_circle_outline, size: 32),
                  onPressed: () => setState(() { 
                    if (_seats < (widget.tripData['available_seats'] as int)) _seats++; 
                  }),
                ),
              ],
            ),
            const SizedBox(height: 24),
            const Text('Oferta Económica (S/ )', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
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
                    _offer = parsed;
                  }
                },
              ),
            ),
            const SizedBox(height: 32),
            ElevatedButton(
              onPressed: _isLoading ? null : _bookTrip,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                backgroundColor: Colors.blue[800],
              ),
              child: _isLoading 
                  ? const CircularProgressIndicator(color: Colors.white)
                  : const Text('Solicitar Reserva', style: TextStyle(color: Colors.white, fontSize: 18)),
            ),
          ],
        ),
      ),
    );
  }

  void _showConfirmationDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reserva Pendiente'),
        content: const Text('Esperando la confirmación del conductor. Te notificaremos cuando acepte tu oferta.'),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context); // close dialog
              context.go('/home'); // return to home
            },
            child: const Text('Entendido'),
          ),
        ],
      ),
    );
  }
}
