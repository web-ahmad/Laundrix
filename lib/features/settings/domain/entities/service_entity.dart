import 'package:equatable/equatable.dart';

class ServiceEntity extends Equatable {
  final String id;
  final String businessId;
  final String? branchId;
  final String name;      // e.g., "Shirt"
  final String category;  // e.g., "Wash & Iron", "Dry Clean"
  final double price;
  final bool isActive;
  final DateTime createdAt;

  const ServiceEntity({
    required this.id,
    required this.businessId,
    this.branchId,
    required this.name,
    required this.category,
    required this.price,
    this.isActive = true,
    required this.createdAt,
  });

  @override
  List<Object?> get props => [id, businessId, branchId, name, category, price, isActive];

  ServiceEntity copyWith({
    String? id,
    String? businessId,
    String? branchId,
    String? name,
    String? category,
    double? price,
    bool? isActive,
    DateTime? createdAt,
  }) {
    return ServiceEntity(
      id: id ?? this.id,
      businessId: businessId ?? this.businessId,
      branchId: branchId ?? this.branchId,
      name: name ?? this.name,
      category: category ?? this.category,
      price: price ?? this.price,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
