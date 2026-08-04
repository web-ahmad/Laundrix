import 'package:equatable/equatable.dart';

class ServiceCategoryEntity extends Equatable {
  final String id;
  final String businessId;
  final String name;
  final String? icon;
  final bool isActive;
  final DateTime createdAt;

  const ServiceCategoryEntity({
    required this.id,
    required this.businessId,
    required this.name,
    this.icon,
    this.isActive = true,
    required this.createdAt,
  });

  @override
  List<Object?> get props => [id, businessId, name, icon, isActive, createdAt];

  ServiceCategoryEntity copyWith({
    String? id,
    String? businessId,
    String? name,
    String? icon,
    bool? isActive,
    DateTime? createdAt,
  }) {
    return ServiceCategoryEntity(
      id: id ?? this.id,
      businessId: businessId ?? this.businessId,
      name: name ?? this.name,
      icon: icon ?? this.icon,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
