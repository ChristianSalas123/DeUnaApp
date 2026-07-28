import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../core/services/database_service.dart';
import '../../../../core/services/auth_service.dart';

class AddVehicleView extends StatefulWidget {
  final Map<String, dynamic>? vehicleToEdit;
  const AddVehicleView({super.key, this.vehicleToEdit});

  @override
  State<AddVehicleView> createState() => _AddVehicleViewState();
}

class _AddVehicleViewState extends State<AddVehicleView> {
  String _selectedType = 'Auto';
  final TextEditingController _brandController = TextEditingController();
  final TextEditingController _modelController = TextEditingController();
  final TextEditingController _yearController = TextEditingController();
  final TextEditingController _plateController = TextEditingController();
  
  final TextEditingController _hourPriceController = TextEditingController();
  final TextEditingController _dayPriceController = TextEditingController();
  final TextEditingController _weekPriceController = TextEditingController();
  final TextEditingController _securityDepositController = TextEditingController();

  @override
  void initState() {
    super.initState();
    if (widget.vehicleToEdit != null) {
      final v = widget.vehicleToEdit!;
      _selectedType = v['type'] ?? 'Auto';
      _brandController.text = v['brand'] ?? '';
      _modelController.text = v['model'] ?? '';
      _yearController.text = v['year']?.toString() ?? '';
      _plateController.text = v['plate'] ?? '';
      _hourPriceController.text = v['price_per_hour']?.toString() ?? '';
      _dayPriceController.text = v['price_per_day']?.toString() ?? '';
      _securityDepositController.text = v['security_deposit']?.toString() ?? '';
    }
  }

  final List<Map<String, dynamic>> _vehicleTypes = [
    {'name': 'Moto', 'icon': Icons.two_wheeler},
    {'name': 'Mototaxi', 'icon': Icons.electric_rickshaw},
    {'name': 'Auto', 'icon': Icons.directions_car},
    {'name': 'Minivan', 'icon': Icons.airport_shuttle},
    {'name': 'Camioneta', 'icon': Icons.car_rental},
    {'name': 'Camión', 'icon': Icons.local_shipping},
  ];

  final Map<String, Uint8List?> _photos = {
    'front': null,
    'property': null,
    'soat': null,
  };
  final Map<String, String> _extensions = {};

  bool _isLoading = false;

  Future<void> _pickImage(String docType) async {
    final ImagePicker picker = ImagePicker();
    final XFile? image = await picker.pickImage(source: ImageSource.gallery, imageQuality: 70);
    if (image != null) {
      final bytes = await image.readAsBytes();
      final ext = image.name.split('.').last;
      setState(() {
        _photos[docType] = bytes;
        _extensions[docType] = ext;
      });
    }
  }

  @override
  void dispose() {
    _brandController.dispose();
    _modelController.dispose();
    _yearController.dispose();
    _plateController.dispose();
    _hourPriceController.dispose();
    _dayPriceController.dispose();
    _weekPriceController.dispose();
    super.dispose();
  }

  Future<void> _saveVehicle() async {
    final user = AuthService().currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Inicia sesión para continuar')));
      return;
    }

    if (_brandController.text.isEmpty || _plateController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('La marca y la placa son obligatorias')));
      return;
    }

    final isEditing = widget.vehicleToEdit != null;
    if (!isEditing && (_photos['front'] == null || _photos['property'] == null || _photos['soat'] == null)) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Sube todas las fotos requeridas')));
      return;
    }

    setState(() => _isLoading = true);
    
    try {
      String? frontUrl;
      String? propertyUrl;
      String? soatUrl;

      if (_photos['front'] != null) frontUrl = await DatabaseService().uploadRentalVehiclePhoto(_photos['front']!, _extensions['front']!, user.id, 'front');
      if (_photos['property'] != null) propertyUrl = await DatabaseService().uploadRentalVehiclePhoto(_photos['property']!, _extensions['property']!, user.id, 'property');
      if (_photos['soat'] != null) soatUrl = await DatabaseService().uploadRentalVehiclePhoto(_photos['soat']!, _extensions['soat']!, user.id, 'soat');

      if (isEditing) {
        await DatabaseService().updateVehicle(
          id: widget.vehicleToEdit!['id'],
          type: _selectedType,
          brand: _brandController.text.trim(),
          model: _modelController.text.trim(),
          year: _yearController.text.trim(),
          plate: _plateController.text.trim(),
          pricePerHour: _hourPriceController.text.trim(),
          pricePerDay: _dayPriceController.text.trim(),
          securityDeposit: _securityDepositController.text.trim(),
          frontPhotoUrl: frontUrl,
          propertyCardUrl: propertyUrl,
          soatUrl: soatUrl,
        );
      } else {
        await DatabaseService().addVehicle(
          ownerUid: user.id,
          type: _selectedType,
          brand: _brandController.text.trim(),
          model: _modelController.text.trim(),
          year: _yearController.text.trim(),
          plate: _plateController.text.trim(),
          pricePerHour: _hourPriceController.text.trim(),
          pricePerDay: _dayPriceController.text.trim(),
          securityDeposit: _securityDepositController.text.trim(),
          frontPhotoUrl: frontUrl,
          propertyCardUrl: propertyUrl,
          soatUrl: soatUrl,
        );
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Vehículo registrado exitosamente')));
        context.pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Widget _buildVehicleChips() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: _vehicleTypes.map((item) {
          final name = item['name'] as String;
          final icon = item['icon'] as IconData;
          final isSelected = _selectedType == name;
          return GestureDetector(
            onTap: () => setState(() => _selectedType = name),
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

  Widget _buildTextField(String label, TextEditingController controller, {bool isNumber = false, String? prefix}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16.0),
      child: TextField(
        controller: controller,
        keyboardType: isNumber ? const TextInputType.numberWithOptions(decimal: true) : TextInputType.text,
        style: const TextStyle(color: Colors.white),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(color: Colors.grey),
          prefixText: prefix,
          prefixStyle: const TextStyle(color: Colors.grey),
          filled: true,
          fillColor: const Color(0xFF1E1E1E),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Colors.teal),
          ),
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0, top: 12.0),
      child: Text(title, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
    );
  }

  Widget _buildPhotoUpload(String label, IconData icon, String docType) {
    final hasPhoto = _photos[docType] != null;
    final isEditing = widget.vehicleToEdit != null;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 24),
      decoration: BoxDecoration(
        color: const Color(0xFF1E1E1E),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: hasPhoto ? Colors.teal : Colors.grey.shade800, style: BorderStyle.solid),
      ),
      child: Column(
        children: [
          Icon(hasPhoto ? Icons.check_circle : icon, size: 40, color: hasPhoto ? Colors.teal : Colors.grey),
          const SizedBox(height: 8),
          Text(label, style: TextStyle(color: hasPhoto ? Colors.teal : Colors.grey, fontWeight: hasPhoto ? FontWeight.bold : FontWeight.normal)),
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: () => _pickImage(docType),
            style: OutlinedButton.styleFrom(foregroundColor: Colors.teal, side: const BorderSide(color: Colors.teal)),
            child: Text(hasPhoto ? 'Cambiar Foto' : 'Subir Archivo'),
          )
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      appBar: AppBar(
        title: Text(widget.vehicleToEdit != null ? 'Editar Vehículo' : 'Registrar Vehículo'),
        backgroundColor: const Color(0xFF1E1E1E),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildSectionTitle('1. Tipo de Vehículo'),
            _buildVehicleChips(),
            const SizedBox(height: 16),
            
            _buildSectionTitle('2. Información de la Unidad'),
            _buildTextField('Marca (Ej. Toyota)', _brandController),
            _buildTextField('Modelo (Ej. Yaris)', _modelController),
            Row(
              children: [
                Expanded(child: _buildTextField('Año', _yearController, isNumber: true)),
                const SizedBox(width: 16),
                Expanded(child: _buildTextField('Placa', _plateController)),
              ],
            ),
            
            _buildSectionTitle('3. Documentos y Fotos (Obligatorio)'),
            _buildPhotoUpload('Foto Frontal del Vehículo', Icons.directions_car, 'front'),
            const SizedBox(height: 12),
            _buildPhotoUpload('Foto Tarjeta de Propiedad', Icons.badge, 'property'),
            const SizedBox(height: 12),
            _buildPhotoUpload('Foto SOAT / Seguro', Icons.security, 'soat'),
            
            _buildSectionTitle('4. Tarifas de Alquiler'),
            const Text('Puedes dejar en blanco los campos que no quieras ofrecer.', style: TextStyle(color: Colors.grey, fontSize: 12)),
            const SizedBox(height: 12),
            _buildTextField('Precio por Hora', _hourPriceController, isNumber: true, prefix: 'S/ '),
            _buildTextField('Precio por Día', _dayPriceController, isNumber: true, prefix: 'S/ '),
            _buildTextField('Precio por Semana', _weekPriceController, isNumber: true, prefix: 'S/ '),
            _buildTextField('Precio de Garantía', _securityDepositController, isNumber: true, prefix: 'S/ '),
            
            const SizedBox(height: 32),
            ElevatedButton(
              onPressed: _isLoading ? null : _saveVehicle,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.teal,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: _isLoading 
                ? const CircularProgressIndicator(color: Colors.white)
                : Text(widget.vehicleToEdit != null ? 'Guardar Cambios' : 'Publicar Vehículo', style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}
