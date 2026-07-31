// lib/features/businesses/presentation/providers/branch_provider.dart

import 'package:equatable/equatable.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../domain/entities/branch_entity.dart';
import '../../../auth/presentation/providers/auth_provider.dart';

class BranchListState extends Equatable {
  final List<BranchEntity> branches;
  final bool isLoading;
  final String? error;

  const BranchListState({
    this.branches = const [],
    this.isLoading = false,
    this.error,
  });

  @override
  List<Object?> get props => [branches, isLoading, error];

  BranchListState copyWith({
    List<BranchEntity>? branches,
    bool? isLoading,
    String? error,
  }) {
    return BranchListState(
      branches: branches ?? this.branches,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }
}

class BranchListNotifier extends StateNotifier<BranchListState> {
  final SupabaseClient _client;
  final Ref _ref;

  BranchListNotifier(this._client, this._ref) : super(const BranchListState()) {
    fetchBranches();
  }

  String get _businessId => _ref.read(currentBusinessIdProvider);

  // ── Fetch branches from Supabase ─────────────────────────────────────────
  Future<void> fetchBranches() async {
    state = state.copyWith(isLoading: true);
    try {
      final data = await _client
          .from('branches')
          .select()
          .eq('business_id', _businessId)
          .order('created_at', ascending: true);

      final branches = (data as List).map((e) => _fromMap(e)).toList();
      state = state.copyWith(branches: branches, isLoading: false);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<void> addBranch(BranchEntity branch) async {
    try {
      final inserted = await _client
          .from('branches')
          .insert(_toMap(branch)..['created_at'] = branch.createdAt.toIso8601String())
          .select()
          .single();

      final newBranch = _fromMap(inserted);
      state = state.copyWith(branches: [...state.branches, newBranch]);
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }

  Future<void> updateBranch(BranchEntity branch) async {
    try {
      await _client.from('branches').update(_toMap(branch)).eq('id', branch.id);

      final updated = state.branches
          .map((b) => b.id == branch.id ? branch : b)
          .toList();
      state = state.copyWith(branches: updated);
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }

  Future<void> deleteBranch(String id) async {
    try {
      await _client.from('branches').delete().eq('id', id);
      state = state.copyWith(
        branches: state.branches.where((b) => b.id != id).toList(),
      );
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }

  // ── BranchEntity → Supabase row ─────────────────────────────────────────
  // Pehle sirf name/address/phone save hote thay — map pe pin ki hui GPS
  // location, business hours, images sab DB tak pohanchte hi nahi thay.
  Map<String, dynamic> _toMap(BranchEntity b) => {
        'business_id': _businessId,
        'name': b.name,
        'branch_code': b.branchCode,
        'address': b.address,
        'city': b.city,
        'state': b.state,
        'postal_code': b.postalCode,
        'phone': b.phone,
        'whatsapp': b.whatsapp,
        'email': b.email,
        'is_franchise': b.isFranchise,
        'manager_id': b.managerId,
        'status': b.status.name,
        'business_hours': b.businessHours,
        'images': b.images,
        'latitude': b.latitude,
        'longitude': b.longitude,
        'google_place_id': b.googlePlaceId,
      };

  // ── Map Supabase row → BranchEntity ─────────────────────────────────────
  BranchEntity _fromMap(Map<String, dynamic> data) {
    return BranchEntity(
      id: data['id'].toString(),
      businessId: data['business_id']?.toString() ?? '',
      name: data['name'] ?? '',
      branchCode: data['branch_code'],
      address: data['address'] ?? '',
      city: data['city'],
      state: data['state'],
      postalCode: data['postal_code'],
      phone: data['phone'] ?? '',
      whatsapp: data['whatsapp'],
      email: data['email'],
      isFranchise: data['is_franchise'] ?? false,
      managerId: data['manager_id']?.toString(),
      status: _parseStatus(data['status']),
      businessHours: data['business_hours'] == null
          ? null
          : Map<String, String>.from(data['business_hours'] as Map),
      images: List<String>.from(data['images'] ?? const []),
      latitude: (data['latitude'] as num?)?.toDouble(),
      longitude: (data['longitude'] as num?)?.toDouble(),
      googlePlaceId: data['google_place_id'],
      createdAt: data['created_at'] != null
          ? DateTime.parse(data['created_at'])
          : DateTime.now(),
    );
  }

  BranchStatus _parseStatus(String? value) {
    switch (value) {
      case 'inactive':
        return BranchStatus.inactive;
      case 'underMaintenance':
      case 'under_maintenance':
        return BranchStatus.underMaintenance;
      default:
        return BranchStatus.active;
    }
  }
}

final branchListProvider =
    StateNotifierProvider<BranchListNotifier, BranchListState>((ref) {
  return BranchListNotifier(Supabase.instance.client, ref);
});
