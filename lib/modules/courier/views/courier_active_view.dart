import 'dart:async';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/services/database_service.dart';

class CourierActiveView extends StatefulWidget {
  final Map<String, dynamic>? requestData;
  const CourierActiveView({super.key, this.requestData});

  @override
  State<CourierActiveView> createState() => _CourierActiveViewState();
}

class _CourierActiveViewState extends State<CourierActiveView> {
  StreamSubscription? _subscription;
  bool _isLoading = false;

  String _status = 'ACCEPTED';
  String _proofUrl = '';

  @override
  void initState() {
    super.initState();
    if (widget.requestData != null) {
      final reqId = widget.requestData!['request_id'] as int? ?? widget.requestData!['id'] as int;
      _subscription = DatabaseService().listenToCourierStatus(reqId).listen((data) {
        if (data.isNotEmpty && mounted) {
          final req = data.first;
          setState(() {
            _status = req['status'] ?? 'ACCEPTED';
            if (req['delivery_proof_url'] != null) {
              _proofUrl = req['delivery_proof_url'];
            }
          });

          if (_status == 'DELIVERED') {
            _subscription?.cancel();
            _showDeliveryProofDialog(context);
          }
        }
      });
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  String _getStatusText() {
    switch (_status) {
      case 'ACCEPTED':
        return 'Repartidor en camino al punto de recojo';
      case 'ARRIVED':
        return 'El repartidor está esperando afuera';
      case 'IN_PROGRESS':
        return 'En viaje al destino';
      case 'DELIVERED':
        return 'Paquete entregado';
      default:
        return 'Buscando repartidor...';
    }
  }

  double _getProgressValue() {
    switch (_status) {
      case 'ACCEPTED':
        return 0.3;
      case 'ARRIVED':
        return 0.5;
      case 'IN_PROGRESS':
        return 0.8;
      case 'DELIVERED':
        return 1.0;
      default:
        return 0.1;
    }
  }

  @override
  Widget build(BuildContext context) {
    final driverName = widget.requestData?['driver_uid'] != null ? 'Repartidor Asignado' : 'Buscando repartidor...';
    
    return Scaffold(
      appBar: AppBar(title: const Text('Envío en Curso')),
      body: Stack(
        children: [
          Container(color: Colors.grey[300]), // Mock Map
          Positioned(
            top: 16,
            left: 16,
            right: 16,
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    Text(_getStatusText(), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold), textAlign: TextAlign.center),
                    const SizedBox(height: 8),
                    LinearProgressIndicator(value: _getProgressValue(), color: Colors.orange),
                  ],
                ),
              ),
            ),
          ),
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
                    FutureBuilder<List<dynamic>>(
                      future: widget.requestData?['driver_uid'] != null 
                        ? Future.wait([
                            DatabaseService().getUserProfile(widget.requestData!['driver_uid']),
                            DatabaseService().getDriverVehicle(widget.requestData!['driver_uid'], mode: 'Repartidor'),
                          ])
                        : Future.value([null, null]),
                      builder: (context, snapshot) {
                        final profile = snapshot.data?[0] as Map<String, dynamic>?;
                        final vehicle = snapshot.data?[1] as Map<String, dynamic>?;
                        
                        final driverName = profile?['name'] ?? 'Repartidor Asignado';
                        final rating = (profile?['rating'] as num?)?.toStringAsFixed(1) ?? 'Nuevo';
                        final phone = profile?['phone'] ?? '';
                        
                        return ListTile(
                          leading: vehicle != null && vehicle['photo_url'] != null
                            ? CircleAvatar(
                                backgroundImage: NetworkImage(vehicle['photo_url']),
                                radius: 24,
                              )
                            : const CircleAvatar(backgroundColor: Colors.orange, child: Icon(Icons.person, color: Colors.white)),
                          title: Text('$driverName • $rating ⭐'),
                          subtitle: vehicle != null
                            ? Text('${vehicle['model']} • Placa: ${vehicle['plate']}${phone.isNotEmpty ? '\nTel: $phone' : ''}')
                            : Text(phone.isNotEmpty ? 'Tel: $phone' : 'Buscando detalles del vehículo...'),
                          trailing: const Icon(Icons.two_wheeler, size: 40, color: Colors.orange),
                        );
                      }
                    ),
                    const Divider(),
                    if (_status != 'DELIVERED')
                      const Padding(
                        padding: EdgeInsets.all(8.0),
                        child: Text('Esperando que el conductor confirme la entrega...', style: TextStyle(color: Colors.grey, fontStyle: FontStyle.italic)),
                      ),
                  ],
                ),
              ),
            ),
          )
        ],
      ),
    );
  }

  void _showDeliveryProofDialog(BuildContext context) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text('¡Paquete Entregado!', textAlign: TextAlign.center),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_proofUrl.isNotEmpty)
              Container(
                height: 250,
                width: double.infinity,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  image: DecorationImage(
                    image: NetworkImage(_proofUrl),
                    fit: BoxFit.cover,
                  ),
                ),
              )
            else
              Container(
                height: 150,
                width: double.infinity,
                color: Colors.grey[200],
                child: const Center(child: Icon(Icons.check_circle, size: 60, color: Colors.green)),
              ),
            const SizedBox(height: 16),
            const Text('El conductor ha marcado este paquete como entregado exitosamente.', textAlign: TextAlign.center),
          ],
        ),
        actions: [
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                context.push('/ride/rating', extra: widget.requestData); // Reutilizamos pantalla de rating
              },
              style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
              child: const Text('Aceptar y Calificar', style: TextStyle(color: Colors.white)),
            ),
          ),
        ],
      ),
    );
  }
}
