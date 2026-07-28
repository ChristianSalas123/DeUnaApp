import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/services/database_service.dart';
import '../../../../core/services/auth_service.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../../core/services/chat_overlay_manager.dart';

class OwnerHomeView extends StatefulWidget {
  const OwnerHomeView({super.key});

  @override
  State<OwnerHomeView> createState() => _OwnerHomeViewState();
}

class _OwnerHomeViewState extends State<OwnerHomeView> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _tabController.addListener(() {
      setState(() {});
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Widget _buildMyVehiclesTab() {
    final currentUser = AuthService().currentUser;
    if (currentUser == null) return const Center(child: Text('Inicia sesión para ver tus vehículos'));

    return Stack(
      children: [
        StreamBuilder<List<Map<String, dynamic>>>(
          stream: DatabaseService().getOwnerVehicles(currentUser.id),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator(color: Colors.teal));
            }

            final vehicles = snapshot.data ?? [];

            return ListView(
              padding: const EdgeInsets.all(16.0),
              children: [
                if (vehicles.isEmpty) ...[
                  const Center(child: Text('Aún no tienes vehículos registrados.', style: TextStyle(color: Colors.grey))),
                  const SizedBox(height: 24),
                ] else ...[
                  ...vehicles.map((v) => Card(
                    color: Theme.of(context).colorScheme.surface,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    margin: const EdgeInsets.only(bottom: 16),
                    child: Column(
                      children: [
                        Container(
                          height: 150,
                          decoration: BoxDecoration(
                            color: Colors.grey,
                            borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                            image: DecorationImage(
                              image: NetworkImage(v['front_photo_url'] ?? 'https://images.unsplash.com/photo-1549317661-bd32c8ce0db2?auto=format&fit=crop&w=500&q=60'),
                              fit: BoxFit.cover,
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Text('${v['brand']} ${v['model']} ${v['year']}', 
                                      style: TextStyle(color: Theme.of(context).colorScheme.onSurface, fontSize: 18, fontWeight: FontWeight.bold),
                                      maxLines: 1, overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  Row(
                                    children: [
                                      Text((v['status'] == 'AVAILABLE') ? 'Disponible' : 'Ocupado', 
                                        style: TextStyle(color: (v['status'] == 'AVAILABLE') ? Colors.green : Colors.red, fontSize: 12, fontWeight: FontWeight.bold)
                                      ),
                                      Switch(
                                        value: v['status'] == 'AVAILABLE',
                                        activeColor: Colors.green,
                                        onChanged: (val) async {
                                          await DatabaseService().updateVehicleStatus(v['id'], val ? 'AVAILABLE' : 'UNAVAILABLE');
                                          if (mounted) setState(() {});
                                        },
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text('S/ ${v['price_per_day']} por día • S/ ${v['price_per_hour']} por hora', style: const TextStyle(color: Colors.grey)),
                              const SizedBox(height: 16),
                              Row(
                                children: [
                                  Expanded(
                                    child: OutlinedButton.icon(
                                      onPressed: () {
                                        context.push('/owner/add', extra: v);
                                      },
                                      icon: const Icon(Icons.edit, size: 16),
                                      label: const Text('Editar'),
                                      style: OutlinedButton.styleFrom(foregroundColor: Colors.white, side: const BorderSide(color: Colors.grey)),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: OutlinedButton.icon(
                                      onPressed: () async {
                                        final confirm = await showDialog<bool>(
                                          context: context,
                                          builder: (context) => AlertDialog(
                                            backgroundColor: Theme.of(context).colorScheme.surface,
                                            title: Text('Eliminar vehículo', style: TextStyle(color: Theme.of(context).colorScheme.onSurface)),
                                            content: const Text('¿Estás seguro de que quieres eliminar este vehículo?', style: TextStyle(color: Colors.grey)),
                                            actions: [
                                              TextButton(
                                                onPressed: () => Navigator.pop(context, false),
                                                child: const Text('Cancelar', style: TextStyle(color: Colors.grey)),
                                              ),
                                              TextButton(
                                                onPressed: () => Navigator.pop(context, true),
                                                child: const Text('Eliminar', style: TextStyle(color: Colors.red)),
                                              ),
                                            ],
                                          ),
                                        );
                                        if (confirm == true) {
                                          await DatabaseService().deleteVehicle(v['id']);
                                          if (mounted) setState(() {});
                                        }
                                      },
                                      icon: const Icon(Icons.delete, size: 16),
                                      label: const Text('Eliminar'),
                                      style: OutlinedButton.styleFrom(foregroundColor: Colors.red, side: const BorderSide(color: Colors.red)),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: ElevatedButton.icon(
                                      onPressed: () {
                                        context.push('/owner/active');
                                      },
                                      icon: const Icon(Icons.visibility, size: 16),
                                      label: const Text('Mapa'),
                                      style: ElevatedButton.styleFrom(backgroundColor: Colors.teal, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(horizontal: 4)),
                                    ),
                                  ),
                                ],
                              )
                            ],
                          ),
                        )
                      ],
                    ),
                  )).toList(),
                ],
                
                Card(
                  color: Theme.of(context).colorScheme.surface,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  child: Padding(
                    padding: const EdgeInsets.all(24.0),
                    child: Column(
                      children: [
                        Icon(Icons.directions_car_outlined, size: 48, color: Theme.of(context).primaryColor).animate().shake(duration: 1000.ms, curve: Curves.easeInOut),
                        const SizedBox(height: 16),
                        Text('Registra otro vehículo', style: TextStyle(color: Theme.of(context).colorScheme.onSurface, fontSize: 16, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 8),
                        const Text('Aumenta tus ganancias alquilando motos, minivans o autos adicionales.', textAlign: TextAlign.center, style: TextStyle(color: Colors.grey)),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: () {
                            context.push('/owner/add');
                          },
                          style: ElevatedButton.styleFrom(backgroundColor: Colors.teal),
                          child: const Text('Registrar Nuevo', style: TextStyle(color: Colors.white)),
                        )
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 80), // Espacio para el FAB
              ],
            );
          }
        ),
      ],
    );
  }

  Widget _buildRequestsTab() {
    final currentUser = AuthService().currentUser;
    if (currentUser == null) return const Center(child: Text('Inicia sesión'));

    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: DatabaseService().getOwnerRentalRequests(currentUser.id),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator(color: Colors.teal));
        }
        final requests = snapshot.data ?? [];
        final pendingRequests = requests.where((r) => r['status'] == 'PENDING').toList();

        if (pendingRequests.isEmpty) {
          return const Center(child: Text('No tienes solicitudes pendientes.', style: TextStyle(color: Colors.grey)));
        }

        return ListView(
          padding: const EdgeInsets.all(16.0),
          children: [
            Text('Tienes ${pendingRequests.length} solicitudes pendientes', style: TextStyle(color: Theme.of(context).colorScheme.onSurface, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            ...pendingRequests.map((r) {
              return FutureBuilder<Map<String, dynamic>?>(
                future: DatabaseService().getUserProfile(r['client_uid'] ?? ''),
                builder: (context, userSnapshot) {
                  final clientName = userSnapshot.data?['name'] ?? 'Cliente';
                  final rating = double.tryParse(userSnapshot.data?['rating']?.toString() ?? '5.0') ?? 5.0;
                  final dates = '${r['start_date'] ?? ''} - ${r['end_date'] ?? ''}';
                  final offerPrice = double.tryParse(r['offer_price']?.replaceAll(RegExp(r'[^0-9.]'), '') ?? '0') ?? 0.0;
                  return _buildRequestCard(
                    clientName: clientName,
                    rating: rating,
                    vehicle: r['vehicle_details'] ?? 'Vehículo',
                    dates: dates,
                    offer: offerPrice,
                    requestId: r['id'],
                    clientUid: r['client_uid'],
                  );
                }
              );
            }).toList(),
          ],
        );
      },
    );
  }

  Widget _buildRequestCard({required String clientName, required double rating, required String vehicle, required String dates, required double offer, required int requestId, required String clientUid}) {
    return Card(
      color: Theme.of(context).colorScheme.surface,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const CircleAvatar(backgroundColor: Colors.grey, child: Icon(Icons.person, color: Colors.white)),
                    const SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(clientName, style: TextStyle(color: Theme.of(context).colorScheme.onSurface, fontWeight: FontWeight.bold, fontSize: 16)),
                        Row(
                          children: [
                            const Icon(Icons.star, color: Colors.amber, size: 14),
                            const SizedBox(width: 4),
                            Text(rating.toString(), style: const TextStyle(color: Colors.grey, fontSize: 12)),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
                Text('S/ ${offer.toStringAsFixed(2)}', style: const TextStyle(color: Colors.teal, fontWeight: FontWeight.bold, fontSize: 20)),
              ],
            ),
            const Divider(color: Colors.grey, height: 24),
            Row(
              children: [
                const Icon(Icons.directions_car, color: Colors.grey, size: 16),
                const SizedBox(width: 8),
                Expanded(child: Text('Vehículo: $vehicle', style: TextStyle(color: Theme.of(context).colorScheme.onSurface), maxLines: 2, overflow: TextOverflow.ellipsis)),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(Icons.calendar_today, color: Colors.grey, size: 16),
                const SizedBox(width: 8),
                Expanded(child: Text(dates, style: const TextStyle(color: Colors.grey, fontSize: 12))),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () async {
                      await DatabaseService().updateRentalRequestStatus(requestId, 'REJECTED', clientUid: clientUid);
                      if (mounted) setState(() {});
                    },
                    style: OutlinedButton.styleFrom(foregroundColor: Colors.red, side: const BorderSide(color: Colors.red)),
                    child: const Text('Rechazar'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () async {
                      await DatabaseService().updateRentalRequestStatus(requestId, 'ACCEPTED', clientUid: clientUid);
                      // Open Chat Overlay
                      ChatOverlayManager().openChat(
                        referenceId: requestId,
                        category: 'ride', // using 'ride' across all modules for simplicity
                        otherUserId: clientUid,
                        otherUserName: clientName,
                        otherUserPhoto: null,
                        reason: 'Alquiler de Vehículo',
                      );
                      if (mounted) setState(() {});
                    },
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.teal, foregroundColor: Colors.white),
                    child: const Text('Aceptar'),
                  ),
                ),
              ],
            )
          ],
        ),
      ),
    );
  }

  Widget _buildMarketTab() {
    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: DatabaseService().getRentalMarket(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator(color: Colors.teal));
        }

        final now = DateTime.now();
        final requests = (snapshot.data ?? []).where((r) {
          return true;
        }).toList();

        return ListView(
          padding: const EdgeInsets.all(16.0),
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: Colors.teal.withOpacity(0.1), borderRadius: BorderRadius.circular(8), border: Border.all(color: Colors.teal)),
              child: const Row(
                children: [
                  Icon(Icons.radar, color: Colors.teal),
                  SizedBox(width: 12),
                  Expanded(child: Text('Usuarios buscando vehículos en tu ciudad.', style: TextStyle(color: Colors.teal))),
                ],
              ),
            ),
            const SizedBox(height: 16),
            if (requests.isEmpty)
              const Center(child: Padding(
                padding: EdgeInsets.all(32.0),
                child: Text('Nadie está buscando un vehículo en este momento.', style: TextStyle(color: Colors.grey), textAlign: TextAlign.center),
              ))
            else
              ...requests.map((r) => FutureBuilder<Map<String, dynamic>?>(
                future: DatabaseService().getUserProfile(r['client_uid'] ?? ''),
                builder: (context, userSnapshot) {
                  final clientName = userSnapshot.data?['name'] ?? 'Cliente';
                  return _buildMarketItem(r['id'] as int, r['id'].toString(), clientName, r['vehicle_details'] ?? 'Buscando vehículo', 'Presupuesto: ${r['offer_price']}', 'Nuevo');
                }
              )).toList(),
          ],
        );
      }
    );
  }

  void _showMarketOfferDialog(int requestId, String user, String searchInfo, String budget) {
    int? selectedVehicleId;
    
    showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).colorScheme.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (context) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setStateModal) {
            return Padding(
              padding: const EdgeInsets.all(24.0).copyWith(bottom: MediaQuery.of(context).viewInsets.bottom + 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('Detalle de Solicitud', style: TextStyle(color: Theme.of(context).colorScheme.onSurface, fontSize: 20, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 16),
                  const CircleAvatar(
                    radius: 30,
                    backgroundColor: Colors.grey,
                    child: Icon(Icons.person, color: Colors.white, size: 30),
                  ).animate().scale(duration: 400.ms),
                  const SizedBox(height: 8),
                  Text(user, style: TextStyle(color: Theme.of(context).colorScheme.onSurface, fontSize: 18, fontWeight: FontWeight.bold)),
                  Text('Buscando: $searchInfo', style: const TextStyle(color: Colors.grey)),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(color: Colors.teal.withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.attach_money, color: Colors.teal),
                        const SizedBox(width: 8),
                        Text('Presupuesto Cliente: $budget', style: const TextStyle(color: Colors.teal, fontWeight: FontWeight.bold, fontSize: 16)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text('Selecciona tu vehículo a ofrecer:', style: TextStyle(color: Theme.of(context).colorScheme.onSurface, fontWeight: FontWeight.bold)),
                  ),
                  const SizedBox(height: 8),
                  
                  // Vehículos dinámicos
                  FutureBuilder<List<Map<String, dynamic>>>(
                    future: DatabaseService().getOwnerVehicles(AuthService().currentUser?.id ?? '').first,
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      final vehicles = snapshot.data ?? [];
                      if (vehicles.isEmpty) {
                        return const Text('No tienes vehículos registrados.', style: TextStyle(color: Colors.red));
                      }
                      return Column(
                        children: vehicles.map((v) => Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          decoration: BoxDecoration(border: Border.all(color: Colors.teal), borderRadius: BorderRadius.circular(8)),
                          child: RadioListTile<int>(
                            value: v['id'],
                            groupValue: selectedVehicleId,
                            onChanged: (val) {
                              setStateModal(() => selectedVehicleId = val);
                            },
                            title: Text('${v['brand']} ${v['model']} ${v['year']}', style: TextStyle(color: Theme.of(context).colorScheme.onSurface)),
                            subtitle: Text('Placa: ${v['plate']}', style: const TextStyle(color: Colors.green)),
                            activeColor: Colors.teal,
                          ),
                        )).toList(),
                      );
                    }
                  ),
                  
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.pop(context),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Theme.of(context).colorScheme.onSurface,
                            side: BorderSide(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.5)),
                            padding: const EdgeInsets.symmetric(vertical: 16),
                          ),
                          child: const Text('Cancelar'),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: selectedVehicleId == null ? null : () async {
                            final currentUser = AuthService().currentUser;
                            if (currentUser == null) return;
                            
                            // Obtener info del vehículo
                            final vList = await DatabaseService().getOwnerVehicles(currentUser.id).first;
                            final selectedV = vList.firstWhere((v) => v['id'] == selectedVehicleId);
                            final vehicleDetails = '${selectedV['brand']} ${selectedV['model']} - ${selectedV['plate']}';

                            Navigator.pop(context);
                            
                            try {
                              await DatabaseService().offerRentalVehicle(
                                requestId: requestId,
                                ownerUid: currentUser.id,
                                vehicleDetails: vehicleDetails,
                              );
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text('Has ofrecido tu vehículo a $user')),
                                );
                              }
                            } catch (e) {
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text('Error al enviar oferta: $e')),
                                );
                              }
                            }
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.teal,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                          ),
                          child: const Text('Ofrecer Vehículo'),
                        ),
                      ),
                    ],
                  )
                ],
              ),
            );
          }
        );
      },
    );
  }

  Widget _buildMarketItem(int requestId, String id, String user, String searchInfo, String budget, String time) {
    return Dismissible(
      key: Key(id),
      direction: DismissDirection.horizontal,
      onDismissed: (direction) {
        // En una app real aquí se eliminaría de la lista local
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Solicitud de $user descartada')));
      },
      background: Container(
        color: Colors.red,
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: const Icon(Icons.delete, color: Colors.white),
      ),
      secondaryBackground: Container(
        color: Colors.red,
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: const Icon(Icons.delete, color: Colors.white),
      ),
      child: ListTile(
        contentPadding: EdgeInsets.zero,
        leading: const CircleAvatar(backgroundColor: Colors.grey, child: Icon(Icons.person, color: Colors.white)),
        title: Text(searchInfo, style: TextStyle(color: Theme.of(context).colorScheme.onSurface, fontWeight: FontWeight.bold)),
        subtitle: Text('$user • $budget', style: const TextStyle(color: Colors.grey)),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(time, style: const TextStyle(color: Colors.grey, fontSize: 10)),
            const SizedBox(height: 4),
            const Icon(Icons.chevron_right, color: Colors.teal),
          ],
        ),
        onTap: () => _showMarketOfferDialog(requestId, user, searchInfo, budget),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Modo Propietario'),
        backgroundColor: Theme.of(context).appBarTheme.backgroundColor,
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.teal,
          labelColor: Colors.teal,
          unselectedLabelColor: Colors.grey,
          tabs: const [
            Tab(text: 'Mis Vehículos'),
            Tab(text: 'Solicitudes (2)'),
            Tab(text: 'Mercado'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildMyVehiclesTab(),
          _buildRequestsTab(),
          _buildMarketTab(),
        ],
      ),
      floatingActionButton: _tabController.index == 0
          ? FloatingActionButton.extended(
              onPressed: () {
                context.push('/owner/add');
              },
              backgroundColor: Colors.teal,
              icon: const Icon(Icons.add, color: Colors.white),
              label: const Text('Publicar Vehículo', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            )
          : null,
    );
  }
}
