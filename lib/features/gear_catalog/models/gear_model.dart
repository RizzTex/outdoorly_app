import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:hive/hive.dart';

part 'gear_model.g.dart';

@HiveType(typeId: 0)
class GearModel extends HiveObject {
  GearModel({
    required this.id,
    required this.name,
    required this.category,
    required this.pricePerDay,
    required this.depositFee,
    required this.stock,
    this.imagePath,
    this.isAvailable = true,
    this.vendorId = '',
  });

  @HiveField(0)
  String id;

  @HiveField(1)
  String name;

  @HiveField(2)
  String category;

  @HiveField(3)
  double pricePerDay;

  @HiveField(4)
  double depositFee;

  @HiveField(5)
  int stock;

  @HiveField(6)
  String? imagePath;

  @HiveField(7)
  bool isAvailable;

  /// UID of the vendor that owns this gear in Firestore.
  String vendorId;

  /// Categories defined in blueprint (kept as free text for flexibility).
  static const List<String> categories = <String>[
    'Tenda',
    'Carrier',
    'Sleeping Bag',
    'Penerangan',
    'Masak',
    'Accessories',
  ];

  GearModel copyWith({
    String? id,
    String? name,
    String? category,
    double? pricePerDay,
    double? depositFee,
    int? stock,
    String? imagePath,
    bool? isAvailable,
    String? vendorId,
  }) {
    return GearModel(
      id: id ?? this.id,
      name: name ?? this.name,
      category: category ?? this.category,
      pricePerDay: pricePerDay ?? this.pricePerDay,
      depositFee: depositFee ?? this.depositFee,
      stock: stock ?? this.stock,
      imagePath: imagePath ?? this.imagePath,
      isAvailable: isAvailable ?? this.isAvailable,
      vendorId: vendorId ?? this.vendorId,
    );
  }

  factory GearModel.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final Map<String, dynamic> data = doc.data() ?? <String, dynamic>{};
    return GearModel(
      id: doc.id,
      name: (data['name'] as String?) ?? '',
      category: (data['category'] as String?) ?? 'Accessories',
      pricePerDay: ((data['pricePerDay'] as num?) ?? 0).toDouble(),
      depositFee: ((data['depositFee'] as num?) ?? 0).toDouble(),
      stock: ((data['stock'] as num?) ?? 0).toInt(),
      imagePath: data['imagePath'] as String?,
      isAvailable: (data['isAvailable'] as bool?) ?? true,
      vendorId: (data['vendorId'] as String?) ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'name': name,
      'category': category,
      'pricePerDay': pricePerDay,
      'depositFee': depositFee,
      'stock': stock,
      'imagePath': imagePath,
      'isAvailable': isAvailable,
      'vendorId': vendorId,
    };
  }
}