// lib/features/auth/domain/entities/user_entity.dart

import 'package:equatable/equatable.dart';

enum UserRole {
  superAdmin,
  businessOwner,
  branchManager,
  reception,
  washer,
  ironStaff,
  packingStaff,
  deliveryRider,
  customer,
}

extension UserRoleExtension on UserRole {
  String get displayName {
    switch (this) {
      case UserRole.superAdmin:
        return 'Super Admin';
      case UserRole.businessOwner:
        return 'Business Owner';
      case UserRole.branchManager:
        return 'Branch Manager';
      case UserRole.reception:
        return 'Reception Staff';
      case UserRole.washer:
        return 'Washer';
      case UserRole.ironStaff:
        return 'Iron Staff';
      case UserRole.packingStaff:
        return 'Packing Staff';
      case UserRole.deliveryRider:
        return 'Delivery Rider';
      case UserRole.customer:
        return 'Customer';
    }
  }

  String get key {
    switch (this) {
      case UserRole.superAdmin:
        return 'super_admin';
      case UserRole.businessOwner:
        return 'business_owner';
      case UserRole.branchManager:
        return 'branch_manager';
      case UserRole.reception:
        return 'reception';
      case UserRole.washer:
        return 'washer';
      case UserRole.ironStaff:
        return 'iron_staff';
      case UserRole.packingStaff:
        return 'packing_staff';
      case UserRole.deliveryRider:
        return 'delivery_rider';
      case UserRole.customer:
        return 'customer';
    }
  }

  static UserRole fromKey(String key) {
    switch (key) {
      case 'super_admin':
        return UserRole.superAdmin;
      case 'business_owner':
        return UserRole.businessOwner;
      case 'branch_manager':
        return UserRole.branchManager;
      case 'reception':
        return UserRole.reception;
      case 'washer':
        return UserRole.washer;
      case 'iron_staff':
        return UserRole.ironStaff;
      case 'packing_staff':
        return UserRole.packingStaff;
      case 'delivery_rider':
        return UserRole.deliveryRider;
      default:
        return UserRole.customer;
    }
  }

  String get dashboardRoute {
    switch (this) {
      case UserRole.superAdmin:
        return '/super-admin';
      case UserRole.businessOwner:
        return '/owner';
      case UserRole.branchManager:
        return '/manager';
      case UserRole.reception:
        return '/reception';
      case UserRole.washer:
        return '/washer';
      case UserRole.ironStaff:
        return '/iron-staff';
      case UserRole.packingStaff:
        return '/packing';
      case UserRole.deliveryRider:
        return '/delivery';
      case UserRole.customer:
        return '/customer';
    }
  }
}

class UserEntity extends Equatable {
  final String id;
  final String email;
  final String name;
  final String? phone;
  final String? avatarUrl;
  final UserRole role;
  final String? businessId;
  final String? branchId;
  final bool isActive;
  final DateTime createdAt;

  const UserEntity({
    required this.id,
    required this.email,
    required this.name,
    this.phone,
    this.avatarUrl,
    required this.role,
    this.businessId,
    this.branchId,
    this.isActive = true,
    required this.createdAt,
  });

  @override
  List<Object?> get props => [id, email, name, role, businessId, branchId, isActive];

  UserEntity copyWith({
    String? id,
    String? email,
    String? name,
    String? phone,
    String? avatarUrl,
    UserRole? role,
    String? businessId,
    String? branchId,
    bool? isActive,
    DateTime? createdAt,
  }) {
    return UserEntity(
      id: id ?? this.id,
      email: email ?? this.email,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      role: role ?? this.role,
      businessId: businessId ?? this.businessId,
      branchId: branchId ?? this.branchId,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
