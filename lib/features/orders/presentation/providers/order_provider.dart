// lib/features/orders/presentation/providers/order_provider.dart

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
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

class CartState {
  final List<CartItem> items;
  final CustomerEntity? customer;
  final OrderPriority priority;
  final String? serviceType;
  final DateTime? deliveryDate;
  final String? deliveryTime;
  final double discount;
  final String? couponCode;
  final String? notes;
  final String? paymentMethod;
  final double amountPaid;
  final String? assignedStaffId;
  final String? assignedStaffName;

  const CartState({
    this.items = const [],
    this.customer,
    this.priority = OrderPriority.normal,
    this.serviceType,
    this.deliveryDate,
    this.deliveryTime,
    this.discount = 0,
    this.couponCode,
    this.notes,
    this.paymentMethod,
    this.amountPaid = 0,
    this.assignedStaffId,
    this.assignedStaffName,
  });

  double get subtotal => items.fold(0, (sum, item) => sum + item.totalPrice);
  double get taxAmount => subtotal * 0.0;
  double get totalAmount => subtotal - discount + taxAmount;
  double get outstandingAmount => totalAmount - amountPaid;
  int get totalItems => items.fold(0, (sum, i) => sum + i.quantity);

  CartState copyWith({
    List<CartItem>? items,
    CustomerEntity? customer,
    bool clearCustomer = false,
    OrderPriority? priority,
    String? serviceType,
    DateTime? deliveryDate,
    String? deliveryTime,
    double? discount,
    String? couponCode,
    String? notes,
    String? paymentMethod,
    double? amountPaid,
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
      discount: discount ?? this.discount,
      couponCode: couponCode ?? this.couponCode,
      notes: notes ?? this.notes,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      amountPaid: amountPaid ?? this.amountPaid,
      assignedStaffId: clearAssignedStaff ? null : (assignedStaffId ?? this.assignedStaffId),
      assignedStaffName: clearAssignedStaff ? null : (assignedStaffName ?? this.assignedStaffName),
    );
  }
}

class CartNotifier extends StateNotifier<CartState> {
  CartNotifier() : super(const CartState());

  void setCustomer(CustomerEntity? customer) {
    state = customer == null
        ? state.copyWith(clearCustomer: true)
        : state.copyWith(customer: customer);
  }

  void clear() => state = const CartState();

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
  }

  void removeItem(String id) {
    state = state.copyWith(
      items: state.items.where((i) => i.id != id).toList(),
    );
  }

  void updateItemQty(String id, int qty) {
    if (qty <= 0) { removeItem(id); return; }
    final updated = List<CartItem>.from(state.items);
    final idx = updated.indexWhere((i) => i.id == id);
    if (idx >= 0) {
      updated[idx] = updated[idx].copyWith(quantity: qty);
      state = state.copyWith(items: updated);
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
  void setDiscount(double a) => state = state.copyWith(discount: a);
  void setNotes(String n) => state = state.copyWith(notes: n);
  void setPaymentMethod(String m) => state = state.copyWith(paymentMethod: m);
  void setAmountPaid(double a) => state = state.copyWith(amountPaid: a);
  
  void setAssignedStaff(String? id, String? name) {
    if (id == null) {
      state = state.copyWith(clearAssignedStaff: true);
    } else {
      state = state.copyWith(assignedStaffId: id, assignedStaffName: name);
    }
  }

  void clearCart() => state = const CartState();
}

final cartProvider = StateNotifierProvider<CartNotifier, CartState>((ref) {
  return CartNotifier();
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
  static int _orderCounter = 1240;

  OrderListNotifier() : super(const OrderListState()) {
    fetchOrders();
  }

  // ── Fetch orders from Supabase ───────────────────────────────────────────
  Future<void> fetchOrders() async {
    state = state.copyWith(isLoading: true);
    try {
      final data = await Supabase.instance.client
          .from('orders')
          .select('*, order_garments(*)')
          .order('created_at', ascending: false);

      final orders = (data as List).map((e) => _fromMap(e)).toList();
      state = state.copyWith(orders: orders, isLoading: false);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  static String _generateOrderNumber() {
    _orderCounter++;
    return 'LPR-${_orderCounter.toString().padLeft(6, '0')}';
  }

  void setSearch(String query) => state = state.copyWith(searchQuery: query);

  void setStatusFilter(String? status) {
    if (status == null) {
      state = state.copyWith(clearStatusFilter: true);
    } else {
      state = state.copyWith(statusFilter: status);
    }
  }

  Future<OrderEntity?> createOrder(CartState cart) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final now = DateTime.now();
      final orderNumber = _generateOrderNumber();

      // 1. Insert order
      final insertedOrder = await Supabase.instance.client.from('orders').insert({
        'order_number': orderNumber,
        'business_id': 'biz_1',
        'customer_id': cart.customer?.id,
        'customer_name': cart.customer?.name,
        'customer_phone': cart.customer?.phone,
        'status': 'pending',
        'priority': cart.priority.name,
        'service_type': cart.serviceType ?? 'Laundry',
        'subtotal': cart.subtotal,
        'discount': cart.discount,
        'tax': cart.taxAmount,
        'total_amount': cart.totalAmount,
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

        await Supabase.instance.client.from('order_garments').insert(garmentRows);
      }

      await fetchOrders();
      return state.orders.firstWhere((o) => o.id == orderId, orElse: () => state.orders.first);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
      return null;
    }
  }

  Future<bool> assignOrder(String orderId, String? staffId, String? staffName) async {
    try {
      final now = DateTime.now();
      await Supabase.instance.client.from('orders').update({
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

      await Supabase.instance.client.from('orders').update(updateData).eq('id', orderId);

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

    return OrderEntity(
      id: data['id'].toString(),
      orderNumber: data['order_number'] ?? '',
      businessId: data['business_id'] ?? 'biz_1',
      branchId: data['branch_id'],
      customerId: data['customer_id']?.toString(),
      customerName: data['customer_name'],
      customerPhone: data['customer_phone'],
      status: OrderStatus.fromKey(data['status'] ?? 'pending'),
      priority: _parsePriority(data['priority']),
      serviceType: data['service_type'],
      garments: garmentsList,
      subtotal: (data['subtotal'] ?? 0).toDouble(),
      discount: (data['discount'] ?? 0).toDouble(),
      tax: (data['tax'] ?? 0).toDouble(),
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
  return OrderListNotifier();
});
