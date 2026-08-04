import 'package:equatable/equatable.dart';

class BranchPriceEntity extends Equatable {
  final String id;
  final String branchId;
  final String itemId;
  final double price;
  final int turnaroundHours;
  final bool isActive;
  final DateTime createdAt;

  const BranchPriceEntity({
    required this.id,
    required this.branchId,
    required this.itemId,
    required this.price,
    this.turnaroundHours = 24,
    this.isActive = true,
    required this.createdAt,
  });

  @override
  List<Object?> get props => [id, branchId, itemId, price, turnaroundHours, isActive, createdAt];

  BranchPriceEntity copyWith({
    String? id,
    String? branchId,
    String? itemId,
    double? price,
    int? turnaroundHours,
    bool? isActive,
    DateTime? createdAt,
  }) {
    return BranchPriceEntity(
      id: id ?? this.id,
      branchId: branchId ?? this.branchId,
      itemId: itemId ?? this.itemId,
      price: price ?? this.price,
      turnaroundHours: turnaroundHours ?? this.turnaroundHours,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
