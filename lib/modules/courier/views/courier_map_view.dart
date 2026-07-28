import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/services/geocoding_service.dart';
import '../models/courier_request_data.dart';

class CourierMapView extends StatefulWidget {
  const CourierMapView({super.key});

  @override
  State<CourierMapView> createState() => _CourierMapViewState();
}

class _CourierMapViewState extends State<CourierMapView> {
  final MapController _mapController = MapController();
  final LatLng _initialCenter = const LatLng(-12.046374, -77.042793);
  LatLng? _originCoords;
  List<LatLng?> _destCoords = [null];
  bool _isMapFullscreen = false;
  
  // -1 para Origen, 0+ para destinos
  int _selectingIndex = -1;

  final TextEditingController _originController = TextEditingController();
  final List<TextEditingController> _destinations = [TextEditingController()];

  @override
  void initState() {
    super.initState();
    _originCoords = _initialCenter;
  }

  @override
  void dispose() {
    _originController.dispose();
    for (var controller in _destinations) {
      controller.dispose();
    }
    super.dispose();
  }

  void _addDestination() {
    setState(() {
      _destinations.add(TextEditingController());
      _destCoords.add(null);
    });
  }

  void _removeDestination(int index) {
    setState(() {
      _destinations[index].dispose();
      _destinations.removeAt(index);
      _destCoords.removeAt(index);
    });
  }

  Widget _buildLocationInput({
    required IconData leadingIcon,
    required String title,
    required String hint,
    required TextEditingController controller,
    required VoidCallback onMapTap,
    VoidCallback? onRemove,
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
          if (onRemove != null)
            IconButton(
              icon: const Icon(Icons.close, color: Colors.red, size: 20),
              onPressed: onRemove,
              constraints: const BoxConstraints(),
              padding: const EdgeInsets.symmetric(horizontal: 8),
            ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4.0),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.orange.withOpacity(0.2),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.orange),
              ),
              child: IconButton(
                icon: const Icon(Icons.map, color: Colors.orange, size: 20),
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
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.7,
        ),
        decoration: const BoxDecoration(
          color: Color(0xFF121212),
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          boxShadow: [
            BoxShadow(color: Colors.black54, blurRadius: 10, offset: Offset(0, -5)),
          ],
        ),
        padding: const EdgeInsets.all(24.0),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Introduce ruta de envío',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white),
              ),
              const SizedBox(height: 20),
              _buildLocationInput(
                leadingIcon: Icons.unarchive,
                title: 'Recojo',
                hint: '¿Dónde recogemos el paquete?',
                controller: _originController,
                onMapTap: () {
                  setState(() {
                    _selectingIndex = -1;
                    _isMapFullscreen = true;
                  });
                },
              ),
              ...List.generate(_destinations.length, (index) {
                return _buildLocationInput(
                  leadingIcon: Icons.archive,
                  title: 'Destino ${index + 1}',
                  hint: '¿A dónde lo enviamos?',
                  controller: _destinations[index],
                  onMapTap: () {
                    setState(() {
                      _selectingIndex = index;
                      _isMapFullscreen = true;
                    });
                  },
                  onRemove: _destinations.length > 1 ? () => _removeDestination(index) : null,
                );
              }),
              TextButton.icon(
                onPressed: _addDestination,
                icon: const Icon(Icons.add, color: Colors.orange),
                label: const Text('Agregar otro punto de entrega', style: TextStyle(color: Colors.orange)),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () {
                  CourierRequestData().origin = _originController.text.isNotEmpty ? _originController.text : 'Ubicación actual';
                  CourierRequestData().destination = _destinations.first.text.isNotEmpty ? _destinations.first.text : 'Destino seleccionado';
                  CourierRequestData().originLat = _originCoords?.latitude;
                  CourierRequestData().originLng = _originCoords?.longitude;
                  CourierRequestData().destLat = _destCoords.first?.latitude;
                  CourierRequestData().destLng = _destCoords.first?.longitude;
                  context.push('/courier/package_details');
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFFFD700),
                  foregroundColor: Colors.black,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text('Continuar a Detalles', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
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
          final currentCoords = _selectingIndex == -1 ? _originCoords : _destCoords[_selectingIndex];
          if (currentCoords == null) return;
          
          showDialog(
            context: context,
            barrierDismissible: false,
            builder: (context) => const Center(child: CircularProgressIndicator(color: Color(0xFFFFD700))),
          );

          final address = await GeocodingService.getAddressFromLatLng(currentCoords);

          if (mounted) {
            Navigator.pop(context);
            setState(() {
              _isMapFullscreen = false;
              if (_selectingIndex == -1) {
                _originController.text = address;
              } else {
                _destinations[_selectingIndex].text = address;
              }
            });
          }
        },
        style: ElevatedButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: 16),
          backgroundColor: const Color(0xFFFFD700),
        ),
        child: Text(
          _selectingIndex == -1 ? 'Confirmar Origen' : 'Confirmar Destino ${_selectingIndex + 1}',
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
          icon: const CircleAvatar(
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
                    if (_selectingIndex == -1) {
                      _originCoords = point;
                    } else {
                      _destCoords[_selectingIndex] = point;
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
                  for (var coord in _destCoords)
                    if (coord != null)
                      Marker(
                        point: coord,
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
