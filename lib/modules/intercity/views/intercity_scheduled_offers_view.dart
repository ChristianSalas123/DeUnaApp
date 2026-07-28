import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'dart:async';
import '../../../../core/services/database_service.dart';
import '../../../../core/services/chat_overlay_manager.dart';

class IntercityScheduledOffersView extends StatefulWidget {
  final int requestId;
  const IntercityScheduledOffersView({super.key, required this.requestId});

  @override
  State<IntercityScheduledOffersView> createState() => _IntercityScheduledOffersViewState();
}

class _IntercityScheduledOffersViewState extends State<IntercityScheduledOffersView> {
  List<Map<String, dynamic>> _offers = [];
  final Map<String, dynamic> _vehicleData = {};
  final Map<String, Map<String, dynamic>> _driverProfiles = {};
  StreamSubscription? _offersSubscription;

  @override
  void initState() {
    super.initState();
    _listenToOffers();
  }

  void _listenToOffers() {
    _offersSubscription = DatabaseService().listenToIntercityOffers(widget.requestId).listen((offers) async {
      if (!mounted) return;
      
      for (var offer in offers) {
        final driverUid = offer['driver_uid'];
        if (driverUid != null) {
          if (!_vehicleData.containsKey(driverUid)) {
            final vehicle = await DatabaseService().getDriverVehicle(driverUid, mode: 'Chofer');
            if (mounted && vehicle != null) {
              setState(() {
                _vehicleData[driverUid] = vehicle;
              });
            }
          }
          if (!_driverProfiles.containsKey(driverUid)) {
            final profile = await DatabaseService().getUserProfile(driverUid);
            if (mounted && profile != null) {
              setState(() => _driverProfiles[driverUid] = profile);
            }
          }
        }
      }
      
      if (mounted) {
        setState(() {
          _offers = offers.where((o) => o['status'] == 'PENDING').toList();
        });
      }
    });
  }

  void _acceptOffer(Map<String, dynamic> offer) async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(child: CircularProgressIndicator()),
    );

    try {
      await DatabaseService().acceptScheduledIntercity(widget.requestId, offer['driver_uid'], offer['offer_price']);
      await DatabaseService().updateIntercityOfferStatus(offer['id'], 'ACCEPTED');
      await DatabaseService().createNotification(
        uid: offer['driver_uid'],
        title: '¡Viaje Confirmado!',
        message: 'El pasajero aceptó tu propuesta para el viaje programado.',
        category: 'intercity',
        referenceId: widget.requestId,
      );

      if (mounted) {
        Navigator.pop(context); // cerrar loading
        
        final profile = _driverProfiles[offer['driver_uid']];
        ChatOverlayManager().openChat(
          referenceId: widget.requestId,
          category: 'ride',
          otherUserId: offer['driver_uid'],
          otherUserName: profile?['name'] ?? 'Conductor',
          otherUserPhoto: profile?['profile_url'],
          reason: 'Viaje Interprovincial',
        );
        
        context.go('/home');
      }
    } catch (e) {
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error al aceptar: $e')));
      }
    }
  }

  void _rejectOffer(Map<String, dynamic> offer) async {
    try {
      await DatabaseService().updateIntercityOfferStatus(offer['id'], 'REJECTED');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Oferta ignorada')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error al rechazar: $e')));
      }
    }
  }

  @override
  void dispose() {
    _offersSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Ofertas Recibidas'),
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
      ),
      backgroundColor: Colors.grey[200],
      body: _offers.isEmpty
          ? const Center(child: Text('No hay ofertas pendientes.'))
          : ListView.builder(
              padding: const EdgeInsets.all(16.0),
              itemCount: _offers.length,
              itemBuilder: (context, index) {
                final offer = _offers[index];
                final driverUid = offer['driver_uid'];
                final vehicle = _vehicleData[driverUid];
                final profile = _driverProfiles[driverUid];
                
                final driverName = profile?['name'] ?? 'Conductor';
                final driverRating = (profile?['rating'] as num?)?.toStringAsFixed(1) ?? 'Nuevo';
                final vehicleModel = vehicle?['model'] ?? 'Vehículo';
                final vehiclePlate = vehicle?['plate'] ?? 'Sin placa';
                final profileUrl = profile?['profile_url'];
                final vehicleUrl = vehicle?['vehicle_photo_url'];

                return Card(
                  margin: const EdgeInsets.only(bottom: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Auto Photo
                        if (vehicleUrl != null)
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: Image.network(
                              vehicleUrl,
                              height: 150,
                              width: double.infinity,
                              fit: BoxFit.cover,
                            ),
                          )
                        else
                          Container(
                            height: 150,
                            width: double.infinity,
                            decoration: BoxDecoration(
                              color: Colors.grey[300],
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(Icons.directions_car, size: 80, color: Colors.grey),
                          ),
                        
                        const SizedBox(height: 16),
                        
                        // Driver Info
                        Row(
                          children: [
                            CircleAvatar(
                              radius: 24,
                              backgroundImage: profileUrl != null ? NetworkImage(profileUrl) : null,
                              child: profileUrl == null ? const Icon(Icons.person) : null,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '$driverName - $driverRating ★',
                                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                                  ),
                                  Text(
                                    '$vehicleModel • $vehiclePlate',
                                    style: const TextStyle(color: Colors.grey),
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              'S/ ${offer['offer_price']}',
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 20, color: Colors.green),
                            ),
                          ],
                        ),
                        
                        const SizedBox(height: 16),
                        
                        // Action Icons (Phone, Message)
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.call, color: Colors.green),
                              onPressed: () {
                                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Función de llamada no disponible')));
                              },
                            ),
                            IconButton(
                              icon: const Icon(Icons.chat, color: Colors.blue),
                              onPressed: () {
                                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Función de mensaje no disponible')));
                              },
                            ),
                          ],
                        ),
                        
                        const Divider(),
                        
                        // Accept/Reject buttons
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                onPressed: () => _rejectOffer(offer),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: Colors.red,
                                  side: const BorderSide(color: Colors.red),
                                ),
                                child: const Text('Ignorar'),
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: ElevatedButton(
                                onPressed: () => _acceptOffer(offer),
                                style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
                                child: const Text('Confirmar', style: TextStyle(color: Colors.white)),
                              ),
                            ),
                          ],
                        )
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}
