import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'dart:async';
import '../../../../core/services/database_service.dart';

class IntercitySearchingView extends StatefulWidget {
  final int requestId;
  const IntercitySearchingView({super.key, required this.requestId});

  @override
  State<IntercitySearchingView> createState() => _IntercitySearchingViewState();
}

class _IntercitySearchingViewState extends State<IntercitySearchingView> with SingleTickerProviderStateMixin {
  late AnimationController _radarController;
  int _secondsPassed = 0;
  List<Map<String, dynamic>> _offers = [];
  final Map<String, dynamic> _vehicleData = {};
  final Map<String, Map<String, dynamic>> _driverProfiles = {};
  StreamSubscription? _offersSubscription;
  bool _isBottomSheetOpen = false;

  @override
  void initState() {
    super.initState();
    _radarController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);

    _startTimer();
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
          _offers = offers;
        });

        if (_offers.isNotEmpty && !_isBottomSheetOpen) {
          _showOffersBottomSheet();
        }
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
      await DatabaseService().acceptIntercityOffer(widget.requestId, offer['driver_uid'], offer['offer_price']);
      await DatabaseService().updateIntercityOfferStatus(offer['id'], 'ACCEPTED');
      await DatabaseService().createNotification(
        uid: offer['driver_uid'],
        title: '¡Contraoferta Aceptada!',
        message: 'El pasajero aceptó tu precio para el viaje interprovincial.',
        category: 'driver',
        referenceId: widget.requestId,
      );

      if (mounted) {
        Navigator.pop(context); // cerrar loading
        if (_isBottomSheetOpen && Navigator.canPop(context)) {
          Navigator.pop(context); // cerrar bottom sheet
        }
        
        final request = await DatabaseService().listenToIntercityRequest(widget.requestId).first;
        context.pushReplacement('/intercity/active', extra: request.first);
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
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error al rechazar: $e')));
      }
    }
  }

  void _showOffersBottomSheet() {
    _isBottomSheetOpen = true;
    showModalBottomSheet(
      context: context,
      isDismissible: false,
      enableDrag: false,
      backgroundColor: const Color(0xFF1E1E1E),
      barrierColor: Colors.transparent,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (context) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setModalState) {
            final offersList = _offers;
            
            return Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: 16),
                      decoration: BoxDecoration(color: Colors.grey, borderRadius: BorderRadius.circular(2)),
                    ),
                  ),
                  const Text('Ofertas recibidas (Interprovincial)', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 16),
                  if (offersList.isEmpty)
                    const Text('Esperando ofertas...', style: TextStyle(color: Colors.grey)),
                  ...offersList.map((offer) {
                    final driverUid = offer['driver_uid'];
                    final vehicle = _vehicleData[driverUid];
                    final profile = _driverProfiles[driverUid];
                    final profileUrl = profile?['profile_url'];
                    final driverName = profile?['name'] ?? 'Conductor';
                    
                    return Card(
                      color: const Color(0xFF2C2C2C),
                      margin: const EdgeInsets.only(bottom: 12),
                      child: Column(
                        children: [
                          ListTile(
                            leading: profileUrl != null
                                ? CircleAvatar(
                                    backgroundImage: NetworkImage(profileUrl),
                                    radius: 24,
                                  )
                                : const CircleAvatar(backgroundColor: Colors.grey, child: Icon(Icons.person, color: Colors.white)),
                            title: Text(driverName, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (vehicle != null)
                                  Text('${vehicle['brand']} ${vehicle['model']} • ${vehicle['plate']}', style: const TextStyle(color: Colors.blueAccent, fontSize: 12)),
                              ],
                            ),
                            trailing: Text(offer['offer_price'], style: const TextStyle(color: Colors.greenAccent, fontSize: 20, fontWeight: FontWeight.bold)),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                            child: Row(
                              children: [
                                Expanded(
                                  child: OutlinedButton(
                                    onPressed: () => _rejectOffer(offer),
                                    style: OutlinedButton.styleFrom(foregroundColor: Colors.redAccent, side: const BorderSide(color: Colors.redAccent)),
                                    child: const Text('Rechazar'),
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
                            ),
                          )
                        ],
                      ),
                    );
                  }).toList(),
                  const SizedBox(height: 16),
                ],
              ),
            );
          },
        );
      },
    ).whenComplete(() {
      _isBottomSheetOpen = false;
    });
  }

  Timer? _timer;

  void _startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (mounted) {
        setState(() {
          _secondsPassed++;
        });
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _offersSubscription?.cancel();
    _radarController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          Container(color: Colors.grey[200]),
          Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ScaleTransition(
                  scale: _radarController,
                  child: Container(
                    width: 200,
                    height: 200,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.blue.withOpacity(0.2),
                    ),
                  ),
                ),
                const SizedBox(height: 32),
                Text('Buscando chofer... $_secondsPassed s', style: const TextStyle(fontSize: 18, color: Colors.black)),
              ],
            ),
          ),
          Positioned(
            bottom: 30,
            left: 16,
            right: 16,
            child: ElevatedButton(
              onPressed: () {
                context.pop();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              child: const Text('Cancelar Búsqueda', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            ),
          )
        ],
      ),
    );
  }
}
