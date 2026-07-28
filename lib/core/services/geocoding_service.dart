import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';
import 'package:flutter/foundation.dart';

class GeocodingService {
  static const String _apiKey = 'AIzaSyAAodv9jaewVslr1NEK0RXrQuWOt4x5Nu4'; 
  
  static Future<String> getAddressFromLatLng(LatLng position) async {
    // A pedido del usuario, para evitar costos de API por ahora, 
    // devolveremos directamente las coordenadas (Lat, Lng).
    // Esto es suficiente para ubicar los puntos en el mapa para los conductores.
    
    // Simular un pequeño retardo de red para la animación de carga (opcional)
    await Future.delayed(const Duration(milliseconds: 300));

    final lat = position.latitude.toStringAsFixed(5);
    final lng = position.longitude.toStringAsFixed(5);
    
    return '$lat, $lng';
  }
}
