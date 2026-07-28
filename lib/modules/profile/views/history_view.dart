import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/services/database_service.dart';
import '../../../../core/services/auth_service.dart';

class HistoryView extends StatefulWidget {
  const HistoryView({super.key});

  @override
  State<HistoryView> createState() => _HistoryViewState();
}

class _HistoryViewState extends State<HistoryView> {
  late Future<List<Map<String, dynamic>>> _historyFuture;
  
  @override
  void initState() {
    super.initState();
    _loadHistory();
  }
  
  void _loadHistory() {
    final uid = AuthService().currentUser?.id;
    // Chequear si el usuario es conductor verificando algún provider o rol si es necesario.
    // Por simplicidad, aquí lo mostramos como usuario cliente,
    // pero si tienes forma de saber que está en modo driver, pasas isDriver: true
    if (uid != null) {
      _historyFuture = DatabaseService().getUserHistory(uid, isDriver: false);
    } else {
      _historyFuture = Future.value([]);
    }
  }

  IconData _getIconForType(String type) {
    switch(type) {
      case 'ride': return Icons.local_taxi;
      case 'courier': return Icons.local_shipping;
      case 'intercity': return Icons.directions_bus;
      case 'rental': return Icons.car_rental;
      default: return Icons.history;
    }
  }
  
  String _getTitleForType(String type, Map<String, dynamic> item) {
    switch(type) {
      case 'ride': return 'Viaje a ${item['destination'] ?? ''}';
      case 'courier': return 'Envío a ${item['destination'] ?? ''}';
      case 'intercity': return 'Viaje a ${item['destination'] ?? ''}';
      case 'rental': return 'Alquiler de vehículo';
      default: return 'Actividad';
    }
  }

  String _formatDate(String isoDate) {
    try {
      final date = DateTime.parse(isoDate).toLocal();
      return '${date.day.toString().padLeft(2,'0')}/${date.month.toString().padLeft(2,'0')}/${date.year} ${date.hour.toString().padLeft(2,'0')}:${date.minute.toString().padLeft(2,'0')}';
    } catch(e) {
      return '';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Historial de Actividades')),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _historyFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          
          final history = snapshot.data;
          
          if (history == null || history.isEmpty) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.history_toggle_off, size: 64, color: Colors.grey),
                  SizedBox(height: 16),
                  Text('Aún no tienes actividades en tu historial', style: TextStyle(color: Colors.grey, fontSize: 16)),
                ],
              ),
            );
          }
          
          return ListView.builder(
            itemCount: history.length,
            itemBuilder: (context, index) {
              final item = history[index];
              final type = item['history_type'] ?? 'unknown';
              
              return ListTile(
                leading: CircleAvatar(
                  backgroundColor: Colors.black,
                  child: Icon(_getIconForType(type), color: const Color(0xFFFFD700)),
                ),
                title: Text(_getTitleForType(type, item)),
                subtitle: Text(_formatDate(item['created_at'] ?? '')),
                trailing: Text(
                  item['offer_price']?.toString() ?? '', 
                  style: const TextStyle(fontWeight: FontWeight.bold)
                ),
                onTap: () {
                  context.push('/profile/history_details', extra: item);
                },
              );
            },
          );
        },
      ),
    );
  }
}
