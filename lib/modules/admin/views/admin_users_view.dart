import 'package:flutter/material.dart';
import '../../../../core/services/database_service.dart';

class AdminUsersView extends StatefulWidget {
  const AdminUsersView({super.key});

  @override
  State<AdminUsersView> createState() => _AdminUsersViewState();
}

class _AdminUsersViewState extends State<AdminUsersView> {
  final DatabaseService _dbService = DatabaseService();
  List<Map<String, dynamic>> _users = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadUsers();
  }

  Future<void> _loadUsers() async {
    setState(() => _isLoading = true);
    final users = await _dbService.getAllUsers();
    if (mounted) {
      setState(() {
        _users = users;
        _isLoading = false;
      });
    }
  }

  void _showBanDialog(String uid, String currentStatus) {
    final reasonController = TextEditingController();
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(currentStatus == 'ACTIVE' ? 'Bloquear Usuario' : 'Desbloquear Usuario'),
        content: currentStatus == 'ACTIVE' ? Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Ingresa la razón del bloqueo (será visible para el usuario):'),
            const SizedBox(height: 16),
            TextField(
              controller: reasonController,
              decoration: const InputDecoration(
                hintText: 'Razón...',
                border: OutlineInputBorder(),
              ),
              maxLines: 3,
            )
          ],
        ) : const Text('¿Estás seguro que deseas desbloquear a este usuario?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () async {
              final newStatus = currentStatus == 'ACTIVE' ? 'BANNED' : 'ACTIVE';
              final reason = currentStatus == 'ACTIVE' ? reasonController.text : null;
              
              if (newStatus == 'BANNED' && (reason == null || reason.isEmpty)) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Debes ingresar una razón')));
                return;
              }

              Navigator.pop(context);
              await _dbService.updateUserStatus(uid, newStatus, banReason: reason);
              _loadUsers();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: currentStatus == 'ACTIVE' ? Colors.red : Colors.green,
            ),
            child: Text(currentStatus == 'ACTIVE' ? 'Bloquear' : 'Desbloquear'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Gestión de Usuarios'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadUsers,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _users.length,
              itemBuilder: (context, index) {
                final user = _users[index];
                final bool isBanned = user['status'] == 'BANNED' || user['status'] == 'SUSPENDED';
                
                return Card(
                  color: Colors.grey[900],
                  margin: const EdgeInsets.only(bottom: 12),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: isBanned ? Colors.red.withOpacity(0.2) : Colors.blue.withOpacity(0.2),
                      backgroundImage: user['profile_url'] != null ? NetworkImage(user['profile_url']) : null,
                      child: user['profile_url'] == null ? Icon(
                        Icons.person,
                        color: isBanned ? Colors.red : Colors.blue,
                      ) : null,
                    ),
                    title: Text(user['name'] ?? 'Sin Nombre'),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(user['email'] ?? ''),
                        Text('Rol: ${user['role']} | Estado: ${user['status']}'),
                        if (isBanned && user['ban_reason'] != null)
                          Text('Razón: ${user['ban_reason']}', style: const TextStyle(color: Colors.redAccent)),
                      ],
                    ),
                    trailing: PopupMenuButton(
                      itemBuilder: (context) => [
                        PopupMenuItem(
                          child: Text(isBanned ? 'Desbloquear' : 'Bloquear Cuenta'),
                          onTap: () => Future.delayed(
                            const Duration(seconds: 0), 
                            () => _showBanDialog(user['id'], user['status'] ?? 'ACTIVE')
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}
