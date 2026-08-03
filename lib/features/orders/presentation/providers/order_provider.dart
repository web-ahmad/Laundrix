// lib/features/orders/presentation/providers/order_provider.dart

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../businesses/domain/entities/business_entity.dart';
import '../../../businesses/presentation/providers/business_provider.dart';
import '../../../settings/domain/entities/coupon_entity.dart';
import '../../../settings/presentation/providers/coupon_provider.dart';
import '../../../orders/domain/entities/order_entity.dart';
import '../../../customers/domain/entities/customer_entity.dart';

// ─── Cart State (used during order creation) ─────────────────────────────────

class CartItem {
  final String id;
  final String category;
  final String serviceType;
  int quantity;
  double unitPrice;
  String? beforePhotoPath;
  String? damageNotes;
  bool hasDamage;

  CartItem({
    required this.id,
    required this.category,
    required this.serviceType,
    this.quantity = 1,
    required this.unitPrice,
    this.beforePhotoPath,
    this.damageNotes,
    this.hasDamage = false,
  });

  double get totalPrice => unitPrice * quantity;

  CartItem copyWith({
    String? id,
    String? category,
    String? serviceType,
    int? quantity,
    double? unitPrice,
    String? beforePhotoPath,
    String? damageNotes,
    bool? hasDamage,
  }) {
    return CartItem(
      id: id ?? this.id,
      category: category ?? this.category,
      serviceType: serviceType ?? this.serviceType,
      quantity: quantity ?? this.quantity,
      unitPrice: unitPrice ?? this.unitPrice,
      beforePhotoPath: beforePhotoPath ?? this.beforePhotoPath,
      damageNotes: damageNotes ?? this.damageNotes,
      hasDamage: hasDamage ?? this.hasDamage,
    );
  }
}

/// Ek payment line. Split payment ka matlab hai ek order pe kai lines —
/// "Rs. 500 cash + Rs. 300 JazzCash".
class CartPayment {
  final String method;
  final double amount;
  final String? reference;

  const CartPayment({
    required this.method,
    required this.amount,
    this.reference,
  });
}

class CartState {
  final List<CartItem> items;
  final CustomerEntity? customer;
  final OrderPriority priority;
  final String? serviceType;
  final DateTime? deliveryDate;
  final String? deliveryTime;

  /// Cashier ne haath se jo discount dala.
  final double manualDiscount;

  /// Applied coupon (agar koi ho).
  final CouponEntity? coupon;
  final double couponDiscount;

  /// Customer ke membership tier ka discount %.
  final double membershipPercent;

  /// Business settings se aane wala tax %.
  final double taxPercent;

  final String? notes;
  final String? paymentMethod;
  final List<CartPayment> payments;
  final String? assignedStaffId;
  final String? assignedStaffName;

  const CartState({
    this.items = const [],
    this.customer,
    this.priority = OrderPriority.normal,
    this.serviceType,
    this.deliveryDate,
    this.deliveryTime,
    this.manualDiscount = 0,
    this.coupon,
    this.couponDiscount = 0,
    this.membershipPercent = 0,
    this.taxPercent = 0,
    this.notes,
    this.paymentMethod,
    this.payments = const [],
    this.assignedStaffId,
    this.assignedStaffName,
  });

  int get totalItems => items.fold(0, (sum, i) => sum + i.quantity);

  double get subtotal => items.fold(0, (sum, item) => sum + item.totalPrice);

  /// Membership discount subtotal pe lagta hai (coupon se pehle).
  double get membershipDiscount =>
      (subtotal * (membershipPercent / 100)).clamp(0, subtotal).toDouble();

  /// Kul discount — manual + membership + coupon, subtotal se zyada nahi.
  double get discount =>
      (manualDiscount + membershipDiscount + couponDiscount)
          .clamp(0, subtotal)
          .toDouble();

  /// Discount ke baad ki raqam, tax se pehle.
  double get taxableAmount => (subtotal - discount).clamp(0, double.infinity).toDouble();

  double get taxAmount => taxableAmount * (taxPercent / 100);

  double get totalAmount => taxableAmount + taxAmount;

  double get amountPaid =>
      payments.fold(0.0, (sum, p) => sum + p.amount);

  /// Jo abhi baqi hai. Zyada paid hone pe 0 (change return hota hai).
  double get outstandingAmount =>
      (totalAmount - amountPaid).clamp(0, double.infinity).toDouble();

  /// Customer ko wapas karne wale paise.
  double get changeDue =>
      (amountPaid - totalAmount).clamp(0, double.infinity).toDouble();

  bool get isSplitPayment => payments.length > 1;

  CartState copyWith({
    List<CartItem>? items,
    CustomerEntity? customer,
    bool clearCustomer = false,
    OrderPriority? priority,
    String? serviceType,
    DateTime? deliveryDate,
    String? deliveryTime,
    double? manualDiscount,
    CouponEntity? coupon,
    bool clearCoupon = false,
    double? couponDiscount,
    double? membershipPercent,
    double? taxPercent,
    String? notes,
    String? paymentMethod,
    List<CartPayment>? payments,
    String? assignedStaffId,
    String? assignedStaffName,
    bool clearAssignedStaff = false,
  }) {
    return CartState(
      items: items ?? this.items,
      customer: clearCustomer ? null : (customer ?? this.customer),
      priority: priority ?? this.priority,
      serviceType: serviceType ?? this.serviceType,
      deliveryDate: deliveryDate ?? this.deliveryDate,
      deliveryTime: deliveryTime ?? this.deliveryTime,
      manualDiscount: manualDiscount ?? this.manualDiscount,
      coupon: clearCoupon ? null : (coupon ?? this.coupon),
      couponDiscount: clearCoupon ? 0 : (couponDiscount ?? this.couponDiscount),
      membershipPercent: membershipPercent ?? this.membershipPercent,
      taxPercent: taxPercent ?? this.taxPercent,
      notes: notes ?? this.notes,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      payments: payments ?? this.payments,
      assignedStaffId: clearAssignedStaff ? null : (assignedStaffId ?? this.assignedStaffId),
      assignedStaffName: clearAssignedStaff ? null : (assignedStaffName ?? this.assignedStaffName),
    );
  }
}

class CartNotifier extends StateNotifier<CartState> {
  CartNotifier(this._ref) : super(const CartState()) {
    _applyBusinessSettings();
  }

  final Ref _ref;

  BusinessEntity get _business => _ref.read(businessSettingsProvider);

  /// Tax % business settings se aata hai — har naye cart pe refresh.
  void _applyBusinessSettings() {
    state = state.copyWith(taxPercent: _business.taxPercent);
  }

  void setCustomer(CustomerEntity? customer) {
    if (customer == null) {
      state = state.copyWith(clearCustomer: true, membershipPercent: 0);
      return;
    }

    // Membership discount customer chunte hi apply ho jata hai.
    state = state.copyWith(
      customer: customer,
      membershipPercent:
          _business.membershipDiscountPercent(customer.membershipTier),
      taxPercent: _business.taxPercent,
    );

    // Coupon ka minimum order membership discount ke baad badal sakta hai.
    _revalidateCoupon();
  }

  void clear() {
    state = const CartState();
    _applyBusinessSettings();
  }

  void addItem(CartItem item) {
    final idx = state.items.indexWhere(
        (i) => i.category == item.category && i.serviceType == item.serviceType);
    if (idx >= 0) {
      final updated = List<CartItem>.from(state.items);
      updated[idx] = updated[idx].copyWith(quantity: updated[idx].quantity + 1);
      state = state.copyWith(items: updated);
    } else {
      state = state.copyWith(items: [...state.items, item]);
    }
    _revalidateCoupon();
  }

  void removeItem(String id) {
    state = state.copyWith(
      items: state.items.where((i) => i.id != id).toList(),
    );
    _revalidateCoupon();
  }

  void updateItemQty(String id, int qty) {
    if (qty <= 0) { removeItem(id); return; }
    final updated = List<CartItem>.from(state.items);
    final idx = updated.indexWhere((i) => i.id == id);
    if (idx >= 0) {
      updated[idx] = updated[idx].copyWith(quantity: qty);
      state = state.copyWith(items: updated);
      _revalidateCoupon();
    }
  }

  void updateItemPhoto(String id, String photoPath) {
    final updated = List<CartItem>.from(state.items);
    final idx = updated.indexWhere((i) => i.id == id);
    if (idx >= 0) {
      updated[idx] = updated[idx].copyWith(beforePhotoPath: photoPath);
      state = state.copyWith(items: updated);
    }
  }

  void markDamage(String id, String notes) {
    final updated = List<CartItem>.from(state.items);
    final idx = updated.indexWhere((i) => i.id == id);
    if (idx >= 0) {
      updated[idx] = updated[idx].copyWith(hasDamage: true, damageNotes: notes);
      state = state.copyWith(items: updated);
    }
  }

  void clearDamage(String id) {
    final updated = List<CartItem>.from(state.items);
    final idx = updated.indexWhere((i) => i.id == id);
    if (idx >= 0) {
      updated[idx] = updated[idx].copyWith(hasDamage: false, damageNotes: '');
      state = state.copyWith(items: updated);
    }
  }

  void setPriority(OrderPriority p) => state = state.copyWith(priority: p);
  void setServiceType(String s) => state = state.copyWith(serviceType: s);
  void setDeliveryDate(DateTime d) => state = state.copyWith(deliveryDate: d);
  void setDeliveryTime(String t) => state = state.copyWith(deliveryTime: t);
  void setNotes(String n) => state = state.copyWith(notes: n);
  void setPaymentMethod(String m) => state = state.copyWith(paymentMethod: m);

  /// Cashier ka manual discount.
  void setDiscount(double a) {
    state = state.copyWith(manualDiscount: a.clamp(0, double.infinity).toDouble());
    _revalidateCoupon();
  }

  // ── Coupon ──────────────────────────────────────────────────────────────

  /// Coupon lagata hai. Kamyabi pe `null`, warna error message.
  Future<String?> applyCoupon(String code) async {
    final result =
        await _ref.read(couponRepositoryProvider).validate(code, state.subtotal);

    if (!result.isValid) return result.error;

    state = state.copyWith(
      coupon: result.coupon,
      couponDiscount: result.discount,
    );
    return null;
  }

  void removeCoupon() => state = state.copyWith(clearCoupon: true);

  /// Cart badalne pe coupon ka discount dobara nikalta hai — warna Rs. 5000
  /// ke order pe laga hua coupon Rs. 200 ke order pe bhi chipka reh jata.
  void _revalidateCoupon() {
    final coupon = state.coupon;
    if (coupon == null) return;

    if (coupon.validationError(state.subtotal) != null) {
      state = state.copyWith(clearCoupon: true);
      return;
    }
    state = state.copyWith(couponDiscount: coupon.discountFor(state.subtotal));
  }

  // ── Payments (single + split) ───────────────────────────────────────────

  /// Simple flow — ek method, ek raqam. Purani payment lines replace hoti hain.
  void setSinglePayment(String method, double amount) {
    if (amount <= 0) {
      state = state.copyWith(payments: const [], paymentMethod: method);
      return;
    }
    state = state.copyWith(
      paymentMethod: method,
      payments: [CartPayment(method: method, amount: amount)],
    );
  }

  /// Purane call sites ke liye — mojooda method pe raqam set karta hai.
  void setAmountPaid(double a) =>
      setSinglePayment(state.paymentMethod ?? 'Cash', a);

  /// Split payment — ek aur line add karta hai.
  void addPayment(String method, double amount, {String? reference}) {
    if (amount <= 0) return;
    state = state.copyWith(payments: [
      ...state.payments,
      CartPayment(method: method, amount: amount, reference: reference),
    ]);
  }

  void removePaymentAt(int index) {
    if (index < 0 || index >= state.payments.length) return;
    final updated = List<CartPayment>.from(state.payments)..removeAt(index);
    state = state.copyWith(payments: updated);
  }

  void clearPayments() => state = state.copyWith(payments: const []);


  void setAssignedStaff(String? id, String? name) {
    if (id == null) {
      state = state.copyWith(clearAssignedStaff: true);
    } else {
      state = state.copyWith(assignedStaffId: id, assignedStaffName: name);
    }
  }

  void clearCart() => clear();
}

final cartProvider = StateNotifierProvider<CartNotifier, CartState>((ref) {
  return CartNotifier(ref);
});

// ─── Orders list state ───────────────────────────────────────────────────────

class OrderListState {
  final List<OrderEntity> orders;
  final bool isLoading;
  final String? error;
  final String searchQuery;
  final String? statusFilter;

  const OrderListState({
    this.orders = const [],
    this.isLoading = false,
    this.error,
    this.searchQuery = '',
    this.statusFilter,
  });

  OrderListState copyWith({
    List<OrderEntity>? orders,
    bool? isLoading,
    String? error,
    String? searchQuery,
    String? statusFilter,
    bool clearStatusFilter = false,
  }) {
    return OrderListState(
      orders: orders ?? this.orders,
      isLoading: isLoading ?? this.isLoading,
      error: error ?? this.error,
      searchQuery: searchQuery ?? this.searchQuery,
      statusFilter: clearStatusFilter ? null : (statusFilter ?? this.statusFilter),
    );
  }

  List<OrderEntity> get filtered {
    var list = orders;
    if (statusFilter != null) {
      list = list.where((o) => o.status.key == statusFilter).toList();
    }
    if (searchQuery.isNotEmpty) {
      final q = searchQuery.toLowerCase();
      list = list.where((o) {
        return o.orderNumber.toLowerCase().contains(q) ||
            (o.customerName?.toLowerCase().contains(q) ?? false) ||
            (o.customerPhone?.contains(q) ?? false);
      }).toList();
    }
    return list;
  }
}

// ─── Order List Notifier (Supabase) ──────────────────────────────────────────

class OrderListNotifier extends StateNotifier<OrderListState> {
  final Ref _ref;

  OrderListNotifier(this._ref) : super(const OrderListState()) {
    fetchOrders();
  }

  SupabaseClient get _client => Supabase.instance.client;
  String get _businessId => _ref.read(currentBusinessIdProvider);

  /// Owner/Admin ke liye null (saare branches), staff ke liye apna branch.
  String? get _branchScope => _ref.read(scopedBranchIdProvider);

  // ── Fetch orders from Supabase ───────────────────────────────────────────
  Future<void> fetchOrders() async {
    state = state.copyWith(isLoading: true);
    try {
      var query = _client
          .from('orders')
          .select('*, order_garments(*), order_payments(*)')
          .eq('business_id', _businessId);

      final branch = _branchScope;
      if (branch != null) {
        query = query.eq('branch_id', branch);
      }

      final data = await query.order('created_at', ascending: false);

      final orders = (data as List).map((e) => _fromMap(e)).toList();
      state = state.copyWith(orders: orders, isLoading: false);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  void setSearch(String query) => state = state.copyWith(searchQuery: query);

  void setStatusFilter(String? status) {
    if (status == null) {
      state = state.copyWith(clearStatusFilter: true);
    } else {
      state = state.copyWith(statusFilter: status);
    }
  }

  Future<OrderEntity?> createOrder(CartState cart, {String? branchId}) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final now = DateTime.now();

      // Order kis branch ka hai:
      //   1. explicitly diya gaya branch (online order — customer ne chuna)
      //   2. customer ka default branch
      //   3. logged-in staff ka apna branch
      final resolvedBranchId = branchId ??
          cart.customer?.defaultBranchId ??
          _ref.read(currentBranchIdProvider);

      // 1. Insert order — order_number DB trigger generate karta hai
      //    (client-side counter har launch pe reset ho kar duplicate banata tha)
      final insertedOrder = await _client.from('orders').insert({
        'business_id': _businessId,
        'branch_id': resolvedBranchId,
        'customer_id': cart.customer?.id,
        'customer_name': cart.customer?.name,
        'customer_phone': cart.customer?.phone,
        'status': 'pending',
        'priority': cart.priority.name,
        'service_type': cart.serviceType ?? 'Laundry',
        'subtotal': cart.subtotal,
        'discount': cart.discount,
        'manual_discount': cart.manualDiscount,
        'coupon_discount': cart.couponDiscount,
        'membership_discount': cart.membershipDiscount,
        'coupon_code': cart.coupon?.code,
        'coupon_id': cart.coupon?.id,
        'tax': cart.taxAmount,
        'tax_percent': cart.taxPercent,
        'total_amount': cart.totalAmount,
        // paid_amount / outstanding_amount order_payments ke trigger se sync
        // hote hain; yahan initial value rakhte hain taake trigger se pehle
        // bhi row consistent rahe.
        'paid_amount': cart.amountPaid,
        'outstanding_amount': cart.outstandingAmount,
        'notes': cart.notes,
        'delivery_date': cart.deliveryDate?.toIso8601String(),
        'delivery_time': cart.deliveryTime,
        'qr_code': now.millisecondsSinceEpoch.toString(),
        'barcode_data': now.millisecondsSinceEpoch.toString().substring(0, 12),
        'status_history': [],
        'assigned_staff_id': cart.assignedStaffId,
        'assigned_staff_name': cart.assignedStaffName,
        'created_at': now.toIso8601String(),
        'updated_at': now.toIso8601String(),
      }).select().single();

      final orderId = insertedOrder['id'].toString();

      // 2. Insert garments
      if (cart.items.isNotEmpty) {
        final garmentRows = cart.items.map((item) => {
          'order_id': orderId,
          'category': item.category,
          'service_type': item.serviceType,
          'quantity': item.quantity,
          'unit_price': item.unitPrice,
          'total_price': item.totalPrice,
          'before_photo_url': item.beforePhotoPath,
          'damage_notes': item.damageNotes,
          'has_damage': item.hasDamage,
        }).toList();

        await _client.from('order_garments').insert(garmentRows);
      }

      // 3. Payments — split payment ki har line alag row.
      if (cart.payments.isNotEmpty) {
        await _client.from('order_payments').insert(
              cart.payments
                  .map((p) => {
                        'order_id': orderId,
                        'business_id': _businessId,
                        'branch_id': resolvedBranchId,
                        'method': p.method,
                        'amount': p.amount,
                        'reference': p.reference,
                        'received_by': _ref.read(currentUserProvider)?.id,
                      })
                  .toList(),
            );
      }

      // 4. Coupon redeem — DB mein atomic hai, is liye yahan sirf call.
      //    Nakaam hone pe order phir bhi bana rehta hai (discount already
      //    order pe likha ja chuka hai), sirf usage count nahi barhta.
      final coupon = cart.coupon;
      if (coupon != null) {
        await _ref.read(couponRepositoryProvider).redeem(
              couponId: coupon.id,
              orderId: orderId,
              customerId: cart.customer?.id,
              amount: cart.couponDiscount,
            );
      }

      await fetchOrders();
      return getById(orderId);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
      return null;
    }
  }

  Future<bool> assignOrder(String orderId, String? staffId, String? staffName) async {
    try {
      final now = DateTime.now();
      await _client.from('orders').update({
        'assigned_staff_id': staffId,
        'assigned_staff_name': staffName,
        'updated_at': now.toIso8601String(),
      }).eq('id', orderId);

      final updated = state.orders.map((o) {
        if (o.id == orderId) {
          return o.copyWith(
            assignedStaffId: staffId,
            assignedStaffName: staffName,
            updatedAt: now,
          );
        }
        return o;
      }).toList();
      state = state.copyWith(orders: updated);
      return true;
    } catch (e) {
      return false;
    }
  }

  Future<bool> updateStatus(String orderId, OrderStatus newStatus, {String? changedBy}) async {
    try {
      final now = DateTime.now();
      final order = state.orders.firstWhere((o) => o.id == orderId);
      final history = [
        ...order.statusHistory,
        {
          'status': newStatus.key, 
          'at': now.toIso8601String(),
          if (changedBy != null) 'by': changedBy,
        },
      ];

      // Auto Queue: Unassign staff if order moves to a completely new stage (e.g. washing -> ironing)
      // This allows the next department to pick it up.
      bool clearAssignment = false;
      if (newStatus == OrderStatus.drying || newStatus == OrderStatus.ironing || newStatus == OrderStatus.packing || newStatus == OrderStatus.ready) {
        clearAssignment = true;
      }

      final updateData = <String, dynamic>{
        'status': newStatus.key,
        'updated_at': now.toIso8601String(),
        'status_history': history,
      };

      if (clearAssignment) {
        updateData['assigned_staff_id'] = null;
        updateData['assigned_staff_name'] = null;
      }

      await _client.from('orders').update(updateData).eq('id', orderId);

      final updated = state.orders.map((o) {
        if (o.id == orderId) {
          return o.copyWith(
            status: newStatus, 
            updatedAt: now, 
            statusHistory: history,
            assignedStaffId: clearAssignment ? null : o.assignedStaffId,
            assignedStaffName: clearAssignment ? null : o.assignedStaffName,
          );
        }
        return o;
      }).toList();
      state = state.copyWith(orders: updated);
      return true;
    } catch (e) {
      return false;
    }
  }

  /// Scan kiya hua code — QR, barcode, ya order number — se order dhoondta hai.
  ///
  /// Pehle mojooda list mein dekhta hai (fauran nateeja), phir DB mein.
  Future<OrderEntity?> findByCode(String code) async {
    final trimmed = code.trim();
    if (trimmed.isEmpty) return null;

    for (final order in state.orders) {
      if (order.qrCode == trimmed ||
          order.barcodeData == trimmed ||
          order.orderNumber.toLowerCase() == trimmed.toLowerCase() ||
          order.id == trimmed) {
        return order;
      }
    }

    try {
      final data = await _client
          .from('orders')
          .select('*, order_garments(*), order_payments(*)')
          .eq('business_id', _businessId)
          .or('qr_code.eq.$trimmed,'
              'barcode_data.eq.$trimmed,'
              'order_number.eq.$trimmed')
          .limit(1)
          .maybeSingle();

      if (data == null) return null;
      return _fromMap(data);
    } catch (_) {
      return null;
    }
  }

  OrderEntity? getById(String id) {
    try {
      return state.orders.firstWhere((o) => o.id == id);
    } catch (_) {
      return null;
    }
  }

  // ── Map Supabase row → OrderEntity ──────────────────────────────────────
  OrderEntity _fromMap(Map<String, dynamic> data) {
    final garmentsList = (data['order_garments'] as List? ?? []).map((g) {
      return GarmentItem(
        id: g['id'].toString(),
        category: g['category'] ?? '',
        serviceType: g['service_type'] ?? '',
        quantity: g['quantity'] ?? 1,
        unitPrice: (g['unit_price'] ?? 0).toDouble(),
        totalPrice: (g['total_price'] ?? 0).toDouble(),
        beforePhotoUrl: g['before_photo_url'],
        damageNotes: g['damage_notes'],
        hasDamage: g['has_damage'] ?? false,
      );
    }).toList();

    final paymentsList = (data['order_payments'] as List? ?? []).map((p) {
      return PaymentRecord(
        id: p['id'].toString(),
        method: p['method'] ?? '',
        amount: (p['amount'] ?? 0).toDouble(),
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
      branchId: data['branch_id'],
      customerId: data['customer_id']?.toString(),
      customerName: data['customer_name'],
      customerPhone: data['customer_phone'],
      status: OrderStatus.fromKey(data['status'] ?? 'pending'),
      priority: _parsePriority(data['priority']),
      serviceType: data['service_type'],
      garments: garmentsList,
      payments: paymentsList,
      subtotal: (data['subtotal'] ?? 0).toDouble(),
      discount: (data['discount'] ?? 0).toDouble(),
      manualDiscount: (data['manual_discount'] ?? 0).toDouble(),
      couponDiscount: (data['coupon_discount'] ?? 0).toDouble(),
      membershipDiscount: (data['membership_discount'] ?? 0).toDouble(),
      tax: (data['tax'] ?? 0).toDouble(),
      taxPercent: (data['tax_percent'] ?? 0).toDouble(),
      couponCode: data['coupon_code'],
      totalAmount: (data['total_amount'] ?? 0).toDouble(),
      paidAmount: (data['paid_amount'] ?? 0).toDouble(),
      outstandingAmount: (data['outstanding_amount'] ?? 0).toDouble(),
      notes: data['notes'],
      deliveryDate: data['delivery_date'] != null
          ? DateTime.parse(data['delivery_date'])
          : null,
      deliveryTime: data['delivery_time'],
      qrCode: data['qr_code'],
      barcodeData: data['barcode_data'],
      statusHistory:
          List<Map<String, dynamic>>.from(data['status_history'] ?? []),
      createdAt: data['created_at'] != null
          ? DateTime.parse(data['created_at'])
          : DateTime.now(),
      updatedAt: data['updated_at'] != null
          ? DateTime.parse(data['updated_at'])
          : DateTime.now(),
    );
  }

  OrderPriority _parsePriority(String? val) {
    switch (val) {
      case 'express': return OrderPriority.express;
      case 'urgent':  return OrderPriority.urgent;
      default:        return OrderPriority.normal;
    }
  }
}

final orderListProvider =
    StateNotifierProvider<OrderListNotifier, OrderListState>((ref) {
  return OrderListNotifier(ref);
});

/// Fetch global stats for super admin
final superAdminStatsProvider = FutureProvider<Map<String, dynamic>>((ref) async {
  try {
    final res = await Supabase.instance.client
        .rpc('get_super_admin_stats');
    return res as Map<String, dynamic>;
  } catch (e) {
    return {
      'total_businesses': 0,
      'total_users': 0,
      'total_orders': 0,
      'monthly_revenue': 0,
    };
  }
});
