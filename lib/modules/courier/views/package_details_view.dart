import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import '../models/courier_request_data.dart';

class PackageDetailsView extends StatefulWidget {
  const PackageDetailsView({super.key});

  @override
  State<PackageDetailsView> createState() => _PackageDetailsViewState();
}

class _PackageDetailsViewState extends State<PackageDetailsView> {
  String _selectedWeight = '<5kg';
  final TextEditingController _descController = TextEditingController();
  bool _noProhibited = false;
  XFile? _selectedImage;

  @override
  void dispose() {
    _descController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Detalle del Paquete')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _descController,
              decoration: const InputDecoration(
                labelText: '¿Qué vas a enviar?',
                hintText: 'Ej. Documentos, ropa, repuestos',
                border: OutlineInputBorder(),
              ),
              maxLines: 2,
            ),
            const SizedBox(height: 24),
            const Text('Peso aproximado', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            Row(
              children: [
                Expanded(
                  child: RadioListTile<String>(
                    title: const Text('<5kg'),
                    value: '<5kg',
                    groupValue: _selectedWeight,
                    onChanged: (val) => setState(() => _selectedWeight = val!),
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
                Expanded(
                  child: RadioListTile<String>(
                    title: const Text('5-15kg'),
                    value: '5-15kg',
                    groupValue: _selectedWeight,
                    onChanged: (val) => setState(() => _selectedWeight = val!),
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
                Expanded(
                  child: RadioListTile<String>(
                    title: const Text('>15kg'),
                    value: '>15kg',
                    groupValue: _selectedWeight,
                    onChanged: (val) => setState(() => _selectedWeight = val!),
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            const Text('Foto del paquete (opcional)', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            GestureDetector(
              onTap: () async {
                final picker = ImagePicker();
                final image = await picker.pickImage(source: ImageSource.camera, imageQuality: 70);
                if (image != null) {
                  setState(() {
                    _selectedImage = image;
                  });
                }
              },
              child: Container(
                height: 120,
                decoration: BoxDecoration(
                  color: Colors.grey[200],
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.grey, style: BorderStyle.solid),
                ),
                child: _selectedImage == null 
                  ? const Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.camera_alt, size: 40, color: Colors.grey),
                        SizedBox(height: 8),
                        Text('Toca para tomar foto', style: TextStyle(color: Colors.grey)),
                      ],
                    )
                  : const Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.check_circle, size: 40, color: Colors.green),
                        SizedBox(height: 8),
                        Text('Foto seleccionada', style: TextStyle(color: Colors.green)),
                      ],
                    ),
              ),
            ),
            const SizedBox(height: 24),
            CheckboxListTile(
              title: const Text('Confirmo que no contiene artículos prohibidos, inflamables o ilegales.'),
              value: _noProhibited,
              onChanged: (val) {
                setState(() => _noProhibited = val ?? false);
              },
              controlAffinity: ListTileControlAffinity.leading,
              contentPadding: EdgeInsets.zero,
            ),
            const SizedBox(height: 32),
            ElevatedButton(
              onPressed: _noProhibited
                  ? () async {
                      CourierRequestData().packageDetails = '$_selectedWeight (${_descController.text})';
                      if (_selectedImage != null) {
                        CourierRequestData().packagePhotoBytes = await _selectedImage!.readAsBytes();
                        CourierRequestData().packagePhotoExt = _selectedImage!.name.split('.').last;
                      } else {
                        CourierRequestData().packagePhotoBytes = null;
                        CourierRequestData().packagePhotoExt = null;
                      }
                      if (mounted) context.push('/courier/recipient');
                    }
                  : null,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                backgroundColor: Colors.orange,
              ),
              child: const Text('Continuar a Datos del Destinatario', style: TextStyle(color: Colors.white, fontSize: 16)),
            ),
          ],
        ),
      ),
    );
  }
}
