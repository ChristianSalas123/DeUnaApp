import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/services/database_service.dart';
import '../../../../core/services/auth_service.dart';

class RentalResultsView extends StatefulWidget {
  final Map<String, dynamic> searchArgs;
  const RentalResultsView({super.key, required this.searchArgs});

  @override
  State<RentalResultsView> createState() => _RentalResultsViewState();
}

class _RentalResultsViewState extends State<RentalResultsView> {
  late Future<List<Map<String, dynamic>>> _vehiclesFuture;

  @override
  void initState() {
    super.initState();
    _vehiclesFuture = DatabaseService().getAvailableVehicles();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Vehículos Disponibles')),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _vehiclesFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }

          var vehicles = snapshot.data ?? [];
          
          // Filtrar en memoria por tipo de vehículo (opcional, pero útil)
          final typeFilter = widget.searchArgs['vehicleType'] as String?;
          if (typeFilter != null && typeFilter.isNotEmpty && typeFilter != 'Todos') {
            vehicles = vehicles.where((v) => v['type'] == typeFilter).toList();
          }
          
          final currentUser = AuthService().currentUser;
          if (currentUser != null) {
            vehicles = vehicles.where((v) => v['owner_uid'] != currentUser.id).toList();
          }

          if (vehicles.isEmpty) {
            return const Center(child: Text('No hay vehículos disponibles.'));
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16.0),
            itemCount: vehicles.length,
            itemBuilder: (context, index) {
              final vehicle = vehicles[index];
              final String title = '${vehicle['brand'] ?? 'Auto'} ${vehicle['model'] ?? ''}'.trim();
              final String type = vehicle['type'] ?? 'Desconocido';
              
              return Card(
            margin: const EdgeInsets.only(bottom: 16.0),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () {
                context.push('/rental/details', extra: {
                  'vehicle': vehicle,
                  'searchArgs': widget.searchArgs,
                });
              },
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    height: 120,
                    decoration: BoxDecoration(
                      color: Colors.grey,
                      image: DecorationImage(
                        image: NetworkImage(vehicle['front_photo_url'] ?? 'https://images.unsplash.com/photo-1549317661-bd32c8ce0db2?auto=format&fit=crop&w=500&q=60'),
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                            Text('S/ ${vehicle['price_per_day'] ?? 120} / día', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.teal)),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text('Placa: ${vehicle['plate']} • Tipo: $type'),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            const CircleAvatar(radius: 12, child: Icon(Icons.person, size: 16)),
                            const SizedBox(width: 8),
                            const Text('Propietario'),
                            const Spacer(),
                            ElevatedButton(
                              onPressed: () {
                                context.push('/rental/details', extra: {
                                  'vehicle': vehicle,
                                  'searchArgs': widget.searchArgs,
                                });
                              },
                              style: ElevatedButton.styleFrom(backgroundColor: Colors.teal),
                              child: const Text('Ver Detalles', style: TextStyle(color: Colors.white)),
                            )
                          ],
                        )
                      ],
                    ),
                  )
                ],
              ),
            ),
          );
        }, // Closes itemBuilder
      ); // Closes ListView.builder
    }, // Closes FutureBuilder builder
  ), // Closes FutureBuilder
); // Closes Scaffold
  } // Closes build method
} // Closes class
