import 'dart:typed_data';

class CourierRequestData {
  static final CourierRequestData _instance = CourierRequestData._internal();
  factory CourierRequestData() => _instance;
  CourierRequestData._internal();

  String origin = '';
  String destination = '';
  String packageDetails = '<5kg';
  String recipientName = '';
  String recipientPhone = '';
  Uint8List? packagePhotoBytes;
  String? packagePhotoExt;
  
  double? originLat;
  double? originLng;
  double? destLat;
  double? destLng;
  
  void clear() {
    origin = '';
    destination = '';
    packageDetails = '<5kg';
    recipientName = '';
    recipientPhone = '';
    packagePhotoBytes = null;
    packagePhotoExt = null;
    originLat = null;
    originLng = null;
    destLat = null;
    destLng = null;
  }
}
