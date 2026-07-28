import 'package:flutter/material.dart';

class HistoryDetailsView extends StatelessWidget {
  final Map<String, dynamic> itemData;
  const HistoryDetailsView({super.key, required this.itemData});

  String _formatDate(String isoDate) {
    try {
      final date = DateTime.parse(isoDate).toLocal();
      return '${date.day.toString().padLeft(2,'0')}/${date.month.toString().padLeft(2,'0')}/${date.year} ${date.hour.toString().padLeft(2,'0')}:${date.minute.toString().padLeft(2,'0')}';
    } catch(e) {
      return '';
    }
  }

  @override
  Widget build(BuildContext context) {
    final type = itemData['history_type'] ?? '';
    final isCourier = type == 'courier';
    
    return Scaffold(
      appBar: AppBar(
        title: const Text('Detalles de la Actividad'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Resumen General
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Estado: ${itemData['status'] ?? ''}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    const SizedBox(height: 8),
                    Text('Fecha: ${_formatDate(itemData['created_at'] ?? '')}'),
                    const SizedBox(height: 8),
                    Text('Precio final: ${itemData['offer_price'] ?? ''}', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.green)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            
            // Ruta o Detalles Principales
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Ruta', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    const Divider(),
                    if (itemData['origin'] != null) ...[
                      const SizedBox(height: 8),
                      Text('Origen: ${itemData['origin']}'),
                    ],
                    if (itemData['destination'] != null) ...[
                      const SizedBox(height: 8),
                      Text('Destino: ${itemData['destination']}'),
                    ],
                    if (itemData['package_details'] != null) ...[
                      const SizedBox(height: 16),
                      const Text('Detalles del Paquete', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      const Divider(),
                      Text(itemData['package_details']),
                    ]
                  ],
                ),
              ),
            ),
            
            // Fotos del envío / Evidencias (Para Courier)
            if (isCourier) ...[
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Evidencias del Envío', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      const Divider(),
                      const SizedBox(height: 8),
                      if (itemData['package_photo_url'] != null) ...[
                        const Text('Foto Original:'),
                        const SizedBox(height: 8),
                        Image.network(
                          itemData['package_photo_url'],
                          height: 150,
                          width: double.infinity,
                          fit: BoxFit.cover,
                        ),
                        const SizedBox(height: 16),
                      ],
                      if (itemData['delivery_proof_url'] != null) ...[
                        const Text('Foto de Entrega (Repartidor):'),
                        const SizedBox(height: 8),
                        Image.network(
                          itemData['delivery_proof_url'],
                          height: 150,
                          width: double.infinity,
                          fit: BoxFit.cover,
                        ),
                      ] else ...[
                        const Text('No hay foto de entrega disponible.'),
                      ]
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
