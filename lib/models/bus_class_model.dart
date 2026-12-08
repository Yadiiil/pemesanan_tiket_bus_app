import 'dart:convert';

class BusClassModel {
  final int? id;
  final String companyName;
  final String className;
  final int unitCount;
  final String route;
  final int price;
  final String seatModel;
  final String facilities;
  final String outlets;
  final List<String> images; // Maksimal 3 gambar (Base64 data URI atau path)

  BusClassModel({
    this.id,
    required this.companyName,
    required this.className,
    required this.unitCount,
    required this.route,
    required this.price,
    required this.seatModel,
    required this.facilities,
    required this.outlets,
    List<String> images = const [],
  }) : images = images.take(3).toList();

  String get primaryImage =>
      images.isNotEmpty ? images.first : 'assets/images/terminal.jpg';

  BusClassModel copyWith({
    int? id,
    String? companyName,
    String? className,
    int? unitCount,
    String? route,
    int? price,
    String? seatModel,
    String? facilities,
    String? outlets,
    List<String>? images,
  }) {
    return BusClassModel(
      id: id ?? this.id,
      companyName: companyName ?? this.companyName,
      className: className ?? this.className,
      unitCount: unitCount ?? this.unitCount,
      route: route ?? this.route,
      price: price ?? this.price,
      seatModel: seatModel ?? this.seatModel,
      facilities: facilities ?? this.facilities,
      outlets: outlets ?? this.outlets,
      images: (images ?? this.images).take(3).toList(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'company_name': companyName,
      'class_name': className,
      'unit_count': unitCount,
      'route': route,
      'price': price,
      'seat_model': seatModel,
      'facilities': facilities,
      'outlets': outlets,
      'images_json': jsonEncode(images.take(3).toList()),
    };
  }

  factory BusClassModel.fromMap(Map<String, dynamic> map) {
    List<String> parsedImages = [];

    final rawJson = map['images_json'];
    if (rawJson is String && rawJson.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawJson);
        if (decoded is List) {
          parsedImages = decoded
              .map((e) => e.toString())
              .where((e) => e.isNotEmpty)
              .take(3)
              .toList();
        }
      } catch (_) {}
    }

    // Fallback kalau data lama masih pakai kolom 'image_path'
    if (parsedImages.isEmpty && map['image_path'] is String) {
      final legacyPath = (map['image_path'] as String).trim();
      if (legacyPath.isNotEmpty) {
        parsedImages = [legacyPath];
      }
    }

    return BusClassModel(
      id: map['id'] as int?,
      companyName: (map['company_name'] ?? '') as String,
      className: (map['class_name'] ?? '') as String,
      unitCount: (map['unit_count'] ?? 1) as int,
      route: (map['route'] ?? '') as String,
      price: (map['price'] ?? 0) as int,
      seatModel: (map['seat_model'] ?? '') as String,
      facilities: (map['facilities'] ?? '') as String,
      outlets: (map['outlets'] ?? '') as String,
      images: parsedImages,
    );
  }
}