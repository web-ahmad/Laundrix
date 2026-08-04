import 'package:equatable/equatable.dart';

class ItemEntity extends Equatable {
  final String id;
  final String businessId;
  final String categoryId;
  final String name;
  final String? icon;
  final bool isActive;
  final DateTime createdAt;

  const ItemEntity({
    required this.id,
    required this.businessId,
    required this.categoryId,
    required this.name,
    this.icon,
    this.isActive = true,
    required this.createdAt,
  });

  @override
  List<Object?> get props => [id, businessId, categoryId, name, icon, isActive, createdAt];

  ItemEntity copyWith({
    String? id,
    String? businessId,
    String? categoryId,
    String? name,
    String? icon,
    bool? isActive,
    DateTime? createdAt,
  }) {
    return ItemEntity(
      id: id ?? this.id,
      businessId: businessId ?? this.businessId,
      categoryId: categoryId ?? this.categoryId,
      name: name ?? this.name,
      icon: icon ?? this.icon,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
