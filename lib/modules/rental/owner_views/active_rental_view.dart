import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:go_router/go_router.dart';

class OwnerActiveRentalView extends StatefulWidget {
  const OwnerActiveRentalView({super.key});

  @override
  State<OwnerActiveRentalView> createState() => _OwnerActiveRentalViewState();
}

class _OwnerActiveRentalViewState extends State<OwnerActiveRentalView> {
  final MapController _mapController = MapController();
  final LatLng _vehiclePosition = const LatLng(-12.046374, -77.042793);
  final LatLng _clientPosition = const LatLng(-12.047500, -77.041000);

  List<Marker> _buildMarkers() {
    return [
      Marker(
        point: _vehiclePosition,
        width: 80,
        height: 80,
        child: const Column(
          children: [
            Icon(Icons.location_on, color: Colors.blue, size: 40),
            Text('Vehículo', style: TextStyle(color: Colors.black, backgroundColor: Colors.white, fontSize: 10)),
          ],
        ),
      ),
      Marker(
        point: _clientPosition,
        width: 80,
        height: 80,
        child: const Column(
          children: [
            Icon(Icons.location_on, color: Colors.orange, size: 40),
            Text('Cliente', style: TextStyle(color: Colors.black, backgroundColor: Colors.white, fontSize: 10)),
          ],
        ),
      ),
    ];
  }

  void _showEndRentalDialog() {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: const Color(0xFF1E1E1E),
          title: const Text('Finalizar Alquiler', style: TextStyle(color: Colors.white)),
          content: const Text(
            '¿El vehículo ha sido devuelto y has comprobado que está en buenas condiciones?',
            style: TextStyle(color: Colors.grey),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancelar', style: TextStyle(color: Colors.grey)),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context); // Cerrar dialogo
                context.go('/owner/home'); // Volver al inicio
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Alquiler finalizado exitosamente. Ganancias liberadas.')),
                );
              },
              style: ElevatedButton.styleFrom(backgroundColor: Colors.teal),
              child: const Text('Confirmar Devolución', style: TextStyle(color: Colors.white)),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: _vehiclePosition,
              initialZoom: 15.0,
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.duna.app',
              ),
              MarkerLayer(markers: _buildMarkers()),
            ],
          ),
          
          // App Bar Overlay
          Positioned(
            top: 40,
            left: 16,
            child: CircleAvatar(
              backgroundColor: Colors.white,
              child: IconButton(
                icon: const Icon(Icons.arrow_back, color: Colors.black),
                onPressed: () => context.pop(),
              ),
            ),
          ),
          
          Positioned(
            top: 40,
            right: 16,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.teal,
                borderRadius: BorderRadius.circular(24),
              ),
              child: const Row(
                children: [
                  Icon(Icons.timer, color: Colors.white, size: 16),
                  SizedBox(width: 8),
                  Text('1 día, 4 horas rest.', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                ],
              ),
            ),
          ),

          // Bottom Sheet info
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              padding: const EdgeInsets.all(24.0),
              decoration: const BoxDecoration(
                color: Color(0xFF121212),
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                boxShadow: [BoxShadow(color: Colors.black54, blurRadius: 10, offset: Offset(0, -5))],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey, borderRadius: BorderRadius.circular(2))),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      const CircleAvatar(
                        radius: 24,
                        backgroundColor: Colors.grey,
                        child: Icon(Icons.person, color: Colors.white, size: 30),
                      ),
                      const SizedBox(width: 16),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Miguel Vargas', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                            Text('Arrendatario actual', style: TextStyle(color: Colors.grey, fontSize: 14)),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () {},
                        icon: const Icon(Icons.call, color: Colors.teal),
                        style: IconButton.styleFrom(backgroundColor: Colors.teal.withOpacity(0.2)),
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        onPressed: () {},
                        icon: const Icon(Icons.message, color: Colors.teal),
                        style: IconButton.styleFrom(backgroundColor: Colors.teal.withOpacity(0.2)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  const Divider(color: Colors.grey),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Toyota Yaris 2021', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                          Text('Placa: ABC-123', style: TextStyle(color: Colors.grey)),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          const Text('Ganancia Total', style: TextStyle(color: Colors.grey)),
                          Text('S/ 220.00', style: TextStyle(color: Colors.teal, fontWeight: FontWeight.bold, fontSize: 18)),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _showEndRentalDialog,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: const Text('Finalizar Alquiler', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                    ),
                  )
                ],
              ),
            ),
          )
        ],
      ),
    );
  }
}
