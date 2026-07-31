// lib/features/businesses/presentation/providers/branch_provider.dart

import 'package:equatable/equatable.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../domain/entities/branch_entity.dart';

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

  BranchListNotifier(this._client) : super(const BranchListState()) {
    fetchBranches();
  }

  // ── Fetch branches from Supabase ─────────────────────────────────────────
  Future<void> fetchBranches() async {
    state = state.copyWith(isLoading: true);
    try {
      final data = await _client
          .from('branches')
          .select()
          .order('created_at', ascending: true);

      final branches = (data as List).map((e) => _fromMap(e)).toList();
      state = state.copyWith(branches: branches, isLoading: false);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<void> addBranch(BranchEntity branch) async {
    try {
      final inserted = await _client.from('branches').insert({
        'business_id': branch.businessId,
        'name': branch.name,
        'address': branch.address,
        'phone': branch.phone,
        'is_franchise': branch.isFranchise,
        'created_at': branch.createdAt.toIso8601String(),
      }).select().single();

      final newBranch = _fromMap(inserted);
      state = state.copyWith(branches: [...state.branches, newBranch]);
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }

  Future<void> updateBranch(BranchEntity branch) async {
    try {
      await _client.from('branches').update({
        'name': branch.name,
        'address': branch.address,
        'phone': branch.phone,
        'is_franchise': branch.isFranchise,
      }).eq('id', branch.id);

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

  // ── Map Supabase row → BranchEntity ─────────────────────────────────────
  BranchEntity _fromMap(Map<String, dynamic> data) {
    return BranchEntity(
      id: data['id'].toString(),
      businessId: data['business_id'] ?? 'biz_1',
      name: data['name'] ?? '',
      address: data['address'],
      phone: data['phone'],
      isFranchise: data['is_franchise'] ?? false,
      createdAt: data['created_at'] != null
          ? DateTime.parse(data['created_at'])
          : DateTime.now(),
    );
  }
}

final branchListProvider =
    StateNotifierProvider<BranchListNotifier, BranchListState>((ref) {
  return BranchListNotifier(Supabase.instance.client);
});
