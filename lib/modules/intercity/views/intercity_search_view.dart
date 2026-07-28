import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/services/geocoding_service.dart';
import '../../../../core/services/database_service.dart';
import '../../../../core/services/auth_service.dart';

class IntercitySearchView extends StatefulWidget {
  const IntercitySearchView({super.key});

  @override
  State<IntercitySearchView> createState() => _IntercitySearchViewState();
}

class _IntercitySearchViewState extends State<IntercitySearchView> {
  final MapController _mapController = MapController();
  final LatLng _initialCenter = const LatLng(-12.046374, -77.042793);
  LatLng? _originCoords;
  LatLng? _destCoords;
  bool _isMapFullscreen = false;
  bool _isSelectingOrigin = true;

  final TextEditingController _originController = TextEditingController();
  final TextEditingController _destinationController = TextEditingController();
  final TextEditingController _offerController = TextEditingController(text: '45.0');
  final TextEditingController _cashController = TextEditingController();

  String _travelMode = 'Solo'; // Solo, Compartido, Paquete
  String _timing = 'Ahora'; // Ahora, Programar
  String _selectedPayment = 'Yape'; // Plin, Yape, Efectivo
  DateTime _selectedDate = DateTime.now();

  @override
  void initState() {
    super.initState();
    _originCoords = _initialCenter;
  }

  @override
  void dispose() {
    _originController.dispose();
    _destinationController.dispose();
    _offerController.dispose();
    _cashController.dispose();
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
                color: Colors.blue.shade800.withOpacity(0.2),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.blue.shade800),
              ),
              child: IconButton(
                icon: Icon(Icons.map, color: Colors.blue.shade800, size: 20),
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

  Widget _buildOptionChips({
    required List<Map<String, dynamic>> options,
    required String selectedValue,
    required Function(String) onChanged,
    Color activeColor = const Color(0xFFFFD700),
  }) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: options.map((item) {
          final title = item['title'] as String;
          final icon = item['icon'] as IconData;
          final isSelected = selectedValue == title;
          return GestureDetector(
            onTap: () => onChanged(title),
            child: Container(
              margin: const EdgeInsets.only(right: 8.0),
              padding: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 12.0),
              decoration: BoxDecoration(
                color: isSelected ? activeColor.withOpacity(0.2) : const Color(0xFF1E1E1E),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isSelected ? activeColor : Colors.grey.shade800,
                  width: 2,
                ),
              ),
              child: Row(
                children: [
                  Icon(icon, size: 20, color: isSelected ? activeColor : Colors.grey),
                  const SizedBox(width: 6),
                  Text(
                    title,
                    style: TextStyle(
                      color: isSelected ? activeColor : Colors.grey,
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                      fontSize: 14,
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
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Viaje Interprovincial',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white),
              ),
              const SizedBox(height: 20),
              _buildLocationInput(
                leadingIcon: Icons.my_location,
                title: 'Ciudad Origen',
                hint: '¿De dónde sales?',
                controller: _originController,
                onMapTap: () {
                  setState(() {
                    _isSelectingOrigin = true;
                    _isMapFullscreen = true;
                  });
                },
              ),
              _buildLocationInput(
                leadingIcon: Icons.location_on,
                title: 'Ciudad Destino',
                hint: '¿A dónde viajas?',
                controller: _destinationController,
                onMapTap: () {
                  setState(() {
                    _isSelectingOrigin = false;
                    _isMapFullscreen = true;
                  });
                },
              ),
              
              const SizedBox(height: 16),
              const Text('Modalidad', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.white)),
              const SizedBox(height: 8),
              _buildOptionChips(
                options: [
                  {'title': 'Solo', 'icon': Icons.person},
                  {'title': 'Compartido', 'icon': Icons.group},
                  {'title': 'Paquete', 'icon': Icons.inventory_2},
                ],
                selectedValue: _travelMode,
                onChanged: (val) => setState(() => _travelMode = val),
                activeColor: Colors.blue.shade300,
              ),

              const SizedBox(height: 16),
              const Text('¿Cuándo?', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.white)),
              const SizedBox(height: 8),
              _buildOptionChips(
                options: [
                  {'title': 'Ahora', 'icon': Icons.flash_on},
                  {'title': 'Programar', 'icon': Icons.calendar_month},
                ],
                selectedValue: _timing,
                onChanged: (val) => setState(() => _timing = val),
                activeColor: Colors.blue.shade300,
              ),

              if (_timing == 'Programar') ...[
                const SizedBox(height: 12),
                InkWell(
                  onTap: () async {
                    final date = await showDatePicker(
                      context: context,
                      initialDate: _selectedDate,
                      firstDate: DateTime.now(),
                      lastDate: DateTime.now().add(const Duration(days: 90)),
                    );
                    if (date != null) {
                      setState(() => _selectedDate = date);
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1E1E1E),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.grey.shade800),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('${_selectedDate.day}/${_selectedDate.month}/${_selectedDate.year}', style: const TextStyle(color: Colors.white)),
                        const Icon(Icons.calendar_today, color: Colors.white),
                      ],
                    ),
                  ),
                ),
              ],

              const SizedBox(height: 24),
              const Text('Tu Oferta (S/ )', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white), textAlign: TextAlign.center),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 64.0),
                child: TextField(
                  controller: _offerController,
                  keyboardType: TextInputType.number,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 40, fontWeight: FontWeight.bold, color: Colors.white),
                  decoration: const InputDecoration(
                    border: UnderlineInputBorder(),
                    prefixText: 'S/ ',
                    prefixStyle: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.grey),
                  ),
                ),
              ),

              const SizedBox(height: 24),
              const Text('Método de Pago', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.white)),
              const SizedBox(height: 8),
              _buildOptionChips(
                options: [
                  {'title': 'Plin', 'icon': Icons.qr_code},
                  {'title': 'Yape', 'icon': Icons.qr_code_2},
                  {'title': 'Efectivo', 'icon': Icons.payments},
                ],
                selectedValue: _selectedPayment,
                onChanged: (val) => setState(() => _selectedPayment = val),
                activeColor: const Color(0xFFFFD700),
              ),

              if (_selectedPayment == 'Efectivo') ...[
                const SizedBox(height: 12),
                TextField(
                  controller: _cashController,
                  keyboardType: TextInputType.number,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    labelText: '¿Con cuánto vas a pagar? (S/)',
                    labelStyle: const TextStyle(color: Colors.grey),
                    hintText: 'Ej. 50 (o deja vacío si es exacto)',
                    hintStyle: const TextStyle(color: Colors.grey),
                    border: const OutlineInputBorder(),
                    prefixText: 'S/ ',
                    prefixStyle: const TextStyle(color: Colors.grey),
                    enabledBorder: OutlineInputBorder(borderSide: BorderSide(color: Colors.grey.shade800)),
                    focusedBorder: const OutlineInputBorder(borderSide: BorderSide(color: Color(0xFFFFD700))),
                  ),
                ),
              ],

              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: () async {
                  if (_originController.text.isEmpty || _destinationController.text.isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Ingresa origen y destino')));
                    return;
                  }
                  
                  final user = AuthService().currentUser;
                  if (user == null) {
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Inicia sesión para continuar')));
                    return;
                  }
                  
                  showDialog(
                    context: context,
                    barrierDismissible: false,
                    builder: (context) => const Center(child: CircularProgressIndicator(color: Colors.blue)),
                  );
                  
                  try {
                    final request = await DatabaseService().createIntercityRequest(
                      uid: user.id,
                      origin: _originController.text,
                      destination: _destinationController.text,
                      date: _selectedDate.toIso8601String(),
                      travelMode: _travelMode,
                      offerPrice: _offerController.text.trim(),
                      paymentMethod: _selectedPayment,
                      originLat: _originCoords?.latitude,
                      originLng: _originCoords?.longitude,
                      destLat: _destCoords?.latitude,
                      destLng: _destCoords?.longitude,
                      timing: _timing,
                    );
                    
                    if (mounted) {
                      Navigator.pop(context); // Cerrar loading
                      if (_timing == 'Programar') {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Viaje programado publicado. Serás notificado cuando un conductor acepte.')),
                        );
                        context.go('/home');
                      } else {
                        context.push('/intercity/searching', extra: request['id']);
                      }
                    }
                  } catch (e) {
                    if (mounted) {
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
                    }
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue.shade800,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(
                  _timing == 'Ahora' ? 'Buscar conductores' : 'Publicar',
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)
                ),
              ),
              const SizedBox(height: 16),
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
          final currentCoords = _isSelectingOrigin ? _originCoords : _destCoords;
          if (currentCoords == null) return;
          
          showDialog(
            context: context,
            barrierDismissible: false,
            builder: (context) => const Center(child: CircularProgressIndicator(color: Colors.blue)),
          );

          final address = await GeocodingService.getAddressFromLatLng(currentCoords);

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
          backgroundColor: Colors.blue.shade800,
        ),
        child: Text(
          _isSelectingOrigin ? 'Confirmar Origen' : 'Confirmar Destino',
          style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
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
              initialZoom: 6.0,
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
