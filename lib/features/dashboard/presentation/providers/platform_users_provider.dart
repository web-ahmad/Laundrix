import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../auth/domain/entities/user_entity.dart';

/// Platform ka koi bhi user, apne business ke naam ke saath.
///
/// Sirf Super Admin ke liye — `users_select` policy (migration 0008) super
/// admin ko saare businesses ke users dekhne deti hai.
class PlatformUser {
  const PlatformUser({required this.user, this.businessName});

  final UserEntity user;
  final String? businessName;
}

class PlatformUsersState {
  const PlatformUsersState({
    this.users = const [],
    this.isLoading = false,
    this.error,
    this.searchQuery = '',
    this.roleFilter,
  });

  final List<PlatformUser> users;
  final bool isLoading;
  final String? error;
  final String searchQuery;
  final UserRole? roleFilter;

  PlatformUsersState copyWith({
    List<PlatformUser>? users,
    bool? isLoading,
    String? error,
    bool clearError = false,
    String? searchQuery,
    UserRole? roleFilter,
    bool clearRoleFilter = false,
  }) {
    return PlatformUsersState(
      users: users ?? this.users,
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : (error ?? this.error),
      searchQuery: searchQuery ?? this.searchQuery,
      roleFilter: clearRoleFilter ? null : (roleFilter ?? this.roleFilter),
    );
  }

  List<PlatformUser> get filtered {
    var list = users;

    if (roleFilter != null) {
      list = list.where((u) => u.user.role == roleFilter).toList();
    }

    if (searchQuery.isNotEmpty) {
      final q = searchQuery.toLowerCase();
      list = list.where((u) {
        return u.user.name.toLowerCase().contains(q) ||
            u.user.email.toLowerCase().contains(q) ||
            (u.user.phone?.contains(q) ?? false) ||
            (u.businessName?.toLowerCase().contains(q) ?? false);
      }).toList();
    }

    return list;
  }

  /// Har role mein kitne users — filter chips ke counts ke liye.
  Map<UserRole, int> get countsByRole {
    final counts = <UserRole, int>{};
    for (final u in users) {
      counts[u.user.role] = (counts[u.user.role] ?? 0) + 1;
    }
    return counts;
  }

  int get activeCount => users.where((u) => u.user.isActive).length;
}

class PlatformUsersNotifier extends StateNotifier<PlatformUsersState> {
  PlatformUsersNotifier() : super(const PlatformUsersState()) {
    fetch();
  }

  SupabaseClient get _client => Supabase.instance.client;

  Future<void> fetch() async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final data = await _client
          .from('users')
          .select('*, businesses(name)')
          .order('created_at', ascending: false)
          .limit(500);

      final users = (data as List).map((row) {
        final map = row as Map<String, dynamic>;
        return PlatformUser(
          user: UserEntity(
            id: map['id'].toString(),
            email: map['email'] ?? '',
            name: map['name'] ?? '',
            phone: map['phone'],
            avatarUrl: map['avatar_url'],
            role: UserRoleExtension.fromKey(map['role'] ?? 'customer'),
            businessId: map['business_id']?.toString(),
            branchId: map['branch_id']?.toString(),
            isActive: map['is_active'] ?? true,
            createdAt: map['created_at'] != null
                ? DateTime.parse(map['created_at'])
                : DateTime.now(),
          ),
          businessName: map['businesses'] is Map
              ? (map['businesses'] as Map)['name'] as String?
              : null,
        );
      }).toList();

      state = state.copyWith(users: users, isLoading: false);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  void setSearch(String query) => state = state.copyWith(searchQuery: query);

  void setRoleFilter(UserRole? role) => role == null
      ? state = state.copyWith(clearRoleFilter: true)
      : state = state.copyWith(roleFilter: role);

  /// User ko band ya bahaal karna.
  Future<String?> setActive(String userId, bool isActive) async {
    try {
      await _client
          .from('users')
          .update({'is_active': isActive}).eq('id', userId);

      // Local state turant update — poori list dobara fetch karne ki zaroorat nahi.
      state = state.copyWith(
        users: state.users
            .map((u) => u.user.id == userId
                ? PlatformUser(
                    user: u.user.copyWith(isActive: isActive),
                    businessName: u.businessName,
                  )
                : u)
            .toList(),
      );
      return null;
    } catch (e) {
      return e.toString();
    }
  }
}

final platformUsersProvider =
    StateNotifierProvider<PlatformUsersNotifier, PlatformUsersState>(
        (ref) => PlatformUsersNotifier());
