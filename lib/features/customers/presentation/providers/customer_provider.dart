// lib/features/customers/presentation/providers/customer_provider.dart

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../domain/entities/customer_entity.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../auth/presentation/providers/auth_provider.dart';

class CustomerState {
  final List<CustomerEntity> customers;
  final bool isLoading;
  final String? error;
  final String searchQuery;

  const CustomerState({
    this.customers = const [],
    this.isLoading = false,
    this.error,
    this.searchQuery = '',
  });

  CustomerState copyWith({
    List<CustomerEntity>? customers,
    bool? isLoading,
    String? error,
    String? searchQuery,
  }) {
    return CustomerState(
      customers: customers ?? this.customers,
      isLoading: isLoading ?? this.isLoading,
      error: error,
      searchQuery: searchQuery ?? this.searchQuery,
    );
  }

  List<CustomerEntity> get filtered {
    if (searchQuery.isEmpty) return customers;
    final q = searchQuery.toLowerCase();
    return customers.where((c) {
      return c.name.toLowerCase().contains(q) ||
          (c.phone?.contains(q) ?? false) ||
          (c.email?.toLowerCase().contains(q) ?? false);
    }).toList();
  }
}

class CustomerNotifier extends StateNotifier<CustomerState> {
  final SupabaseClient _client;
  final Ref _ref;

  CustomerNotifier(this._client, this._ref) : super(const CustomerState()) {
    fetchCustomers();
  }

  String get _businessId => _ref.read(currentBusinessIdProvider);

  // ── Fetch all customers from Supabase ───────────────────────────────────
  Future<void> fetchCustomers() async {
    state = state.copyWith(isLoading: true);
    try {
      final data = await _client
          .from('customers')
          .select()
          .eq('business_id', _businessId)
          .order('created_at', ascending: false);

      final customers = (data as List).map((e) => _fromMap(e)).toList();
      state = state.copyWith(customers: customers, isLoading: false);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  void setSearch(String query) {
    state = state.copyWith(searchQuery: query);
  }

  Future<CustomerEntity?> addCustomer({
    required String name,
    required String phone,
    String? whatsapp,
    String? email,
    String? password,
    String? address,
    String? googleMapsLocation,
    String? avatarUrl,
    String? notes,
    List<String>? preferredServices,
    String? referralCode,
  }) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      String? authUserId;
      
      // Auto-generate credentials based on phone if not provided
      final cleanPhone = phone.replaceAll(RegExp(r'[^0-9]'), '');
      
      // Spec: Username = phone or LDY-<4 digit>. Let's use LDY-<4 digit> if phone is short, otherwise phone.
      final actualUsername = cleanPhone.length > 4 ? cleanPhone : 'LDY-${(1000 + DateTime.now().millisecond % 9000)}';
      
      // Spec: password = random 6 chars
      final actualPassword = password != null && password.isNotEmpty 
          ? password 
          : (100000 + DateTime.now().microsecond % 900000).toString(); // 6 digits

      final actualEmail = email != null && email.isNotEmpty ? email : '$actualUsername@laundrypro.app';

      if (actualEmail.isNotEmpty && actualPassword.isNotEmpty) {
        // Use an isolated client so it doesn't log the owner out
        final tempClient = SupabaseClient(
          AppConstants.supabaseUrl,
          AppConstants.supabaseAnonKey,
          authOptions: const AuthClientOptions(
            autoRefreshToken: false,
            authFlowType: AuthFlowType.implicit,
          ),
        );
        
        final res = await tempClient.auth.signUp(email: actualEmail, password: actualPassword);
        if (res.user != null) {
          authUserId = res.user!.id;
          
          await _client.from('users').insert({
            'auth_uid': authUserId,
            'email': actualEmail,
            'name': name,
            'role': 'customer',
            'phone': phone,
            'business_id': _businessId,
            'created_at': DateTime.now().toIso8601String(),
          });
        }
      }

      final insertData = {
        'business_id': _businessId,
        'default_branch_id': _ref.read(currentBranchIdProvider),
        'name': name,
        'phone': phone,
        'whatsapp': whatsapp ?? phone,
        'email': actualEmail,
        'username': actualUsername,
        // password_hash is managed by auth.users, but we can store it here too if needed. We'll skip for now.
        'address': address,
        'google_maps_location': googleMapsLocation,
        'avatar_url': avatarUrl,
        'notes': notes,
        'preferred_services': preferredServices ?? [],
        'referral_code': referralCode,
        'loyalty_points': 0,
        'membership_tier': 'silver',
        'total_spending': 0,
        'outstanding_balance': 0,
        'total_orders': 0,
        'source': 'counter',
        'created_at': DateTime.now().toIso8601String(),
      };
      
      if (authUserId != null) {
        insertData['auth_uid'] = authUserId;
      }

      final inserted = await _client.from('customers').insert(insertData).select().single();

      var customer = _fromMap(inserted);
      // Attach the tempPassword for WhatsApp messaging
      customer = customer.copyWith(tempPassword: actualPassword);

      state = state.copyWith(
        customers: [customer, ...state.customers],
        isLoading: false,
      );
      return customer;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
      return null;
    }
  }

  Future<bool> updateCustomer(CustomerEntity customer) async {
    state = state.copyWith(isLoading: true);
    try {
      await _client.from('customers').update({
        'name': customer.name,
        'phone': customer.phone,
        'whatsapp': customer.whatsapp,
        'email': customer.email,
        'address': customer.address,
        'notes': customer.notes,
        'loyalty_points': customer.loyaltyPoints,
        'membership_tier': customer.membershipTier.label.toLowerCase(),
        'outstanding_balance': customer.outstandingBalance,
      }).eq('id', customer.id);

      final updated = state.customers
          .map((c) => c.id == customer.id ? customer : c)
          .toList();
      state = state.copyWith(customers: updated, isLoading: false);
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
      return false;
    }
  }

  Future<bool> deleteCustomer(String id) async {
    state = state.copyWith(isLoading: true);
    try {
      await _client.from('customers').delete().eq('id', id);
      state = state.copyWith(
        customers: state.customers.where((c) => c.id != id).toList(),
        isLoading: false,
      );
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
      return false;
    }
  }

  CustomerEntity? getById(String id) {
    try {
      return state.customers.firstWhere((c) => c.id == id);
    } catch (_) {
      return null;
    }
  }

  // ── Map Supabase row → CustomerEntity ───────────────────────────────────
  CustomerEntity _fromMap(Map<String, dynamic> data) {
    return CustomerEntity(
      id: data['id'].toString(),
      businessId: data['business_id']?.toString() ?? '',
      name: data['name'] ?? '',
      phone: data['phone'],
      whatsapp: data['whatsapp'],
      email: data['email'],
      address: data['address'],
      googleMapsLocation: data['google_maps_location'],
      defaultBranchId: data['default_branch_id']?.toString(),
      currentLatitude: (data['current_latitude'] as num?)?.toDouble(),
      currentLongitude: (data['current_longitude'] as num?)?.toDouble(),
      avatarUrl: data['avatar_url'],
      notes: data['notes'],
      preferredServices: List<String>.from(data['preferred_services'] ?? []),
      loyaltyPoints: data['loyalty_points'] ?? 0,
      membershipTier: MembershipTierExt.fromString(data['membership_tier'] ?? 'silver'),
      totalSpending: (data['total_spending'] ?? 0).toDouble(),
      outstandingBalance: (data['outstanding_balance'] ?? 0).toDouble(),
      referralCode: data['referral_code'],
      totalOrders: data['total_orders'] ?? 0,
      lastOrderDate: data['last_order_date'] != null
          ? DateTime.parse(data['last_order_date'])
          : null,
      createdAt: data['created_at'] != null
          ? DateTime.parse(data['created_at'])
          : DateTime.now(),
    );
  }
}

final customerProvider =
    StateNotifierProvider<CustomerNotifier, CustomerState>((ref) {
  return CustomerNotifier(Supabase.instance.client, ref);
});

final selectedCustomerProvider = StateProvider<CustomerEntity?>((ref) => null);
