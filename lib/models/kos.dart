/// Daftar tipe kos yang didukung pada versi 1 (sesuai constraint DB).
const List<String> kKosTypes = ['Putra', 'Putri', 'Campur'];

/// Daftar 6 fasilitas tetap pada versi 1 (sesuai PRD dan constraint DB).
const List<String> kKosFacilities = [
  'WiFi',
  'AC',
  'Kamar Mandi Dalam',
  'Parkir Motor',
  'Dapur',
  'Kasur/Lemari',
];

/// Data kos (sesuai tabel `public.kos` beserta join opsional `profiles.name`).
class Kos {
  const Kos({
    required this.id,
    required this.ownerId,
    required this.name,
    required this.area,
    required this.address,
    required this.monthlyPrice,
    required this.type,
    required this.facilities,
    required this.description,
    required this.contactPhone,
    required this.availableRooms,
    this.ownerName,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String ownerId;
  final String name;
  final String area;
  final String address;
  final int monthlyPrice;
  final String type;
  final List<String> facilities;
  final String description;
  final String contactPhone;
  final int availableRooms;
  final String? ownerName;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  /// Bernilai `true` bila sisa kamar `0` (ditampilkan sebagai badge "Penuh").
  bool get isFull => availableRooms == 0;

  factory Kos.fromJson(Map<String, dynamic> json) {
    final rawFacilities = json['facilities'];
    final facilities = rawFacilities is List
        ? rawFacilities.map((item) => item.toString()).toList()
        : <String>[];

    final rawProfile = json['profiles'];
    final ownerName = rawProfile is Map<String, dynamic>
        ? rawProfile['name'] as String?
        : null;

    final rawCreatedAt = json['created_at'] as String?;
    final rawUpdatedAt = json['updated_at'] as String?;

    return Kos(
      id: json['id'] as String,
      ownerId: json['owner_id'] as String,
      name: json['name'] as String,
      area: json['area'] as String,
      address: json['address'] as String,
      monthlyPrice: (json['monthly_price'] as num).toInt(),
      type: json['type'] as String,
      facilities: facilities,
      description: json['description'] as String,
      contactPhone: json['contact_phone'] as String,
      availableRooms: (json['available_rooms'] as num).toInt(),
      ownerName: ownerName,
      createdAt: rawCreatedAt != null ? DateTime.tryParse(rawCreatedAt) : null,
      updatedAt: rawUpdatedAt != null ? DateTime.tryParse(rawUpdatedAt) : null,
    );
  }

  /// Konversi ke format kolom tabel `public.kos` (tanpa kolom join `ownerName`).
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'owner_id': ownerId,
      'name': name,
      'area': area,
      'address': address,
      'monthly_price': monthlyPrice,
      'type': type,
      'facilities': facilities,
      'description': description,
      'contact_phone': contactPhone,
      'available_rooms': availableRooms,
      if (createdAt != null) 'created_at': createdAt!.toIso8601String(),
      if (updatedAt != null) 'updated_at': updatedAt!.toIso8601String(),
    };
  }

  Kos copyWith({
    String? id,
    String? ownerId,
    String? name,
    String? area,
    String? address,
    int? monthlyPrice,
    String? type,
    List<String>? facilities,
    String? description,
    String? contactPhone,
    int? availableRooms,
    String? ownerName,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Kos(
      id: id ?? this.id,
      ownerId: ownerId ?? this.ownerId,
      name: name ?? this.name,
      area: area ?? this.area,
      address: address ?? this.address,
      monthlyPrice: monthlyPrice ?? this.monthlyPrice,
      type: type ?? this.type,
      facilities: facilities ?? this.facilities,
      description: description ?? this.description,
      contactPhone: contactPhone ?? this.contactPhone,
      availableRooms: availableRooms ?? this.availableRooms,
      ownerName: ownerName ?? this.ownerName,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
