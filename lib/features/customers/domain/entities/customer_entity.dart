// lib/features/customers/domain/entities/customer_entity.dart

import 'package:equatable/equatable.dart';

enum MembershipTier { silver, gold, platinum }

extension MembershipTierExt on MembershipTier {
  String get label {
    switch (this) {
      case MembershipTier.silver:
        return 'Silver';
      case MembershipTier.gold:
        return 'Gold';
      case MembershipTier.platinum:
        return 'Platinum';
    }
  }

  static MembershipTier fromString(String value) {
    switch (value.toLowerCase()) {
      case 'gold':
        return MembershipTier.gold;
      case 'platinum':
        return MembershipTier.platinum;
      default:
        return MembershipTier.silver;
    }
  }
}

class CustomerEntity extends Equatable {
  final String id;
  final String businessId;
  final String? defaultBranchId; // New field for Multi-Branch System
  final String name;
  final String? phone;
  final String? whatsapp;
  final String? email;
  final String? address;
  final String? googleMapsLocation;
  final double? currentLatitude; // New GPS field
  final double? currentLongitude; // New GPS field
  final String? avatarUrl;
  final String? notes;
  final List<String> preferredServices;
  final int loyaltyPoints;
  final MembershipTier membershipTier;
  final double totalSpending;
  final double outstandingBalance;
  final String? referralCode;
  final int totalOrders;
  final DateTime? lastOrderDate;
  final DateTime createdAt;
  final String? tempPassword; // Used only once upon creation for WhatsApp

  const CustomerEntity({
    required this.id,
    required this.businessId,
    this.defaultBranchId,
    required this.name,
    this.phone,
    this.whatsapp,
    this.email,
    this.address,
    this.googleMapsLocation,
    this.currentLatitude,
    this.currentLongitude,
    this.avatarUrl,
    this.notes,
    this.preferredServices = const [],
    this.loyaltyPoints = 0,
    this.membershipTier = MembershipTier.silver,
    this.totalSpending = 0,
    this.outstandingBalance = 0,
    this.referralCode,
    this.totalOrders = 0,
    this.lastOrderDate,
    required this.createdAt,
    this.tempPassword,
  });

  @override
  List<Object?> get props => [id, businessId, defaultBranchId, name, phone, email, currentLatitude, currentLongitude, tempPassword];

  CustomerEntity copyWith({
    String? id,
    String? businessId,
    String? defaultBranchId,
    String? name,
    String? phone,
    String? whatsapp,
    String? email,
    String? address,
    String? googleMapsLocation,
    double? currentLatitude,
    double? currentLongitude,
    String? avatarUrl,
    String? notes,
    List<String>? preferredServices,
    int? loyaltyPoints,
    MembershipTier? membershipTier,
    double? totalSpending,
    double? outstandingBalance,
    String? referralCode,
    int? totalOrders,
    DateTime? lastOrderDate,
    DateTime? createdAt,
    String? tempPassword,
  }) {
    return CustomerEntity(
      id: id ?? this.id,
      businessId: businessId ?? this.businessId,
      defaultBranchId: defaultBranchId ?? this.defaultBranchId,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      whatsapp: whatsapp ?? this.whatsapp,
      email: email ?? this.email,
      address: address ?? this.address,
      googleMapsLocation: googleMapsLocation ?? this.googleMapsLocation,
      currentLatitude: currentLatitude ?? this.currentLatitude,
      currentLongitude: currentLongitude ?? this.currentLongitude,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      notes: notes ?? this.notes,
      preferredServices: preferredServices ?? this.preferredServices,
      loyaltyPoints: loyaltyPoints ?? this.loyaltyPoints,
      membershipTier: membershipTier ?? this.membershipTier,
      totalSpending: totalSpending ?? this.totalSpending,
      outstandingBalance: outstandingBalance ?? this.outstandingBalance,
      referralCode: referralCode ?? this.referralCode,
      totalOrders: totalOrders ?? this.totalOrders,
      lastOrderDate: lastOrderDate ?? this.lastOrderDate,
      createdAt: createdAt ?? this.createdAt,
      tempPassword: tempPassword ?? this.tempPassword,
    );
  }
}
