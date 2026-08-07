import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../orders/domain/entities/order_entity.dart';
import '../../domain/entities/customer_entity.dart';

/// Logged-in customer ki apni profile.
///
/// `auth_uid` se aati hai — pehle phone/email ko client par match kiya jata
/// tha, jo naam badalne ya doosre customer ka wohi phone hone par tootta tha.
final myCustomerProfileProvider =
    FutureProvider<CustomerEntity?>((ref) async {
  final user = ref.watch(currentUserProvider);
  if (user == null) return null;

  final data = await Supabase.instance.client
      .from('customers')
      .select()
      .eq('auth_uid', Supabase.instance.client.auth.currentUser?.id ?? '')
      .maybeSingle();

  if (data == null) return null;
  return _customerFromMap(data);
});

CustomerEntity _customerFromMap(Map<String, dynamic> data) {
  return CustomerEntity(
    id: data['id'].toString(),
    businessId: data['business_id']?.toString() ?? '',
    defaultBranchId: data['default_branch_id']?.toString(),
    name: data['name'] ?? '',
    phone: data['phone'],
    whatsapp: data['whatsapp'],
    email: data['email'],
    address: data['address'],
    googleMapsLocation: data['google_maps_location'],
    currentLatitude: (data['current_latitude'] as num?)?.toDouble(),
    currentLongitude: (data['current_longitude'] as num?)?.toDouble(),
    avatarUrl: data['avatar_url'],
    notes: data['notes'],
    preferredServices: List<String>.from(data['preferred_services'] ?? const []),
    loyaltyPoints: data['loyalty_points'] ?? 0,
    membershipTier:
        MembershipTierExt.fromString(data['membership_tier'] ?? 'silver'),
    totalSpending: (data['total_spending'] as num?)?.toDouble() ?? 0,
    outstandingBalance:
        (data['outstanding_balance'] as num?)?.toDouble() ?? 0,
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

// ─── Orders ─────────────────────────────────────────────────────────────────

/// Customer ke apne orders — server se filter ho kar aate hain.
///
/// Pehle poori business ki orders list utha kar client par phone se chhanti
/// jati thi. Ab query khud `customer_id` se mehdood hai (aur RLS bhi wahi
/// karti hai), is liye doosre customers ka data phone tak pohanchta hi nahi.
class MyOrdersNotifier extends StateNotifier<AsyncValue<List<OrderEntity>>> {
  MyOrdersNotifier(this._ref) : super(const AsyncValue.loading()) {
    fetch();
  }

  final Ref _ref;

  SupabaseClient get _client => Supabase.instance.client;

  Future<void> fetch() async {
    try {
      final customer = await _ref.read(myCustomerProfileProvider.future);

      if (customer == null) {
        state = const AsyncValue.data([]);
        return;
      }

      final data = await _client
          .from('orders')
          .select('*, order_garments(*), order_payments(*)')
          .eq('customer_id', customer.id)
          .order('created_at', ascending: false)
          .limit(100);

      state = AsyncValue.data(
        (data as List)
            .map((e) => _orderFromMap(e as Map<String, dynamic>))
            .toList(),
      );
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  OrderEntity? getById(String id) {
    return state.valueOrNull?.where((o) => o.id == id).firstOrNull;
  }
}

final myOrdersProvider =
    StateNotifierProvider<MyOrdersNotifier, AsyncValue<List<OrderEntity>>>(
        MyOrdersNotifier.new);

/// Jo orders abhi chal rahe hain — dashboard ka tracking card inhi se banta hai.
final myActiveOrdersProvider = Provider<List<OrderEntity>>((ref) {
  final orders = ref.watch(myOrdersProvider).valueOrNull ?? const [];
  return orders
      .where((o) =>
          o.status != OrderStatus.delivered &&
          o.status != OrderStatus.cancelled)
      .toList();
});

final myPastOrdersProvider = Provider<List<OrderEntity>>((ref) {
  final orders = ref.watch(myOrdersProvider).valueOrNull ?? const [];
  return orders
      .where((o) =>
          o.status == OrderStatus.delivered ||
          o.status == OrderStatus.cancelled)
      .toList();
});

/// Ek order ki live tracking — status badalte hi screen khud update hoti hai.
final orderTrackingProvider =
    StreamProvider.family<OrderEntity?, String>((ref, orderId) {
  return Supabase.instance.client
      .from('orders')
      .stream(primaryKey: ['id'])
      .eq('id', orderId)
      .map((rows) => rows.isEmpty ? null : _orderFromMap(rows.first));
});

/// Order ke garments alag se — stream `select` ke saath nested rows nahi deta.
final orderItemsProvider =
    FutureProvider.family<List<GarmentItem>, String>((ref, orderId) async {
  final data = await Supabase.instance.client
      .from('order_garments')
      .select()
      .eq('order_id', orderId);

  return (data as List)
      .map((g) => GarmentItem(
            id: g['id'].toString(),
            category: g['category'] ?? '',
            serviceType: g['service_type'] ?? '',
            quantity: g['quantity'] ?? 1,
            unitPrice: (g['unit_price'] as num?)?.toDouble() ?? 0,
            totalPrice: (g['total_price'] as num?)?.toDouble() ?? 0,
            beforePhotoUrl: g['before_photo_url'],
            afterPhotoUrl: g['after_photo_url'],
            damageNotes: g['damage_notes'],
            hasDamage: g['has_damage'] ?? false,
          ))
      .toList();
});

// ─── Actions ────────────────────────────────────────────────────────────────

class CustomerOrderActions {
  const CustomerOrderActions(this._ref);

  final Ref _ref;

  SupabaseClient get _client => Supabase.instance.client;

  /// Online order — qeemat server par ginti jati hai, is liye RPC.
  ///
  /// Kamyabi pe order id, warna error message.
  Future<({String? orderId, String? error})> placeOrder({
    required String branchId,
    required String serviceType,
    required List<Map<String, dynamic>> items,
    required DateTime pickupDate,
    required String pickupSlot,
    DateTime? deliveryDate,
    String? address,
    String? notes,
  }) async {
    if (items.isEmpty) {
      return (orderId: null, error: 'Kam se kam ek item chunein');
    }

    try {
      final result = await _client.rpc('place_online_order', params: {
        'p_branch_id': branchId,
        'p_service_type': serviceType,
        'p_items': items,
        'p_pickup_date': pickupDate.toIso8601String(),
        'p_pickup_slot': pickupSlot,
        'p_delivery_date': deliveryDate?.toIso8601String(),
        'p_address': address,
        'p_notes': notes,
      });

      await _ref.read(myOrdersProvider.notifier).fetch();
      return (orderId: result?.toString(), error: null);
    } on PostgrestException catch (e) {
      return (orderId: null, error: e.message);
    } catch (e) {
      return (orderId: null, error: e.toString());
    }
  }

  /// Rating sirf apne delivered order pe lag sakti hai (DB check karta hai).
  Future<String?> rateOrder({
    required String orderId,
    required int rating,
    String? review,
  }) async {
    try {
      final ok = await _client.rpc('rate_order', params: {
        'p_order_id': orderId,
        'p_rating': rating,
        'p_review': review,
      });

      if (ok != true) {
        return 'Rating save nahi hui — order delivered hona zaroori hai';
      }

      await _ref.read(myOrdersProvider.notifier).fetch();
      return null;
    } on PostgrestException catch (e) {
      return e.message;
    } catch (e) {
      return e.toString();
    }
  }
}

final customerOrderActionsProvider =
    Provider<CustomerOrderActions>(CustomerOrderActions.new);

// ─── Mapping ────────────────────────────────────────────────────────────────

OrderEntity _orderFromMap(Map<String, dynamic> data) {
  double num_(dynamic v) => (v as num?)?.toDouble() ?? 0;

  final garments = (data['order_garments'] as List? ?? []).map((g) {
    return GarmentItem(
      id: g['id'].toString(),
      category: g['category'] ?? '',
      serviceType: g['service_type'] ?? '',
      quantity: g['quantity'] ?? 1,
      unitPrice: num_(g['unit_price']),
      totalPrice: num_(g['total_price']),
      beforePhotoUrl: g['before_photo_url'],
      afterPhotoUrl: g['after_photo_url'],
      damageNotes: g['damage_notes'],
      hasDamage: g['has_damage'] ?? false,
    );
  }).toList();

  final payments = (data['order_payments'] as List? ?? []).map((p) {
    return PaymentRecord(
      id: p['id'].toString(),
      method: p['method'] ?? '',
      amount: num_(p['amount']),
      paidAt: p['paid_at'] != null
          ? DateTime.parse(p['paid_at'])
          : DateTime.now(),
      reference: p['reference'],
    );
  }).toList();

  return OrderEntity(
    id: data['id'].toString(),
    orderNumber: data['order_number'] ?? '',
    businessId: data['business_id']?.toString() ?? '',
    branchId: data['branch_id']?.toString(),
    customerId: data['customer_id']?.toString(),
    customerName: data['customer_name'],
    customerPhone: data['customer_phone'],
    status: OrderStatus.fromKey(data['status'] ?? 'pending'),
    priority: _priority(data['priority']),
    serviceType: data['service_type'],
    garments: garments,
    payments: payments,
    subtotal: num_(data['subtotal']),
    discount: num_(data['discount']),
    manualDiscount: num_(data['manual_discount']),
    couponDiscount: num_(data['coupon_discount']),
    membershipDiscount: num_(data['membership_discount']),
    tax: num_(data['tax']),
    taxPercent: num_(data['tax_percent']),
    totalAmount: num_(data['total_amount']),
    paidAmount: num_(data['paid_amount']),
    outstandingAmount: num_(data['outstanding_amount']),
    couponCode: data['coupon_code'],
    notes: data['notes'],
    qrCode: data['qr_code'],
    barcodeData: data['barcode_data'],
    pickupDate: data['pickup_date'] != null
        ? DateTime.parse(data['pickup_date'])
        : null,
    deliveryDate: data['delivery_date'] != null
        ? DateTime.parse(data['delivery_date'])
        : null,
    deliveryTime: data['delivery_time'],
    assignedStaffName: data['assigned_staff_name'],
    statusHistory:
        List<Map<String, dynamic>>.from(data['status_history'] ?? const []),
    customerRating: data['customer_rating'],
    customerReview: data['customer_review'],
    isOnlineOrder: data['is_online_order'] ?? false,
    pickupAddress: data['pickup_address'],
    pickupSlot: data['pickup_slot'],
    createdAt: data['created_at'] != null
        ? DateTime.parse(data['created_at'])
        : DateTime.now(),
    updatedAt: data['updated_at'] != null
        ? DateTime.parse(data['updated_at'])
        : DateTime.now(),
  );
}

OrderPriority _priority(String? value) {
  switch (value) {
    case 'express':
      return OrderPriority.express;
    case 'urgent':
      return OrderPriority.urgent;
    default:
      return OrderPriority.normal;
  }
}
