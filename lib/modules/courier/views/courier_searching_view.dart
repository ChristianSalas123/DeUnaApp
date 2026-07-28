import 'dart:async';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/services/database_service.dart';

class CourierSearchingView extends StatefulWidget {
  final int? requestId;
  const CourierSearchingView({super.key, this.requestId});

  @override
  State<CourierSearchingView> createState() => _CourierSearchingViewState();
}

class _CourierSearchingViewState extends State<CourierSearchingView> with SingleTickerProviderStateMixin {
  late AnimationController _radarController;
  int _secondsPassed = 0;
  bool _autoAcceptFirst = false;
  StreamSubscription? _offersSubscription;
  List<Map<String, dynamic>> _offers = [];
  Map<String, Map<String, dynamic>> _vehicleData = {};
  Map<String, Map<String, dynamic>> _driverProfiles = {};
  bool _isBottomSheetOpen = false;

  @override
  void initState() {
    super.initState();
    _radarController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();

    _startTimer();
    
    if (widget.requestId != null) {
      _offersSubscription = DatabaseService().listenToCourierOffers(widget.requestId!).listen((data) async {
        if (!mounted) return;

        setState(() {
          _offers = data;
        });

        // Fetch vehicle and profile info
        for (var offer in data) {
          final driverUid = offer['driver_uid'];
          if (driverUid != null) {
            if (!_vehicleData.containsKey(driverUid)) {
              final vehicle = await DatabaseService().getDriverVehicle(driverUid, mode: 'Repartidor');
              if (mounted && vehicle != null) {
                setState(() => _vehicleData[driverUid] = vehicle);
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

        if (_offers.isNotEmpty) {
          if (_autoAcceptFirst) {
            _acceptOffer(_offers.first);
          } else {
            _showOffersBottomSheet();
          }
        }
      });
    }
  }

  void _acceptOffer(Map<String, dynamic> offer) async {
    _offersSubscription?.cancel();
    _timer?.cancel(); // Cancel timer to prevent timeout dialogs
    
    // Update the offer status
    await DatabaseService().updateCourierOfferStatus(offer['id'], 'ACCEPTED');
    // Update the courier request status
    await DatabaseService().acceptCourierRequest(widget.requestId!, offer['driver_uid'], offer['offer_price']);
    
    // Rechazar las demás ofertas
    for (var o in _offers) {
      if (o['id'] != offer['id']) {
        await DatabaseService().updateCourierOfferStatus(o['id'], 'REJECTED');
      }
    }

    if (mounted) {
      if (_isBottomSheetOpen) {
        Navigator.pop(context); // Cerrar bottom sheet
      }
      context.push('/courier/active', extra: offer);
    }
  }

  void _showOffersBottomSheet() {
    if (_isBottomSheetOpen) return;
    _isBottomSheetOpen = true;

    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1E1E1E),
      barrierColor: Colors.black.withOpacity(0.5),
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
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
                  const Text('Ofertas recibidas', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 16),
                  if (offersList.isEmpty)
                    const Text('Esperando ofertas...', style: TextStyle(color: Colors.grey)),
                  ...offersList.map((offer) {
                    final driverUid = offer['driver_uid'];
                    final vehicle = _vehicleData[driverUid];
                    final profile = _driverProfiles[driverUid];
                    
                    return Card(
                      color: const Color(0xFF2C2C2C),
                      margin: const EdgeInsets.only(bottom: 12),
                      child: ListTile(
                        leading: profile != null && profile['profile_url'] != null
                            ? CircleAvatar(
                                backgroundImage: NetworkImage(profile['profile_url']),
                                radius: 24,
                              )
                            : const CircleAvatar(backgroundColor: Colors.orange, child: Icon(Icons.person, color: Colors.white)),
                        title: Text(profile?['name'] ?? 'Repartidor', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('${(profile?['rating'] ?? 4.8)} ⭐ • A 2 min', style: const TextStyle(color: Colors.grey, fontSize: 12)),
                            if (vehicle != null)
                              Text('${vehicle['model']} • ${vehicle['plate']}', style: const TextStyle(color: Colors.blueAccent, fontSize: 12)),
                          ],
                        ),
                        trailing: Text(offer['offer_price'], style: const TextStyle(color: Colors.orange, fontSize: 20, fontWeight: FontWeight.bold)),
                        onTap: () {
                          _acceptOffer(offer);
                        },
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
        if (_secondsPassed == 60) {
          _showTimeoutOptions();
        }
      }
    });
  }

  void _showTimeoutOptions() {
    if (Navigator.canPop(context)) {
      Navigator.pop(context);
    }
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return AlertDialog(
          backgroundColor: const Color(0xFF1E1E1E),
          title: const Text('Búsqueda prolongada', style: TextStyle(color: Colors.white)),
          content: const Text(
            'Los repartidores están tardando en responder. ¿Deseas seguir esperando o cancelar?',
            style: TextStyle(color: Colors.grey),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context); // Cierra dialog
                context.pop(); // Vuelve atrás (cancela)
              },
              child: const Text('Cancelar', style: TextStyle(color: Colors.red)),
            ),
            ElevatedButton(
              onPressed: () {
                if (widget.requestId != null) {
                  DatabaseService().refreshRequestTime(widget.requestId!, 'courier');
                }
                Navigator.pop(context);
              },
              style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
              child: const Text('Seguir esperando', style: TextStyle(color: Colors.white)),
            ),
          ],
        );
      }
    );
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
                      color: Colors.orange.withOpacity(0.2),
                    ),
                  ),
                ),
                const SizedBox(height: 32),
                Text('Buscando repartidor... $_secondsPassed s', style: const TextStyle(fontSize: 18)),
                if (_secondsPassed > 10)
                  const Padding(
                    padding: EdgeInsets.only(top: 8.0),
                    child: Text('Esto está tomando un poco más de lo usual', style: TextStyle(color: Colors.grey)),
                  )
              ],
            ),
          ),
          Positioned(
            bottom: 30,
            left: 16,
            right: 16,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ElevatedButton(
                  onPressed: () {
                    setState(() {
                      _autoAcceptFirst = true;
                    });
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Se aceptará la primera oferta automáticamente')));
                    
                    if (_offers.isNotEmpty) {
                      _acceptOffer(_offers.first);
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _autoAcceptFirst ? Colors.green : const Color(0xFF1E1E1E),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    side: BorderSide(color: _autoAcceptFirst ? Colors.green : Colors.orange),
                  ),
                  child: Text(
                    _autoAcceptFirst ? 'Auto-aceptar activado' : 'Aceptar el 1er repartidor más cercano',
                    style: TextStyle(color: _autoAcceptFirst ? Colors.white : Colors.orange, fontWeight: FontWeight.bold),
                    textAlign: TextAlign.center,
                  ),
                ),
                const SizedBox(height: 12),
                ElevatedButton(
                  onPressed: () {
                    context.pop();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  child: const Text('Cancelar Búsqueda', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          )
        ],
      ),
    );
  }
}

