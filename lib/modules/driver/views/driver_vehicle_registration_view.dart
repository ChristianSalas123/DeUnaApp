import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../core/services/database_service.dart';
import '../../../../core/services/auth_service.dart';

class DriverVehicleRegistrationView extends StatefulWidget {
  final String targetMode; // 'Chofer' o 'Repartidor'
  final bool isEditing;

  const DriverVehicleRegistrationView({
    super.key, 
    this.targetMode = 'Chofer',
    this.isEditing = false,
  });

  @override
  State<DriverVehicleRegistrationView> createState() => _DriverVehicleRegistrationViewState();
}

class _DriverVehicleRegistrationViewState extends State<DriverVehicleRegistrationView> {
  final _modelController = TextEditingController();
  final _plateController = TextEditingController();
  late String _selectedCategory;
  String? _existingPhotoUrl;
  XFile? _selectedImage;
  bool _isLoading = true;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _selectedCategory = widget.targetMode == 'Repartidor' ? 'Motocicleta' : 'Taxi';
    _loadExistingVehicle();
  }

  Future<void> _loadExistingVehicle() async {
    final user = AuthService().currentUser;
    if (user != null) {
      final vehicle = await DatabaseService().getDriverVehicle(user.id, mode: widget.targetMode);
      if (vehicle != null && mounted) {
        setState(() {
          _modelController.text = vehicle['model'] ?? '';
          _plateController.text = vehicle['plate'] ?? '';
          _selectedCategory = vehicle['category'] ?? 'Taxi';
          _existingPhotoUrl = vehicle['photo_url'];
        });
      }
    }
    if (mounted) {
      setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _modelController.dispose();
    _plateController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final ImagePicker picker = ImagePicker();
    final XFile? image = await picker.pickImage(source: ImageSource.gallery, imageQuality: 70);
    
    if (image != null) {
      setState(() {
        _selectedImage = image;
      });
    }
  }

  Future<void> _saveVehicle() async {
    if (_modelController.text.trim().isEmpty || _plateController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Por favor llena todos los campos')));
      return;
    }

    setState(() => _isSaving = true);
    
    try {
      final user = AuthService().currentUser;
      if (user == null) throw Exception('No hay usuario activo');

      String? photoUrl = _existingPhotoUrl;
      
      if (_selectedImage != null) {
        final bytes = await _selectedImage!.readAsBytes();
        final ext = _selectedImage!.name.split('.').last;
        photoUrl = await DatabaseService().uploadDriverVehiclePhoto(bytes, ext, user.id);
      }

      final vehicle = await DatabaseService().getDriverVehicle(user.id, mode: widget.targetMode);
      
      if (vehicle != null) {
        await DatabaseService().updateDriverVehicle(
          driverUid: user.id,
          category: _selectedCategory,
          model: _modelController.text.trim(),
          plate: _plateController.text.trim(),
          mode: widget.targetMode,
          photoUrl: photoUrl,
        );
      } else {
        await DatabaseService().registerDriverVehicle(
          driverUid: user.id,
          category: _selectedCategory,
          model: _modelController.text.trim(),
          plate: _plateController.text.trim(),
          mode: widget.targetMode,
          photoUrl: photoUrl,
        );
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Vehículo guardado exitosamente')));
        if (widget.isEditing) {
          context.pop(); // Regresar a configuración
        } else {
          context.go('/driver/home', extra: widget.targetMode); // Entrar a modo chofer/repartidor
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isEditing ? 'Mi Vehículo' : 'Registra tu Vehículo'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (!widget.isEditing)
              const Padding(
                padding: EdgeInsets.only(bottom: 24.0),
                child: Text(
                  'Antes de empezar a trabajar, necesitamos algunos datos del vehículo que usarás.',
                  style: TextStyle(fontSize: 16, color: Colors.grey),
                  textAlign: TextAlign.center,
                ),
              ),
            
            DropdownButtonFormField<String>(
              value: _selectedCategory,
              decoration: const InputDecoration(
                labelText: 'Categoría del Vehículo',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.category),
              ),
              items: widget.targetMode == 'Repartidor'
                  ? const [
                      DropdownMenuItem(value: 'Motocicleta', child: Text('Motocicleta')),
                      DropdownMenuItem(value: 'Bicicleta', child: Text('Bicicleta')),
                      DropdownMenuItem(value: 'Scooter', child: Text('Scooter')),
                      DropdownMenuItem(value: 'Auto', child: Text('Auto')),
                    ]
                  : const [
                      DropdownMenuItem(value: 'Taxi', child: Text('Taxi')),
                      DropdownMenuItem(value: 'Mototaxi', child: Text('Mototaxi')),
                      DropdownMenuItem(value: 'Minivan', child: Text('Minivan')),
                    ],
              onChanged: (value) {
                if (value != null) {
                  setState(() => _selectedCategory = value);
                }
              },
            ),
            const SizedBox(height: 16),
            
            TextField(
              controller: _modelController,
              decoration: const InputDecoration(
                labelText: 'Marca y Modelo',
                hintText: 'Ej. Toyota Yaris, Honda CGL125',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.directions_car),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _plateController,
              textCapitalization: TextCapitalization.characters,
              decoration: const InputDecoration(
                labelText: 'Placa del Vehículo',
                hintText: 'Ej. ABC-123',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.pin),
              ),
            ),
            const SizedBox(height: 24),
            
            const Text('Foto del vehículo (Opcional pero recomendado)', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            GestureDetector(
              onTap: _pickImage,
              child: Container(
                height: 180,
                decoration: BoxDecoration(
                  color: Colors.grey[800],
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey),
                  image: _selectedImage == null && _existingPhotoUrl != null && _existingPhotoUrl!.isNotEmpty
                      ? DecorationImage(
                          image: NetworkImage(_existingPhotoUrl!),
                          fit: BoxFit.cover,
                        )
                      : null,
                ),
                child: _selectedImage != null
                    ? const Center(child: Icon(Icons.check_circle, color: Colors.green, size: 60))
                    : (_existingPhotoUrl == null || _existingPhotoUrl!.isEmpty
                        ? const Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.camera_alt, size: 40, color: Colors.grey),
                              SizedBox(height: 8),
                              Text('Toca para subir foto de galería', style: TextStyle(color: Colors.grey)),
                            ],
                          )
                        : null),
              ),
            ),
            
            const SizedBox(height: 40),
            ElevatedButton(
              onPressed: _isSaving ? null : _saveVehicle,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                backgroundColor: Colors.blue,
              ),
              child: _isSaving
                  ? const CircularProgressIndicator(color: Colors.white)
                  : Text(
                      widget.isEditing ? 'Guardar Cambios' : 'Registrar y Continuar', 
                      style: const TextStyle(fontSize: 18, color: Colors.white)
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
