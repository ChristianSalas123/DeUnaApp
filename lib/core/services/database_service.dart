import 'dart:typed_data';
import 'package:supabase_flutter/supabase_flutter.dart';

class DatabaseService {
  final SupabaseClient _supabase = Supabase.instance.client;

  // ==========================================
  // VIAJES (Ride Requests)
  // ==========================================

  // Crear un nuevo viaje (Usuario cliente)
  Future<Map<String, dynamic>> createRideRequest({
    required String uid,
    required String origin,
    required String destination,
    required String offerPrice,
    required String vehicleCategory,
    double? originLat,
    double? originLng,
    double? destLat,
    double? destLng,
  }) async {
    final response = await _supabase.from('ride_requests').insert({
      'uid': uid,
      'origin': origin,
      'destination': destination,
      'offer_price': offerPrice,
      'vehicle_category': vehicleCategory,
      'status': 'PENDING', // PENDING, ACCEPTED, IN_PROGRESS, COMPLETED
      'driver_uid': null,
      if (originLat != null) 'origin_lat': originLat,
      if (originLng != null) 'origin_lng': originLng,
      if (destLat != null) 'dest_lat': destLat,
      if (destLng != null) 'dest_lng': destLng,
    }).select().single();
    
    return response;
  }

  // Escuchar viajes disponibles (Para los conductores)
  Stream<List<Map<String, dynamic>>> getAvailableRides(String driverCategory) {
    return _supabase
        .from('ride_requests')
        .stream(primaryKey: ['id'])
        .eq('status', 'PENDING')
        .order('created_at', ascending: false)
        .map((rides) => rides.where((r) => r['vehicle_category'] == driverCategory).toList());
  }

  // Conductor acepta un viaje
  Future<void> acceptRide(int rideId, String driverUid, String offerPrice) async {
    await _supabase.from('ride_requests').update({
      'status': 'ACCEPTED',
      'driver_uid': driverUid,
      'offer_price': offerPrice,
    }).eq('id', rideId);
  }

  // Finalizar viaje
  Future<void> completeRide(int rideId) async {
    await _supabase.from('ride_requests').update({
      'status': 'COMPLETED',
    }).eq('id', rideId);
  }

  // Escuchar el estado de un viaje en específico
  Stream<List<Map<String, dynamic>>> listenToRideStatus(int rideId) {
    return _supabase
        .from('ride_requests')
        .stream(primaryKey: ['id'])
        .eq('id', rideId);
  }

  // ==========================================
  // OFERTAS (Ride Offers)
  // ==========================================

  Future<void> createRideOffer({
    required int requestId,
    required String driverUid,
    required String offerPrice,
  }) async {
    await _supabase.from('ride_offers').insert({
      'request_id': requestId,
      'driver_uid': driverUid,
      'offer_price': offerPrice,
      'status': 'PENDING',
    });
  }

  Stream<List<Map<String, dynamic>>> listenToRideOffers(int requestId) {
    return _supabase
        .from('ride_offers')
        .stream(primaryKey: ['id'])
        .eq('request_id', requestId)
        .order('created_at', ascending: true)
        .map((data) => data.where((offer) => offer['status'] == 'PENDING').toList());
  }
  
  Stream<List<Map<String, dynamic>>> listenToDriverOfferStatus(int requestId, String driverUid) {
    return _supabase
        .from('ride_offers')
        .stream(primaryKey: ['id'])
        .eq('request_id', requestId)
        .map((data) => data.where((offer) => offer['driver_uid'] == driverUid).toList());
  }

  Future<void> updateRideOfferStatus(int offerId, String status) async {
    await _supabase.from('ride_offers').update({'status': status}).eq('id', offerId);
  }

  // Actualizar estado general del viaje (ARRIVED, IN_PROGRESS, COMPLETED)
  Future<void> updateRideStatus(int rideId, String status) async {
    await _supabase.from('ride_requests').update({'status': status}).eq('id', rideId);
  }

  // ==========================================
  // ALQUILERES (Propietario / Mercado)
  // ==========================================

  // Agregar vehículo
  Future<void> addVehicle({
    required String ownerUid,
    required String type,
    required String brand,
    required String model,
    required String year,
    required String plate,
    required String pricePerHour,
    required String pricePerDay,
    required String securityDeposit,
    String? frontPhotoUrl,
    String? propertyCardUrl,
    String? soatUrl,
  }) async {
    await _supabase.from('vehicles').insert({
      'owner_uid': ownerUid,
      'type': type,
      'brand': brand,
      'model': model,
      'year': year,
      'plate': plate,
      'price_per_hour': pricePerHour,
      'price_per_day': pricePerDay,
      'security_deposit': securityDeposit,
      'front_photo_url': frontPhotoUrl,
      'property_card_url': propertyCardUrl,
      'soat_url': soatUrl,
      'status': 'AVAILABLE', // AVAILABLE, RENTED
    });
  }

  // Actualizar vehículo
  Future<void> updateVehicle({
    required int id,
    required String type,
    required String brand,
    required String model,
    required String year,
    required String plate,
    required String pricePerHour,
    required String pricePerDay,
    required String securityDeposit,
    String? frontPhotoUrl,
    String? propertyCardUrl,
    String? soatUrl,
  }) async {
    final updateData = {
      'type': type,
      'brand': brand,
      'model': model,
      'year': year,
      'plate': plate,
      'price_per_hour': pricePerHour,
      'price_per_day': pricePerDay,
      'security_deposit': securityDeposit,
    };
    if (frontPhotoUrl != null) updateData['front_photo_url'] = frontPhotoUrl;
    if (propertyCardUrl != null) updateData['property_card_url'] = propertyCardUrl;
    if (soatUrl != null) updateData['soat_url'] = soatUrl;

    await _supabase.from('vehicles').update(updateData).eq('id', id);
  }

  Future<void> updateVehicleStatus(int id, String status) async {
    await _supabase.from('vehicles').update({
      'status': status,
    }).eq('id', id);
  }

  // Eliminar vehículo
  Future<void> deleteVehicle(int id) async {
    await _supabase.from('vehicles').delete().eq('id', id);
  }

  Future<String> uploadRentalVehiclePhoto(Uint8List bytes, String fileExt, String ownerUid, String docType) async {
    final fileName = 'rental_${ownerUid}_${docType}_${DateTime.now().millisecondsSinceEpoch}.$fileExt';
    
    await _supabase.storage.from('vehicle_photos').uploadBinary(
          fileName,
          bytes,
        );
        
    final imageUrl = _supabase.storage.from('vehicle_photos').getPublicUrl(fileName);
    return imageUrl;
  }

  // Escuchar los vehículos de un propietario
  Stream<List<Map<String, dynamic>>> getOwnerVehicles(String ownerUid) {
    return _supabase
        .from('vehicles')
        .stream(primaryKey: ['id'])
        .eq('owner_uid', ownerUid)
        .order('created_at', ascending: false);
  }

  // Escuchar mercado de alquileres (clientes buscando vehículos)
  Stream<List<Map<String, dynamic>>> getRentalMarket() {
    return _supabase
        .from('rental_requests')
        .stream(primaryKey: ['id'])
        .eq('status', 'SEARCHING')
        .order('created_at', ascending: false);
  }

  // ==========================================
  // ENVIOS (Courier Requests)
  // ==========================================

  Future<Map<String, dynamic>> createCourierRequest({
    required String uid,
    required String origin,
    required String destination,
    required String packageDetails,
    required String recipientName,
    required String recipientPhone,
    required String offerPrice,
    String? packagePhotoUrl,
    double? originLat,
    double? originLng,
    double? destLat,
    double? destLng,
  }) async {
    final insertData = {
      'uid': uid,
      'origin': origin,
      'destination': destination,
      'package_details': packageDetails,
      'recipient_name': recipientName,
      'recipient_phone': recipientPhone,
      'offer_price': offerPrice,
      'status': 'PENDING',
      'driver_uid': null,
      if (originLat != null) 'origin_lat': originLat,
      if (originLng != null) 'origin_lng': originLng,
      if (destLat != null) 'dest_lat': destLat,
      if (destLng != null) 'dest_lng': destLng,
    };
    if (packagePhotoUrl != null) {
      insertData['package_photo_url'] = packagePhotoUrl;
    }
    final response = await _supabase.from('courier_requests').insert(insertData).select().single();
    
    return response;
  }

  Future<String> uploadPackagePhotoBytes(Uint8List bytes, String fileExt, String uid) async {
    final fileName = 'package_${uid}_${DateTime.now().millisecondsSinceEpoch}.$fileExt';
    
    await _supabase.storage.from('package_photos').uploadBinary(
          fileName,
          bytes,
        );
        
    final imageUrl = _supabase.storage.from('package_photos').getPublicUrl(fileName);
    return imageUrl;
  }

  Stream<List<Map<String, dynamic>>> getAvailableCourierRequests() {
    return _supabase
        .from('courier_requests')
        .stream(primaryKey: ['id'])
        .eq('status', 'PENDING')
        .order('created_at', ascending: false);
  }

  Future<void> acceptCourierRequest(int requestId, String driverUid, String offerPrice) async {
    await _supabase.from('courier_requests').update({
      'status': 'ACCEPTED',
      'driver_uid': driverUid,
      'offer_price': offerPrice,
    }).eq('id', requestId);
  }

  Future<void> updateCourierStatus(int requestId, String status) async {
    await _supabase.from('courier_requests').update({'status': status}).eq('id', requestId);
  }

  Future<String> uploadDeliveryProofBytes(Uint8List bytes, String fileExt, int requestId) async {
    final fileName = 'proof_${requestId}_${DateTime.now().millisecondsSinceEpoch}.$fileExt';
    
    await _supabase.storage.from('delivery_proofs').uploadBinary(
          fileName,
          bytes,
        );
        
    final imageUrl = _supabase.storage.from('delivery_proofs').getPublicUrl(fileName);
    return imageUrl;
  }

  Future<void> completeCourierRequest(int requestId, {String? proofUrl}) async {
    final updateData = <String, dynamic>{'status': 'DELIVERED'};
    if (proofUrl != null) {
      updateData['delivery_proof_url'] = proofUrl;
    }
    await _supabase.from('courier_requests').update(updateData).eq('id', requestId);
  }

  Stream<List<Map<String, dynamic>>> listenToCourierStatus(int requestId) {
    return _supabase
        .from('courier_requests')
        .stream(primaryKey: ['id'])
        .eq('id', requestId);
  }

  // ==========================================
  // OFERTAS DE ENVIOS (Courier Offers)
  // ==========================================

  Future<void> createCourierOffer({
    required int requestId,
    required String driverUid,
    required String offerPrice,
  }) async {
    await _supabase.from('courier_offers').insert({
      'request_id': requestId,
      'driver_uid': driverUid,
      'offer_price': offerPrice,
      'status': 'PENDING',
    });
  }

  Stream<List<Map<String, dynamic>>> listenToCourierOffers(int requestId) {
    return _supabase
        .from('courier_offers')
        .stream(primaryKey: ['id'])
        .eq('request_id', requestId)
        .order('created_at', ascending: true)
        .map((data) => data.where((offer) => offer['status'] == 'PENDING').toList());
  }
  
  Stream<List<Map<String, dynamic>>> listenToDriverCourierOfferStatus(int requestId, String driverUid) {
    return _supabase
        .from('courier_offers')
        .stream(primaryKey: ['id'])
        .eq('request_id', requestId)
        .map((data) => data.where((offer) => offer['driver_uid'] == driverUid).toList());
  }

  Future<void> updateCourierOfferStatus(int offerId, String status) async {
    await _supabase.from('courier_offers').update({'status': status}).eq('id', offerId);
  }

  // ==========================================
  // VIAJES INTERPROVINCIALES (Intercity)
  // ==========================================

  Future<Map<String, dynamic>> createIntercityRequest({
    required String uid,
    required String origin,
    required String destination,
    required String date,
    required String travelMode,
    required String offerPrice,
    required String paymentMethod,
    double? originLat,
    double? originLng,
    double? destLat,
    double? destLng,
    String timing = 'Ahora',
  }) async {
    final response = await _supabase.from('intercity_requests').insert({
      'uid': uid,
      'origin': origin,
      'destination': destination,
      'travel_date': date,
      'travel_mode': travelMode,
      'offer_price': offerPrice,
      'payment_method': paymentMethod,
      'origin_lat': originLat,
      'origin_lng': originLng,
      'dest_lat': destLat,
      'dest_lng': destLng,
      'timing': timing,
      'status': 'SEARCHING',
    }).select().single();
    
    return response;
  }

  Stream<List<Map<String, dynamic>>> getAvailableIntercityRequests() {
    return _supabase
        .from('intercity_requests')
        .stream(primaryKey: ['id'])
        .eq('status', 'SEARCHING')
        .order('created_at', ascending: false);
  }

  Future<void> createIntercityOffer({
    required int requestId,
    required String driverUid,
    required String offerPrice,
  }) async {
    await _supabase.from('intercity_offers').insert({
      'request_id': requestId,
      'driver_uid': driverUid,
      'offer_price': offerPrice,
      'status': 'PENDING',
    });
  }

  Stream<List<Map<String, dynamic>>> listenToIntercityOffers(int requestId) {
    return _supabase
        .from('intercity_offers')
        .stream(primaryKey: ['id'])
        .eq('request_id', requestId)
        .order('created_at', ascending: true)
        .map((data) => data.where((offer) => offer['status'] == 'PENDING').toList());
  }

  Stream<List<Map<String, dynamic>>> listenToDriverIntercityOfferStatus(int requestId, String driverUid) {
    return _supabase
        .from('intercity_offers')
        .stream(primaryKey: ['id'])
        .eq('request_id', requestId)
        .map((data) => data.where((offer) => offer['driver_uid'] == driverUid).toList());
  }

  Future<void> updateIntercityOfferStatus(int offerId, String status) async {
    await _supabase.from('intercity_offers').update({'status': status}).eq('id', offerId);
  }

  Future<void> acceptIntercityOffer(int requestId, String driverUid, String offerPrice) async {
    await _supabase.from('intercity_requests').update({
      'status': 'ACCEPTED',
      'driver_uid': driverUid,
      'offer_price': offerPrice,
    }).eq('id', requestId);
  }

  Future<void> updateIntercityStatus(int requestId, String status) async {
    await _supabase.from('intercity_requests').update({'status': status}).eq('id', requestId);
  }

  Future<void> acceptScheduledIntercity(int requestId, String driverUid, String offerPrice) async {
    await _supabase.from('intercity_requests').update({
      'status': 'ACCEPTED',
      'driver_uid': driverUid,
      'offer_price': offerPrice,
    }).eq('id', requestId);
  }

  Stream<List<Map<String, dynamic>>> listenToIntercityRequest(int requestId) {
    return _supabase.from('intercity_requests').stream(primaryKey: ['id']).eq('id', requestId);
  }

  Future<Map<String, dynamic>> getIntercityRequestById(int id) async {
    return await _supabase.from('intercity_requests').select().eq('id', id).single();
  }

  // Métodos obsoletos (dejados para que compile el código antiguo)
  Future<List<Map<String, dynamic>>> searchIntercityTrips(String origin, String dest) async {
    return [];
  }
  
  Future<void> bookIntercityTrip({
    required int tripId,
    required String uid,
    required double totalPrice,
    required int seats,
  }) async {}

  // ==========================================
  // ALQUILER DE VEHÍCULOS (Rental - Client)
  // ==========================================

  Future<List<Map<String, dynamic>>> getAvailableVehicles() async {
    // Para el demo, traemos todos los vehículos de la tabla
    return await _supabase
        .from('vehicles')
        .select()
        .order('created_at', ascending: false);
  }

  // Alquiler: Publicar búsqueda en mercado
  Future<void> broadcastRentalSearch({
    required String uid,
    required String startDate,
    required String endDate,
    required String budget,
    required String vehicleType,
  }) async {
    await _supabase.from('rental_requests').insert({
      'client_uid': uid,
      'status': 'SEARCHING',
      'vehicle_details': 'Buscando: $vehicleType',
      'offer_price': 'S/ $budget',
      'search_info': 'Búsqueda General',
      'start_date': startDate,
      'end_date': endDate,
      'budget': budget,
    });
  }

  Future<int> bookRentalVehicle({
    required String uid,
    required String ownerUid,
    required int vehicleId,
    required String startDate,
    required String endDate,
    required double totalPrice,
  }) async {
    final response = await _supabase.from('rental_requests').insert({
      'client_uid': uid,
      'owner_uid': ownerUid,
      'status': 'PENDING', // PENDING en lugar de SEARCHING porque es directo a un dueño
      'vehicle_details': 'Reserva de Vehículo ID: $vehicleId del $startDate al $endDate. Total: S/ $totalPrice',
      'offer_price': 'S/ $totalPrice',
      'search_info': 'Alquiler Directo',
      'start_date': startDate,
      'end_date': endDate,
      'budget': totalPrice.toString(),
    }).select().single();
    
    final requestId = response['id'];
    
    await createNotification(
      uid: ownerUid,
      title: '¡Nueva solicitud de alquiler!',
      message: 'Un cliente quiere alquilar tu vehículo por S/ $totalPrice',
      category: 'rental',
      referenceId: requestId,
    );
    return requestId;
  }

  // Alquiler: El propietario ofrece su vehículo a una solicitud del mercado
  Future<void> offerRentalVehicle({
    required int requestId,
    required String ownerUid,
    required String vehicleDetails,
  }) async {
    await _supabase.from('rental_requests').update({
      'owner_uid': ownerUid,
      'status': 'PENDING',
      'vehicle_details': vehicleDetails,
    }).eq('id', requestId);
    
    final request = await _supabase.from('rental_requests').select().eq('id', requestId).single();
    
    await createNotification(
      uid: request['client_uid'],
      title: '¡Nueva oferta de vehículo!',
      message: 'Un propietario ha ofrecido su vehículo para tu solicitud de alquiler.',
      category: 'rental',
      referenceId: requestId,
    );
  }

  // Obtener solicitudes reales para el dueño
  Stream<List<Map<String, dynamic>>> getOwnerRentalRequests(String ownerUid) {
    return _supabase
        .from('rental_requests')
        .stream(primaryKey: ['id'])
        .eq('owner_uid', ownerUid)
        .order('created_at', ascending: false);
  }

  Future<void> updateRentalRequestStatus(int requestId, String status, {String? clientUid}) async {
    await _supabase.from('rental_requests').update({
      'status': status,
    }).eq('id', requestId);
    
    if (clientUid != null) {
      String msg = '';
      if (status == 'ACCEPTED') {
        msg = 'Tu solicitud de alquiler ha sido aceptada.';
      } else if (status == 'REJECTED') {
        msg = 'Tu solicitud de alquiler ha sido rechazada.';
      }
      if (msg.isNotEmpty) {
        await createNotification(
          uid: clientUid,
          title: 'Alquiler $status',
          message: msg,
          category: 'rental',
          referenceId: requestId,
        );
      }
    }
  }

  // ==========================================
  // PERFIL DE USUARIO
  // ==========================================

  Future<Map<String, dynamic>?> getUserProfile(String uid) async {
    try {
      final response = await _supabase
          .from('users')
          .select()
          .eq('id', uid)
          .maybeSingle();
      return response;
    } catch (e) {
      print('Error getting profile: $e');
      return null;
    }
  }

  Future<void> updateDriverLocation(String uid, double lat, double lng) async {
    try {
      await _supabase.from('users').update({
        'current_lat': lat,
        'current_lng': lng,
        'is_active': true,
      }).eq('id', uid);
    } catch (e) {
      print('Error updating driver location: $e');
      rethrow;
    }
  }

  Future<void> updateUserProfile(String uid, String name, String phone, [String? profileUrl]) async {
    final updateData = <String, dynamic>{
      'name': name,
      'phone': phone,
    };
    if (profileUrl != null) {
      updateData['profile_url'] = profileUrl;
    }

    await _supabase
        .from('users')
        .update(updateData)
        .eq('id', uid);
  }

  Future<String> uploadProfilePhoto(Uint8List bytes, String fileExt, String uid) async {
    final fileName = 'profile_${uid}_${DateTime.now().millisecondsSinceEpoch}.$fileExt';
    
    await _supabase.storage.from('user_profiles').uploadBinary(
          fileName,
          bytes,
        );
        
    final imageUrl = _supabase.storage.from('user_profiles').getPublicUrl(fileName);
    return imageUrl;
  }

  // Calificar a un usuario
  Future<void> submitRating(String targetUid, int score) async {
    final profile = await getUserProfile(targetUid);
    if (profile != null) {
      final currentRating = (profile['rating'] as num?)?.toDouble() ?? 5.0;
      final currentCount = (profile['rating_count'] as num?)?.toInt() ?? 0;
      
      final newCount = currentCount + 1;
      final newRating = ((currentRating * currentCount) + score) / newCount;

      await _supabase.from('users').update({
        'rating': newRating,
        'rating_count': newCount,
      }).eq('id', targetUid);
    }
  }

  // ==========================================
  // VEHÍCULOS DE CONDUCTOR (Driver Vehicles)
  // ==========================================

  Future<Map<String, dynamic>?> getDriverVehicle(String driverUid, {required String mode}) async {
    try {
      final response = await _supabase
          .from('driver_vehicles')
          .select()
          .eq('driver_uid', driverUid)
          .eq('mode', mode)
          .maybeSingle();
      return response;
    } catch (e) {
      print('Error getting driver vehicle: $e');
      return null;
    }
  }

  Future<void> registerDriverVehicle({
    required String driverUid,
    required String category,
    required String model,
    required String plate,
    required String mode,
    String? photoUrl,
  }) async {
    await _supabase.from('driver_vehicles').insert({
      'driver_uid': driverUid,
      'category': category,
      'model': model,
      'plate': plate,
      'mode': mode,
      'photo_url': photoUrl,
    });
  }

  Future<void> updateDriverVehicle({
    required String driverUid,
    required String category,
    required String model,
    required String plate,
    required String mode,
    String? photoUrl,
  }) async {
    final updateData = {
      'category': category,
      'model': model,
      'plate': plate,
    };
    if (photoUrl != null) {
      updateData['photo_url'] = photoUrl;
    }
    
    await _supabase
        .from('driver_vehicles')
        .update(updateData)
        .eq('driver_uid', driverUid)
        .eq('mode', mode);
  }

  Future<String> uploadDriverVehiclePhoto(Uint8List bytes, String fileExt, String driverUid) async {
    final fileName = 'vehicle_${driverUid}_${DateTime.now().millisecondsSinceEpoch}.$fileExt';
    
    await _supabase.storage.from('vehicle_photos').uploadBinary(
          fileName,
          bytes,
        );
        
    final imageUrl = _supabase.storage.from('vehicle_photos').getPublicUrl(fileName);
    return imageUrl;
  }

  // ==========================================
  // ADMINISTRADOR Y REPORTES
  // ==========================================

  Future<void> createReport(String reporterUid, String reportedUid, String reason) async {
    await _supabase.from('reports').insert({
      'reporter_uid': reporterUid,
      'reported_uid': reportedUid,
      'reason': reason,
      'status': 'PENDING'
    });
  }

  Future<List<Map<String, dynamic>>> getAllUsers() async {
    final response = await _supabase.from('users').select();
    return List<Map<String, dynamic>>.from(response);
  }

  Future<void> updateUserStatus(String uid, String status, {String? banReason}) async {
    final data = <String, dynamic>{'status': status};
    if (banReason != null) {
      data['ban_reason'] = banReason;
    } else if (status == 'ACTIVE') {
      data['ban_reason'] = null; // Limpiar razón al desbloquear
    }
    
    await _supabase.from('users').update(data).eq('id', uid);
  }

  Future<List<Map<String, dynamic>>> getAllReports() async {
    final response = await _supabase
        .from('reports')
        .select('*, reporter:users!reports_reporter_uid_fkey(name, email), reported:users!reports_reported_uid_fkey(name, email)')
        .order('created_at', ascending: false);
    return List<Map<String, dynamic>>.from(response);
  }

  Future<void> updateReportStatus(int reportId, String status) async {
    await _supabase.from('reports').update({'status': status}).eq('id', reportId);
  }

  Future<Map<String, dynamic>> getGlobalStats() async {
    try {
      final usersResponse = await _supabase.from('users').select('id');
      final urbanResponse = await _supabase.from('ride_requests').select('id').eq('status', 'SEARCHING');
      final intercityResponse = await _supabase.from('intercity_requests').select('id').eq('status', 'SEARCHING');
      final reportsResponse = await _supabase.from('reports').select('id').eq('status', 'PENDING');

      return {
        'total_users': usersResponse.length,
        'active_urban_rides': urbanResponse.length,
        'active_intercity_rides': intercityResponse.length,
        'pending_reports': reportsResponse.length,
      };
    } catch(e) {
      return {
        'total_users': 0,
        'active_urban_rides': 0,
        'active_intercity_rides': 0,
        'pending_reports': 0,
      };
    }
  }

  // ==========================================
  // HISTORIAL Y NOTIFICACIONES
  // ==========================================

  Future<List<Map<String, dynamic>>> getUserHistory(String uid, {bool isDriver = false}) async {
    final history = <Map<String, dynamic>>[];
    
    // Viajes Urbanos
    final rides = await _supabase.from('ride_requests')
        .select()
        .eq(isDriver ? 'driver_uid' : 'uid', uid)
        .eq('status', 'COMPLETED');
    for (var ride in rides) {
      ride['history_type'] = 'ride';
      history.add(ride);
    }

    // Courier (Envíos)
    final couriers = await _supabase.from('courier_requests')
        .select()
        .eq(isDriver ? 'driver_uid' : 'uid', uid)
        .eq('status', 'DELIVERED');
    for (var courier in couriers) {
      courier['history_type'] = 'courier';
      history.add(courier);
    }

    // Interprovincial
    final intercity = await _supabase.from('intercity_requests')
        .select()
        .eq(isDriver ? 'driver_uid' : 'uid', uid)
        .eq('status', 'COMPLETED');
    for (var trip in intercity) {
      trip['history_type'] = 'intercity';
      history.add(trip);
    }

    // Alquileres (Solo como cliente por ahora, o dueño si usamos rental_requests vinculados a su vehículo)
    if (!isDriver) {
      final rentals = await _supabase.from('rental_requests')
          .select()
          .eq('client_uid', uid)
          .eq('status', 'COMPLETED');
      for (var rental in rentals) {
        rental['history_type'] = 'rental';
        history.add(rental);
      }
    }

    // Ordenar descendente (más reciente primero)
    history.sort((a, b) {
      final dateA = DateTime.tryParse(a['created_at']?.toString() ?? '') ?? DateTime.now();
      final dateB = DateTime.tryParse(b['created_at']?.toString() ?? '') ?? DateTime.now();
      return dateB.compareTo(dateA);
    });

    return history;
  }

  Stream<int> getUnreadNotificationsCount(String uid) {
    return _supabase.from('notifications')
        .stream(primaryKey: ['id'])
        .eq('user_uid', uid)
        .map((data) => data.where((n) => n['is_read'] == false).length);
  }

  Stream<List<Map<String, dynamic>>> getNotifications(String uid) {
    return _supabase.from('notifications')
        .stream(primaryKey: ['id'])
        .eq('user_uid', uid)
        .order('created_at', ascending: false);
  }

  Future<void> markNotificationAsRead(int notificationId) async {
    await _supabase.from('notifications').update({'is_read': true}).eq('id', notificationId);
  }

  Future<void> createNotification({
    required String uid,
    required String title,
    required String message,
    required String category,
    required int referenceId,
  }) async {
    await _supabase.from('notifications').insert({
      'user_uid': uid,
      'title': title,
      'body': message,
      'category': category,
      'reference_id': referenceId,
      'is_read': false,
    });
  }

  // ==========================================
  // CHAT (Mensajes)
  // ==========================================

  Future<void> sendMessage({
    required String senderUid,
    required String receiverUid,
    required int referenceId,
    required String category,
    required String content,
  }) async {
    await _supabase.from('messages').insert({
      'sender_uid': senderUid,
      'receiver_uid': receiverUid,
      'reference_id': referenceId,
      'category': category,
      'content': content,
    });
    // Enviar notificación de nuevo mensaje
    await createNotification(
      uid: receiverUid,
      title: 'Nuevo Mensaje',
      message: content,
      category: category,
      referenceId: referenceId,
    );
  }

  Stream<List<Map<String, dynamic>>> getMessages(int referenceId, String category, {String? otherUid}) {
    return _supabase.from('messages')
        .stream(primaryKey: ['id'])
        .eq('reference_id', referenceId)
        .order('created_at', ascending: true)
        .map((list) {
          var filtered = list.where((m) => m['category'] == category).toList();
          if (otherUid != null && otherUid.isNotEmpty) {
            filtered = filtered.where((m) => m['sender_uid'] == otherUid || m['receiver_uid'] == otherUid).toList();
          }
          return filtered;
        });
  }

  Future<void> markMessagesAsRead(int referenceId, String category, String receiverUid) async {
    await _supabase.from('messages')
        .update({'is_read': true})
        .eq('reference_id', referenceId)
        .eq('category', category)
        .eq('receiver_uid', receiverUid)
        .eq('is_read', false);
  }

  Future<String?> getRequestStatus(int referenceId, String category) async {
    try {
      String table = '';
      if (category.toLowerCase() == 'passenger' || category.toLowerCase() == 'driver') {
        table = 'ride_requests';
      } else if (category.toLowerCase() == 'courier') {
        table = 'courier_requests';
      } else if (category.toLowerCase() == 'rental') {
        table = 'rental_requests';
      } else if (category.toLowerCase() == 'intercity') {
        table = 'intercity_requests';
      } else {
        return null;
      }
      final response = await _supabase.from(table).select('status').eq('id', referenceId).maybeSingle();
      return response?['status'];
    } catch(e) {
      return null;
    }
  }

  // ==========================================
  // REFRESH DE SOLICITUDES
  // ==========================================
  
  Future<void> refreshRequestTime(int requestId, String category) async {
    String table = '';
    if (category.toLowerCase() == 'ride' || category.toLowerCase() == 'passenger') {
      table = 'ride_requests';
    } else if (category.toLowerCase() == 'courier') {
      table = 'courier_requests';
    } else if (category.toLowerCase() == 'intercity') {
      table = 'intercity_requests';
    } else {
      return;
    }
    
    await _supabase.from(table).update({
      'created_at': DateTime.now().toIso8601String(),
    }).eq('id', requestId);
  }
}
