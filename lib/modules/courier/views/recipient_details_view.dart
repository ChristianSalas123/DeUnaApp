import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../models/courier_request_data.dart';

class RecipientDetailsView extends StatefulWidget {
  const RecipientDetailsView({super.key});

  @override
  State<RecipientDetailsView> createState() => _RecipientDetailsViewState();
}

class _RecipientDetailsViewState extends State<RecipientDetailsView> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Datos del Destinatario')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'Nombre Completo',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.person),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _phoneController,
              decoration: const InputDecoration(
                labelText: 'Teléfono',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.phone),
              ),
              keyboardType: TextInputType.phone,
            ),
            const SizedBox(height: 16),
            const TextField(
              decoration: InputDecoration(
                labelText: 'Referencia del lugar (opcional)',
                hintText: 'Ej. Dejar en recepción, timbre 3B',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.notes),
              ),
              maxLines: 2,
            ),
            const Spacer(),
            ElevatedButton(
              onPressed: () {
                CourierRequestData().recipientName = _nameController.text.isNotEmpty ? _nameController.text : 'Destinatario';
                CourierRequestData().recipientPhone = _phoneController.text.isNotEmpty ? _phoneController.text : 'Sin teléfono';
                context.push('/courier/offer');
              },
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                backgroundColor: Colors.orange,
              ),
              child: const Text('Ir a Oferta y Confirmación', style: TextStyle(color: Colors.white, fontSize: 16)),
            ),
          ],
        ),
      ),
    );
  }
}
