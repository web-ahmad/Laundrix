// lib/features/auth/presentation/providers/auth_provider.dart

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../domain/entities/user_entity.dart';
import '../../../../core/constants/app_constants.dart';

// Supabase client provider
final supabaseClientProvider = Provider<SupabaseClient>((ref) {
  return Supabase.instance.client;
});

// Current auth session (stream)
final authStateProvider = StreamProvider<Session?>((ref) {
  final client = ref.watch(supabaseClientProvider);
  return client.auth.onAuthStateChange.map((event) => event.session);
});

// Current user entity
final currentUserProvider = StateProvider<UserEntity?>((ref) => null);

// Auth notifier
class AuthNotifier extends StateNotifier<AsyncValue<UserEntity?>> {
  final SupabaseClient _client;
  final Ref _ref;

  AuthNotifier(this._client, this._ref) : super(const AsyncValue.data(null)) {
    _init();
  }

  Future<void> _init() async {
    final session = _client.auth.currentSession;
    if (session != null) {
      await _loadUserProfile(session.user.id);
    }
  }

  Future<void> _loadUserProfile(String authUid) async {
    try {
      final data = await _client
          .from('users')
          .select()
          .eq('auth_uid', authUid)
          .single();

      final user = UserEntity(
        id: data['id'],
        email: data['email'],
        name: data['name'],
        phone: data['phone'],
        avatarUrl: data['avatar_url'],
        role: UserRoleExtension.fromKey(data['role']),
        businessId: data['business_id'],
        branchId: data['branch_id'],
        isActive: data['is_active'] ?? true,
        createdAt: DateTime.parse(data['created_at']),
      );

      state = AsyncValue.data(user);
      _ref.read(currentUserProvider.notifier).state = user;
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  // ── REAL Supabase Login ──────────────────────────────────────────────────
  Future<bool> signInWithEmailPassword({
    required String email,
    required String password,
  }) async {
    try {
      state = const AsyncValue.loading();

      final response = await _client.auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );

      if (response.user != null) {
        await _loadUserProfile(response.user!.id);
        return true;
      }

      state = const AsyncValue.data(null);
      return false;
    } on AuthException catch (e, st) {
      state = AsyncValue.error(e.message, st);
      return false;
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      return false;
    }
  }

  // ── Owner/Business Sign Up ───────────────────────────────────────────────
  Future<String?> signUpWithEmailPassword({
    required String email,
    required String password,
    required String name,
    required String role,
    String? phone,
  }) async {
    try {
      state = const AsyncValue.loading();
      final response = await _client.auth.signUp(
        email: email,
        password: password,
        data: {
          'name': name,
          'role': role,
          'phone': phone,
        },
      );
      if (response.user != null) {
        await _client.from('users').insert({
          'auth_uid': response.user!.id,
          'email': email,
          'name': name,
          'role': role,
          'phone': phone,
          'is_active': true,
          'created_at': DateTime.now().toIso8601String(),
        });
        
        if (role == 'customer') {
          // Check if customer exists (from shop POS) by phone or email
          dynamic existingCustomer;
          try {
            if (phone != null && phone.isNotEmpty) {
              final res = await _client.from('customers').select().eq('phone', phone).maybeSingle();
              existingCustomer = res;
            }
            if (existingCustomer == null && email.isNotEmpty) {
              final res = await _client.from('customers').select().eq('email', email).maybeSingle();
              existingCustomer = res;
            }
          } catch (e) {
            // Ignore error if not found
          }

          if (existingCustomer != null) {
            // Link: just update email if it was missing
            await _client.from('customers').update({
              'email': email,
            }).eq('id', existingCustomer['id']);
          } else {
            // Create a brand new customer record
            await _client.from('customers').insert({
              'business_id': 'biz_1',
              'name': name,
              'phone': phone,
              'email': email,
              'membership_tier': 'silver',
              'loyalty_points': 0,
              'total_spending': 0,
              'outstanding_balance': 0,
              'total_orders': 0,
              'created_at': DateTime.now().toIso8601String(),
            });
          }
        }

        await _loadUserProfile(response.user!.id);
        return null; // success
      }
      state = const AsyncValue.data(null);
      return 'Signup failed: Unknown error';
    } on AuthException catch (e) {
      state = AsyncValue.error(e.message, StackTrace.current);
      return e.message;
    } on PostgrestException catch (e) {
      state = AsyncValue.error(e.message, StackTrace.current);
      return 'Database Error: ${e.message} (Did you run the SQL setup?)';
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      return e.toString();
    }
  }

  Future<bool> updateProfile({String? name, String? phone}) async {
    final currentUser = _ref.read(currentUserProvider);
    if (currentUser == null) return false;

    try {
      final updates = <String, dynamic>{};
      if (name != null) updates['name'] = name;
      if (phone != null) updates['phone'] = phone;

      if (updates.isEmpty) return true;

      await _client.from('users').update(updates).eq('id', currentUser.id);
      
      // Update local state
      final updatedUser = currentUser.copyWith(
        name: name ?? currentUser.name,
        phone: phone ?? currentUser.phone,
      );
      
      state = AsyncValue.data(updatedUser);
      _ref.read(currentUserProvider.notifier).state = updatedUser;
      return true;
    } catch (e) {
      return false;
    }
  }

  Future<void> signOut() async {
    await _client.auth.signOut();
    state = const AsyncValue.data(null);
    _ref.read(currentUserProvider.notifier).state = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(AppConstants.kUserRole);
  }

  Future<bool> sendPasswordReset(String email) async {
    try {
      await _client.auth.resetPasswordForEmail(email);
      return true;
    } catch (_) {
      return false;
    }
  }
}

final authNotifierProvider =
    StateNotifierProvider<AuthNotifier, AsyncValue<UserEntity?>>((ref) {
  final client = ref.watch(supabaseClientProvider);
  return AuthNotifier(client, ref);
});

// Selected role during onboarding/login
final selectedRoleProvider = StateProvider<UserRole>((ref) => UserRole.reception);
