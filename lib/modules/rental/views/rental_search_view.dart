import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/services/auth_service.dart';
import '../../../../core/services/database_service.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../../../../core/services/geocoding_service.dart';

class RentalSearchView extends StatefulWidget {
  const RentalSearchView({super.key});

  @override
  State<RentalSearchView> createState() => _RentalSearchViewState();
}

class _RentalSearchViewState extends State<RentalSearchView> {
  String _vehicleType = 'Auto';
  DateTime _startDate = DateTime.now();
  DateTime _endDate = DateTime.now().add(const Duration(days: 2));
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _budgetController = TextEditingController();
  final TextEditingController _locationController = TextEditingController(text: 'Mi ubicación actual');

  final MapController _mapController = MapController();
  final LatLng _initialCenter = const LatLng(-12.046374, -77.042793);
  LatLng? _pickupLocation;
  bool _isMapFullscreen = false;
  double _searchRadiusKm = 5.0; // 5 km por defecto

  final List<Map<String, dynamic>> _vehicleTypes = [
    {'name': 'Moto', 'icon': Icons.two_wheeler},
    {'name': 'Mototaxi', 'icon': Icons.electric_rickshaw},
    {'name': 'Auto', 'icon': Icons.directions_car},
    {'name': 'Minivan', 'icon': Icons.airport_shuttle},
    {'name': 'Camioneta', 'icon': Icons.car_rental},
    {'name': 'Camión', 'icon': Icons.local_shipping},
  ];

  @override
  void initState() {
    super.initState();
    _pickupLocation = _initialCenter;
  }

  @override
  void dispose() {
    _searchController.dispose();
    _budgetController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  Widget _buildVehicleChips() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: _vehicleTypes.map((item) {
          final name = item['name'] as String;
          final icon = item['icon'] as IconData;
          final isSelected = _vehicleType == name;
          return GestureDetector(
            onTap: () => setState(() => _vehicleType = name),
            child: Container(
              margin: const EdgeInsets.only(right: 12.0),
              padding: const EdgeInsets.symmetric(vertical: 12.0, horizontal: 16.0),
              decoration: BoxDecoration(
                color: isSelected ? Colors.teal.withOpacity(0.2) : const Color(0xFF1E1E1E),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isSelected ? Colors.teal : Colors.grey.shade800,
                  width: 2,
                ),
              ),
              child: Column(
                children: [
                  Icon(icon, size: 32, color: isSelected ? Colors.teal : Colors.grey),
                  const SizedBox(height: 8),
                  Text(
                    name,
                    style: TextStyle(
                      color: isSelected ? Colors.teal : Colors.grey,
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                    ),
                  ),
                ],
              ),
            ),
          );
        }).toList(),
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
          maxHeight: MediaQuery.of(context).size.height * 0.85,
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
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Alquiler de Movilidad',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white),
              ),
              const SizedBox(height: 20),

              // Buscador por nombre, modelo o lugar
              TextField(
                controller: _searchController,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  hintText: 'Buscar modelo o lugar...',
                  hintStyle: const TextStyle(color: Colors.grey),
                  prefixIcon: const Icon(Icons.search, color: Colors.grey),
                  filled: true,
                  fillColor: const Color(0xFF1E1E1E),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 24),
              
              const Text('Tipo de Vehículo', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              _buildVehicleChips(),
              const SizedBox(height: 24),

              // Ubicación con botón para mapa
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _locationController,
                      style: const TextStyle(color: Colors.white),
                      decoration: const InputDecoration(
                        labelText: 'Ubicación de búsqueda',
                        labelStyle: TextStyle(color: Colors.grey),
                        prefixIcon: Icon(Icons.location_on, color: Colors.grey),
                        enabledBorder: OutlineInputBorder(borderSide: BorderSide(color: Colors.grey)),
                        focusedBorder: OutlineInputBorder(borderSide: BorderSide(color: Colors.teal)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.teal.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.teal),
                    ),
                    child: IconButton(
                      icon: const Icon(Icons.map, color: Colors.teal),
                      onPressed: () {
                        setState(() {
                          _isMapFullscreen = true;
                        });
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () async {
                        final date = await showDatePicker(
                          context: context,
                          initialDate: _startDate,
                          firstDate: DateTime.now(),
                          lastDate: DateTime.now().add(const Duration(days: 180)),
                        );
                        if (date != null) setState(() => _startDate = date);
                      },
                      icon: const Icon(Icons.calendar_today, color: Colors.white, size: 18),
                      label: Text('Inicio: ${_startDate.day}/${_startDate.month}/${_startDate.year}', style: const TextStyle(color: Colors.white)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF1E1E1E),
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        side: const BorderSide(color: Colors.grey),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () async {
                        final date = await showDatePicker(
                          context: context,
                          initialDate: _endDate,
                          firstDate: _startDate,
                          lastDate: DateTime.now().add(const Duration(days: 180)),
                        );
                        if (date != null) setState(() => _endDate = date);
                      },
                      icon: const Icon(Icons.event, color: Colors.white, size: 18),
                      label: Text('Fin: ${_endDate.day}/${_endDate.month}/${_endDate.year}', style: const TextStyle(color: Colors.white)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF1E1E1E),
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        side: const BorderSide(color: Colors.grey),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 32),
              
              const Text('Oferta tu Presupuesto (S/ )', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white), textAlign: TextAlign.center),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 48.0),
                child: TextField(
                  controller: _budgetController,
                  keyboardType: TextInputType.number,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 40, fontWeight: FontWeight.bold, color: Colors.white),
                  decoration: const InputDecoration(
                    border: UnderlineInputBorder(),
                    prefixText: 'S/ ',
                    prefixStyle: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.grey),
                    hintText: '0.00',
                    hintStyle: TextStyle(color: Colors.grey),
                  ),
                ),
              ),
              const SizedBox(height: 32),

              ElevatedButton(
                onPressed: () {
                  final user = AuthService().currentUser;
                  if (user != null) {
                    // Fire and forget
                    DatabaseService().broadcastRentalSearch(
                      uid: user.id,
                      startDate: _startDate.toIso8601String(),
                      endDate: _endDate.toIso8601String(),
                      budget: _budgetController.text,
                      vehicleType: _vehicleType,
                    ).catchError((e) {
                      debugPrint('Error al publicar búsqueda en el radar: $e');
                    });
                  }

                  context.push('/rental/results', extra: {
                    'startDate': _startDate.toIso8601String(),
                    'endDate': _endDate.toIso8601String(),
                    'vehicleType': _vehicleType,
                    'budget': _budgetController.text,
                  });
                },
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  backgroundColor: Colors.teal,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text('Buscar Vehículos', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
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
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFF1E1E1E),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey.shade800),
            ),
            child: Column(
              children: [
                Text('Rango de búsqueda: ${_searchRadiusKm.toStringAsFixed(1)} km', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                Slider(
                  value: _searchRadiusKm,
                  min: 1.0,
                  max: 20.0,
                  activeColor: Colors.teal,
                  inactiveColor: Colors.grey.shade800,
                  onChanged: (val) {
                    setState(() {
                      _searchRadiusKm = val;
                    });
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: () async {
              if (_pickupLocation == null) return;
              
              showDialog(
                context: context,
                barrierDismissible: false,
                builder: (context) => const Center(child: CircularProgressIndicator(color: Colors.teal)),
              );

              final address = await GeocodingService.getAddressFromLatLng(_pickupLocation!);

              if (mounted) {
                Navigator.pop(context);
                setState(() {
                  _isMapFullscreen = false;
                  // Split the string and keep main part to avoid it being too long in rental
                  final mainAddress = address.split(',')[0];
                  _locationController.text = "$mainAddress (${_searchRadiusKm.toStringAsFixed(1)} km)";
                });
              }
            },
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
              backgroundColor: Colors.teal,
              minimumSize: const Size(double.infinity, 50),
            ),
            child: const Text(
              'Confirmar Área de Búsqueda',
              style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: const Color(0xFF121212),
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
              initialZoom: 13.0,
              onPositionChanged: (MapCamera position, bool hasGesture) {
                if (_isMapFullscreen && position.center != null && hasGesture) {
                  setState(() {
                    _pickupLocation = position.center;
                  });
                }
              },
              onTap: (tapPosition, point) {
                if (_isMapFullscreen) {
                  setState(() {
                    _pickupLocation = point;
                    _mapController.move(point, _mapController.camera.zoom);
                  });
                }
              },
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.duna.app',
              ),
              if (_pickupLocation != null)
                CircleLayer(
                  circles: [
                    CircleMarker(
                      point: _pickupLocation!,
                      radius: _searchRadiusKm * 1000,
                      useRadiusInMeter: true,
                      color: Colors.teal.withOpacity(0.3),
                      borderColor: Colors.teal,
                      borderStrokeWidth: 2,
                    ),
                  ],
                ),
            ],
          ),
          if (_isMapFullscreen)
            const Center(
              child: Padding(
                padding: EdgeInsets.only(bottom: 40.0),
                child: Icon(
                  Icons.location_pin,
                  color: Colors.teal,
                  size: 40,
                ),
              ),
            ),
          if (!_isMapFullscreen) _buildRouteForm(),
          if (_isMapFullscreen) _buildMapConfirmation(),
        ],
      ),
    );
  }
}
