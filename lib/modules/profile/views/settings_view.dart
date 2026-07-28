import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/services/auth_service.dart';
import '../../../../core/services/database_service.dart';
import '../../../../main.dart';
import 'package:flutter_animate/flutter_animate.dart';

class SettingsView extends StatefulWidget {
  const SettingsView({super.key});

  @override
  State<SettingsView> createState() => _SettingsViewState();
}

class _SettingsViewState extends State<SettingsView> {
  String _userName = 'Cargando...';
  String? _profileUrl;

  @override
  void initState() {
    super.initState();
    _loadUserName();
  }

  Future<void> _loadUserName() async {
    final user = AuthService().currentUser;
    if (user != null) {
      final profile = await DatabaseService().getUserProfile(user.id);
      if (profile != null && mounted) {
        setState(() {
          _userName = profile['name'] ?? 'Usuario';
          _profileUrl = profile['profile_url'];
        });
      }
    } else {
      if (mounted) {
        setState(() {
          _userName = 'Invitado';
        });
      }
    }
  }

  Future<void> _navigateToDriverMode(String mode) async {
    final user = AuthService().currentUser;
    if (user == null) return;
    
    // Mostrar loading
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(child: CircularProgressIndicator()),
    );

    try {
      final vehicle = await DatabaseService().getDriverVehicle(user.id, mode: mode);
      if (mounted) {
        Navigator.pop(context); // cerrar loading
        if (vehicle != null) {
          context.go('/driver/home', extra: mode);
        } else {
          context.push('/driver/register_vehicle', extra: {'mode': mode, 'isEditing': false});
        }
      }
    } catch (e) {
      if (mounted) {
        Navigator.pop(context); // cerrar loading
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Configuración')),
      body: ListView(
        children: [
          ListTile(
            leading: CircleAvatar(
              backgroundImage: _profileUrl != null ? NetworkImage(_profileUrl!) : null,
              child: _profileUrl == null ? const Icon(Icons.person) : null,
            ),
            title: Text(_userName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
            subtitle: const Text('Editar Perfil'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () async {
              await context.push('/profile/edit');
              _loadUserName(); // Recargar al volver
            },
          ),
          const Divider(),
          const ListTile(
            leading: Icon(Icons.security),
            title: Text('Seguridad y Contraseña'),
            trailing: Icon(Icons.chevron_right),
          ),
          const Divider(),
          const ListTile(
            leading: Icon(Icons.payment),
            title: Text('Métodos de Pago'),
            trailing: Icon(Icons.chevron_right),
          ),
          const Divider(),
          const Divider(),
          ValueListenableBuilder<ThemeMode>(
            valueListenable: themeNotifier,
            builder: (context, currentMode, _) {
              final isDark = currentMode == ThemeMode.dark;
              return SwitchListTile(
                secondary: const Icon(Icons.dark_mode),
                title: const Text('Modo Oscuro'),
                value: isDark,
                onChanged: (val) {
                  themeNotifier.value = val ? ThemeMode.dark : ThemeMode.light;
                },
              );
            }
          ),
          const Divider(),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
            child: Text('Opciones de Trabajo', style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold)),
          ),
          ListTile(
            leading: const Icon(Icons.directions_car),
            title: const Text('Mi Vehículo (Conductor)'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              context.push('/driver/register_vehicle', extra: {'mode': 'Chofer', 'isEditing': true});
            },
          ),
          ListTile(
            leading: const Icon(Icons.motorcycle),
            title: const Text('Mi Vehículo (Repartidor)'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              context.push('/driver/register_vehicle', extra: {'mode': 'Repartidor', 'isEditing': true});
            },
          ),
          ListTile(
            leading: Icon(Icons.drive_eta, color: Theme.of(context).primaryColor).animate(onPlay: (c) => c.repeat(reverse: true)).scaleXY(end: 1.1, duration: 1000.ms),
            title: Text('Modo Chofer', style: TextStyle(fontWeight: FontWeight.bold, color: Theme.of(context).primaryColor)),
            trailing: Icon(Icons.chevron_right, color: Theme.of(context).primaryColor),
            onTap: () => _navigateToDriverMode('Chofer'),
          ),
          ListTile(
            leading: const Icon(Icons.inventory_2, color: Colors.orange).animate(onPlay: (c) => c.repeat(reverse: true)).scaleXY(end: 1.1, duration: 1200.ms),
            title: const Text('Modo Repartidor', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.orange)),
            trailing: const Icon(Icons.chevron_right, color: Colors.orange),
            onTap: () => _navigateToDriverMode('Repartidor'),
          ),
          ListTile(
            leading: const Icon(Icons.car_rental, color: Colors.teal).animate(onPlay: (c) => c.repeat(reverse: true)).scaleXY(end: 1.1, duration: 1400.ms),
            title: const Text('Alquilar mi transporte', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.teal)),
            trailing: const Icon(Icons.chevron_right, color: Colors.teal),
            onTap: () {
              context.push('/owner/home');
            },
          ),
        ],
      ),
    );
  }
}
