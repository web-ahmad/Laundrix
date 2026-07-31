import 'package:equatable/equatable.dart';

enum BranchStatus { active, inactive, underMaintenance }

class BranchEntity extends Equatable {
  final String id;
  final String businessId; // The parent business owning this branch
  final String name;
  final String? branchCode;
  final String address;
  final String? city;
  final String? state;
  final String? postalCode;
  final String phone;
  final String? whatsapp;
  final String? email;
  final bool isFranchise;
  final String? managerId;
  final BranchStatus status;
  final Map<String, String>? businessHours;
  final List<String> images;
  final double? latitude;
  final double? longitude;
  final String? googlePlaceId;
  final DateTime createdAt;

  const BranchEntity({
    required this.id,
    required this.businessId,
    required this.name,
    this.branchCode,
    required this.address,
    this.city,
    this.state,
    this.postalCode,
    required this.phone,
    this.whatsapp,
    this.email,
    this.isFranchise = false,
    this.managerId,
    this.status = BranchStatus.active,
    this.businessHours,
    this.images = const [],
    this.latitude,
    this.longitude,
    this.googlePlaceId,
    required this.createdAt,
  });

  @override
  List<Object?> get props => [
        id,
        businessId,
        name,
        branchCode,
        address,
        city,
        state,
        postalCode,
        phone,
        whatsapp,
        email,
        isFranchise,
        managerId,
        status,
        businessHours,
        images,
        latitude,
        longitude,
        googlePlaceId,
        createdAt,
      ];

  BranchEntity copyWith({
    String? id,
    String? businessId,
    String? name,
    String? branchCode,
    String? address,
    String? city,
    String? state,
    String? postalCode,
    String? phone,
    String? whatsapp,
    String? email,
    bool? isFranchise,
    String? managerId,
    BranchStatus? status,
    Map<String, String>? businessHours,
    List<String>? images,
    double? latitude,
    double? longitude,
    String? googlePlaceId,
    DateTime? createdAt,
  }) {
    return BranchEntity(
      id: id ?? this.id,
      businessId: businessId ?? this.businessId,
      name: name ?? this.name,
      branchCode: branchCode ?? this.branchCode,
      address: address ?? this.address,
      city: city ?? this.city,
      state: state ?? this.state,
      postalCode: postalCode ?? this.postalCode,
      phone: phone ?? this.phone,
      whatsapp: whatsapp ?? this.whatsapp,
      email: email ?? this.email,
      isFranchise: isFranchise ?? this.isFranchise,
      managerId: managerId ?? this.managerId,
      status: status ?? this.status,
      businessHours: businessHours ?? this.businessHours,
      images: images ?? this.images,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      googlePlaceId: googlePlaceId ?? this.googlePlaceId,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
