import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/services/database_service.dart';

class RatingView extends StatefulWidget {
  final Map<String, dynamic>? rideData;
  const RatingView({super.key, this.rideData});

  @override
  State<RatingView> createState() => _RatingViewState();
}

class _RatingViewState extends State<RatingView> {
  int _stars = 5;
  bool _isLoading = false;
  final TextEditingController _commentController = TextEditingController();

  void _submitRating() async {
    final driverUid = widget.rideData?['driver_uid'];
    if (driverUid != null) {
      setState(() => _isLoading = true);
      await DatabaseService().submitRating(driverUid, _stars);
      setState(() => _isLoading = false);
    }
    
    if (mounted) {
      context.go('/home');
    }
  }

  void _showReportDialog() {
    final reportController = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reportar Conductor', style: TextStyle(color: Colors.redAccent)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Describe el problema o incidencia que tuviste:'),
            const SizedBox(height: 16),
            TextField(
              controller: reportController,
              decoration: const InputDecoration(
                hintText: 'Escribe tu reporte aquí...',
                border: OutlineInputBorder(),
              ),
              maxLines: 4,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (reportController.text.trim().isEmpty) return;
              
              final reportedUid = widget.rideData?['driver_uid'];
              final reporterUid = widget.rideData?['uid']; // Pasajero
              
              if (reporterUid != null && reportedUid != null) {
                await DatabaseService().createReport(reporterUid, reportedUid, reportController.text);
              }
              
              if (mounted) {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Reporte enviado al administrador')));
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Enviar Reporte'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Fin del Viaje')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Icon(Icons.check_circle, color: Colors.green, size: 80),
            const SizedBox(height: 16),
            const Text(
              '¡Llegaste a tu destino!',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              'Monto final: S/ ${widget.rideData?['offer_price']?.replaceAll(RegExp(r'[^0-9.]'), '') ?? '0.0'}',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 16, color: Colors.grey),
            ),
            const SizedBox(height: 32),
            const Text('¿Cómo calificarías a tu conductor?', textAlign: TextAlign.center, style: TextStyle(fontSize: 18)),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(5, (index) {
                return IconButton(
                  icon: Icon(
                    index < _stars ? Icons.star : Icons.star_border,
                    color: Colors.amber,
                    size: 40,
                  ),
                  onPressed: () {
                    setState(() {
                      _stars = index + 1;
                    });
                  },
                );
              }),
            ),
            const SizedBox(height: 24),
            Wrap(
              spacing: 8.0,
              alignment: WrapAlignment.center,
              children: [
                FilterChip(label: const Text('Buen trato'), onSelected: (v) {}),
                FilterChip(label: const Text('Manejo seguro'), onSelected: (v) {}),
                FilterChip(label: const Text('Auto limpio'), onSelected: (v) {}),
              ],
            ),
            const SizedBox(height: 24),
            const TextField(
              decoration: InputDecoration(
                labelText: 'Comentario (opcional)',
                border: OutlineInputBorder(),
              ),
              maxLines: 3,
            ),
            const SizedBox(height: 32),
            ElevatedButton(
              onPressed: _isLoading ? null : _submitRating,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                backgroundColor: Colors.blue,
              ),
              child: _isLoading 
                  ? const CircularProgressIndicator(color: Colors.white)
                  : const Text('Finalizar', style: TextStyle(color: Colors.white, fontSize: 18)),
            ),
            const SizedBox(height: 24),
            TextButton.icon(
              onPressed: _showReportDialog,
              icon: const Icon(Icons.warning_amber_rounded, color: Colors.redAccent),
              label: const Text('Reportar un Problema', style: TextStyle(color: Colors.redAccent, fontSize: 16)),
            ),
          ],
        ),
      ),
    );
  }
}
