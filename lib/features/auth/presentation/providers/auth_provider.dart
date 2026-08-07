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

  AuthNotifier(this._client, this._ref) : super(const AsyncValue.data(null));

  /// App start pe call hota hai (dekhein [appStartupProvider]).
  ///
  /// Supabase session ko disk se restore kar ke `users` row load karta hai.
  /// Pehle ye constructor mein tha, magar notifier lazy banta hai — splash
  /// screen tak notifier exist hi nahi karta tha, is liye logged-in user bhi
  /// har launch pe login screen pe chala jata tha.
  Future<void> restoreSession() async {
    final session = _client.auth.currentSession;
    if (session == null) {
      state = const AsyncValue.data(null);
      return;
    }
    await _loadUserProfile(session.user.id);
  }

  /// Business suspend hai ya nahi.
  ///
  /// Shak ki soorat mein `false` — yaani andar aane dete hain. Login ko rokna
  /// sirf tab durust hai jab hum yaqeen se jaanein ke business band hai.
  Future<bool> _isBusinessSuspended(String? businessId) async {
    if (businessId == null || businessId.isEmpty) return false;

    try {
      final row = await _client
          .from('businesses')
          .select('is_active')
          .eq('id', businessId)
          .maybeSingle();

      return row != null && row['is_active'] == false;
    } catch (_) {
      // RLS, network, ya missing column — kuch bhi ho, login band nahi karna.
      return false;
    }
  }

  Future<void> _loadUserProfile(String authUid) async {
    try {
      // Business ka status alag query se aata hai. Pehle ye `businesses(...)`
      // embed tha — agar embed kisi wajah se fail hota (RLS, missing FK) to
      // poori profile query hi fail ho jati aur login toot jata. Business
      // check itna ahem nahi ke login ko le doobe.
      final data = await _client
          .from('users')
          .select()
          .eq('auth_uid', authUid)
          .maybeSingle();

      if (data == null) {
        // Auth session to hai magar `users` mein is auth_uid ki row nahi.
        state = AsyncValue.error(
          'Aap ka login to ho gaya magar profile nahi mili. '
          'Admin se kahein ke aap ka account users table mein jorha jaye.',
          StackTrace.current,
        );
        _ref.read(currentUserProvider.notifier).state = null;
        return;
      }

      // Band kiya hua user — ya jis ka poora business suspend hai — andar
      // nahi aa sakta.
      //
      // Sirf SARIH `false` par rokte hain. Pehle `!= true` tha, jis ka matlab
      // tha ke null, ghair-mojood column, ya query ka na chalna bhi logout
      // kar deta — yaani ek ghair-mutawaqqa data shape sab ko app se bahar
      // kar deti thi.
      final userBlocked = data['is_active'] == false;
      final businessBlocked =
          await _isBusinessSuspended(data['business_id']?.toString());

      if (userBlocked || businessBlocked) {
        await _client.auth.signOut();
        _ref.read(currentUserProvider.notifier).state = null;
        state = AsyncValue.error(
          userBlocked
              ? 'Aap ka account band kar diya gaya hai. Apne manager se rabta karein.'
              : 'Ye business filhal suspended hai. Support se rabta karein.',
          StackTrace.current,
        );
        return;
      }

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
      _ref.read(currentUserProvider.notifier).state = null;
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
        // Business owner sign up karta hai to us ka apna business banta hai.
        // Baaki roles default business se attach hote hain (staff owner ke
        // through banta hai, customer is brand ka customer hota hai).
        String businessId = AppConstants.defaultBusinessId;
        
        // For a single-brand app, we use defaultBusinessId for everyone.
        // If you ever want multi-tenant SaaS, you would create a business here.
        if (role == AppConstants.roleBusinessOwner) {
          // Check if default business exists, if not, create it
          try {
            await _client.from('businesses').insert({
              'id': businessId,
              'name': name,
              'email': email,
              'phone': phone,
            });
          } catch (_) {
            // Already exists
          }
        }

        final existingUser = await _client.from('users').select().eq('auth_uid', response.user!.id).maybeSingle();
        
        if (existingUser != null) {
          await _client.from('users').update({
            'name': name,
            'role': role,
            'phone': phone,
            'business_id': businessId,
            'is_active': true,
          }).eq('auth_uid', response.user!.id);
        } else {
          await _client.from('users').insert({
            'auth_uid': response.user!.id,
            'email': email,
            'name': name,
            'role': role,
            'phone': phone,
            'business_id': businessId,
            'is_active': true,
            'created_at': DateTime.now().toIso8601String(),
          });
        }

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
              'business_id': businessId,
              'auth_uid': response.user!.id,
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

// ─── App startup ────────────────────────────────────────────────────────────

/// Splash screen is ka intezar karti hai. Jab tak ye complete nahi hota,
/// hum nahi jaante ke user logged-in hai ya nahi.
final appStartupProvider = FutureProvider<void>((ref) async {
  await ref.read(authNotifierProvider.notifier).restoreSession();
});

// ─── Tenant scope (multi-branch / multi-business) ───────────────────────────

/// Logged-in user ka business. Har DB query is se filter honi chahiye.
final currentBusinessIdProvider = Provider<String>((ref) {
  return ref.watch(currentUserProvider)?.businessId ??
      AppConstants.defaultBusinessId;
});

/// Logged-in user ka branch. Owner/Admin ke liye null ho sakta hai —
/// un ke liye [scopedBranchIdProvider] use karein.
final currentBranchIdProvider = Provider<String?>((ref) {
  return ref.watch(currentUserProvider)?.branchId;
});

/// Owner aur Super Admin saare branches dekh sakte hain, is liye un ke liye
/// null (= koi branch filter nahi). Baaki sab sirf apna branch dekhte hain.
final scopedBranchIdProvider = Provider<String?>((ref) {
  final user = ref.watch(currentUserProvider);
  if (user == null) return null;
  switch (user.role) {
    case UserRole.superAdmin:
    case UserRole.businessOwner:
      return null; // sab branches
    default:
      return user.branchId;
  }
});
