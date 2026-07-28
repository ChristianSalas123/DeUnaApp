import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/services/database_service.dart';

class IntercityResultsView extends StatefulWidget {
  final Map<String, dynamic> searchArgs;
  const IntercityResultsView({super.key, required this.searchArgs});

  @override
  State<IntercityResultsView> createState() => _IntercityResultsViewState();
}

class _IntercityResultsViewState extends State<IntercityResultsView> {
  late Future<List<Map<String, dynamic>>> _tripsFuture;

  @override
  void initState() {
    super.initState();
    final origin = widget.searchArgs['origin'] as String? ?? 'Lima';
    final dest = widget.searchArgs['destination'] as String? ?? 'Ica';
    _tripsFuture = DatabaseService().searchIntercityTrips(origin, dest);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Viajes Disponibles')),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _tripsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          
          final trips = snapshot.data ?? [];
          if (trips.isEmpty) {
            return const Center(child: Text('No se encontraron viajes para esta ruta.'));
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16.0),
            itemCount: trips.length,
            itemBuilder: (context, index) {
              final trip = trips[index];
              return Card(
            margin: const EdgeInsets.only(bottom: 16.0),
            child: InkWell(
              onTap: () {
                context.push('/intercity/booking', extra: trip);
              },
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Salida: ${DateTime.parse(trip['departure_time']).toString().substring(0, 16)}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                        Text('S/ ${trip['price_per_seat']}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.blue)),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const CircleAvatar(child: Icon(Icons.person, size: 20)),
                        const SizedBox(width: 8),
                        Text('Vehículo: ${trip['vehicle_details']}'),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text('Asientos disponibles: ${trip['available_seats']} / ${trip['total_seats']}'),
                  ],
                ),
              ),
            ),
          );
        }, // Closes itemBuilder
      ); // Closes ListView.builder
    }, // Closes FutureBuilder builder
  ), // Closes FutureBuilder
); // Closes Scaffold
  } // Closes build
} // Closes class
