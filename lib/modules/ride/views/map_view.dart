import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/services/geocoding_service.dart';

class MapView extends StatefulWidget {
  const MapView({super.key});

  @override
  State<MapView> createState() => _MapViewState();
}

class _MapViewState extends State<MapView> {
  final MapController _mapController = MapController();
  final LatLng _initialCenter = const LatLng(-12.046374, -77.042793);
  LatLng? _originCoords;
  LatLng? _destCoords;
  bool _isMapFullscreen = false;
  bool _isSelectingOrigin = true;

  final TextEditingController _originController = TextEditingController();
  final TextEditingController _destinationController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _originCoords = _initialCenter;
  }

  @override
  void dispose() {
    _originController.dispose();
    _destinationController.dispose();
    super.dispose();
  }

  Widget _buildLocationInput({
    required IconData leadingIcon,
    required String title,
    required String hint,
    required TextEditingController controller,
    required VoidCallback onMapTap,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
      decoration: BoxDecoration(
        color: const Color(0xFF1E1E1E),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade800),
      ),
      child: Row(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8.0),
            child: Icon(leadingIcon, color: Colors.white, size: 20),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (title.isNotEmpty)
                  Text(title, style: const TextStyle(color: Colors.grey, fontSize: 12)),
                TextField(
                  controller: controller,
                  decoration: InputDecoration(
                    hintText: hint,
                    hintStyle: const TextStyle(color: Colors.grey, fontSize: 14),
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(vertical: 4),
                  ),
                  style: const TextStyle(color: Colors.white, fontSize: 14),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4.0),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.blue.withOpacity(0.2),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.blue),
              ),
              child: IconButton(
                icon: const Icon(Icons.map, color: Colors.blue, size: 20),
                onPressed: onMapTap,
                constraints: const BoxConstraints(),
                padding: const EdgeInsets.all(8),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRouteForm() {
    return Positioned(
      bottom: 0,
      left: 0,
      right: 0,
      child: Container(
        decoration: const BoxDecoration(
          color: Color(0xFF121212),
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          boxShadow: [
            BoxShadow(color: Colors.black54, blurRadius: 10, offset: Offset(0, -5)),
          ],
        ),
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Introduce tu ruta',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white),
            ),
            const SizedBox(height: 20),
            _buildLocationInput(
              leadingIcon: Icons.person_pin_circle,
              title: 'Punto de partida',
              hint: '¿Dónde estás?',
              controller: _originController,
              onMapTap: () {
                setState(() {
                  _isSelectingOrigin = true;
                  _isMapFullscreen = true;
                });
              },
            ),
            _buildLocationInput(
              leadingIcon: Icons.search,
              title: 'Destino',
              hint: '¿A dónde vas?',
              controller: _destinationController,
              onMapTap: () {
                setState(() {
                  _isSelectingOrigin = false;
                  _isMapFullscreen = true;
                });
              },
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () {
                context.push('/ride/offer', extra: {
                  'origin': _originController.text.isNotEmpty ? _originController.text : 'Mi ubicación actual',
                  'destination': _destinationController.text.isNotEmpty ? _destinationController.text : 'Destino seleccionado',
                  'origin_lat': _originCoords?.latitude,
                  'origin_lng': _originCoords?.longitude,
                  'dest_lat': _destCoords?.latitude,
                  'dest_lng': _destCoords?.longitude,
                });
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFFFD700),
                foregroundColor: Colors.black,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text('Solicitar viaje', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMapConfirmation() {
    return Positioned(
      bottom: 30,
      left: 16,
      right: 16,
      child: ElevatedButton(
        onPressed: () async {
          final currentCoords = _isSelectingOrigin ? _originCoords : _destCoords;
          if (currentCoords == null) return;

          // Mostrar un indicador de carga
          showDialog(
            context: context,
            barrierDismissible: false,
            builder: (context) => const Center(child: CircularProgressIndicator(color: Color(0xFFFFD700))),
          );

          final address = await GeocodingService.getAddressFromLatLng(currentCoords);

          // Cerrar el indicador de carga
          if (mounted) {
            Navigator.pop(context);
            setState(() {
              _isMapFullscreen = false;
              if (_isSelectingOrigin) {
                _originController.text = address;
              } else {
                _destinationController.text = address;
              }
            });
          }
        },
        style: ElevatedButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: 16),
          backgroundColor: const Color(0xFFFFD700),
        ),
        child: Text(
          _isSelectingOrigin ? 'Confirmar Origen' : 'Confirmar Destino',
          style: const TextStyle(color: Colors.black, fontSize: 16, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: CircleAvatar(
            backgroundColor: Colors.white,
            child: Icon(Icons.arrow_back, color: Colors.black, size: 20),
          ),
          onPressed: () {
            if (_isMapFullscreen) {
              setState(() {
                _isMapFullscreen = false;
              });
            } else {
              context.go('/home');
            }
          },
        ),
      ),
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: _initialCenter,
              initialZoom: 15.0,
              onTap: (tapPosition, point) {
                if (_isMapFullscreen) {
                  setState(() {
                    if (_isSelectingOrigin) {
                      _originCoords = point;
                    } else {
                      _destCoords = point;
                    }
                  });
                }
              },
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.duna.app',
              ),
              MarkerLayer(
                markers: [
                  if (_originCoords != null)
                    Marker(
                      point: _originCoords!,
                      width: 40,
                      height: 40,
                      child: const Icon(
                        Icons.location_pin,
                        color: Colors.yellow,
                        size: 40,
                      ),
                    ),
                  if (_destCoords != null)
                    Marker(
                      point: _destCoords!,
                      width: 40,
                      height: 40,
                      child: const Icon(
                        Icons.location_pin,
                        color: Colors.green,
                        size: 40,
                      ),
                    ),
                ],
              ),
            ],
          ),
          if (!_isMapFullscreen) _buildRouteForm(),
          if (_isMapFullscreen) _buildMapConfirmation(),
        ],
      ),
    );
  }
}
