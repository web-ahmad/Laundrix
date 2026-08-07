// lib/features/orders/domain/entities/order_entity.dart

import 'package:equatable/equatable.dart';

enum OrderStatus {
  pending,
  washing,
  drying,
  ironing,
  packing,
  ready,
  outForDelivery,
  delivered,
  cancelled;

  String get label {
    switch (this) {
      case OrderStatus.pending:
        return 'Pending';
      case OrderStatus.washing:
        return 'Washing';
      case OrderStatus.drying:
        return 'Drying';
      case OrderStatus.ironing:
        return 'Ironing';
      case OrderStatus.packing:
        return 'Packing';
      case OrderStatus.ready:
        return 'Ready';
      case OrderStatus.outForDelivery:
        return 'Out for Delivery';
      case OrderStatus.delivered:
        return 'Delivered';
      case OrderStatus.cancelled:
        return 'Cancelled';
    }
  }

  String get key {
    switch (this) {
      case OrderStatus.pending:
        return 'pending';
      case OrderStatus.washing:
        return 'washing';
      case OrderStatus.drying:
        return 'drying';
      case OrderStatus.ironing:
        return 'ironing';
      case OrderStatus.packing:
        return 'packing';
      case OrderStatus.ready:
        return 'ready';
      case OrderStatus.outForDelivery:
        return 'out_for_delivery';
      case OrderStatus.delivered:
        return 'delivered';
      case OrderStatus.cancelled:
        return 'cancelled';
    }
  }

  static OrderStatus fromKey(String key) {
    switch (key) {
      case 'washing':
        return OrderStatus.washing;
      case 'drying':
        return OrderStatus.drying;
      case 'ironing':
        return OrderStatus.ironing;
      case 'packing':
        return OrderStatus.packing;
      case 'ready':
        return OrderStatus.ready;
      case 'out_for_delivery':
        return OrderStatus.outForDelivery;
      case 'delivered':
        return OrderStatus.delivered;
      case 'cancelled':
        return OrderStatus.cancelled;
      default:
        return OrderStatus.pending;
    }
  }

  /// Next status in the pipeline
  OrderStatus? get next {
    switch (this) {
      case OrderStatus.pending:
        return OrderStatus.washing;
      case OrderStatus.washing:
        return OrderStatus.drying;
      case OrderStatus.drying:
        return OrderStatus.ironing;
      case OrderStatus.ironing:
        return OrderStatus.packing;
      case OrderStatus.packing:
        return OrderStatus.ready;
      case OrderStatus.ready:
        return OrderStatus.outForDelivery;
      case OrderStatus.outForDelivery:
        return OrderStatus.delivered;
      default:
        return null;
    }
  }
}

enum OrderPriority { normal, express, urgent }

extension OrderPriorityExt on OrderPriority {
  String get label {
    switch (this) {
      case OrderPriority.normal:
        return 'Normal';
      case OrderPriority.express:
        return 'Express';
      case OrderPriority.urgent:
        return 'Urgent';
    }
  }
}

class GarmentItem extends Equatable {
  final String id;
  final String category;
  final String serviceType;
  final int quantity;
  final double unitPrice;
  final double totalPrice;
  final String? beforePhotoUrl;
  final String? afterPhotoUrl;
  final String? damageNotes;
  final bool hasDamage;

  const GarmentItem({
    required this.id,
    required this.category,
    required this.serviceType,
    required this.quantity,
    required this.unitPrice,
    required this.totalPrice,
    this.beforePhotoUrl,
    this.afterPhotoUrl,
    this.damageNotes,
    this.hasDamage = false,
  });

  @override
  List<Object?> get props => [id, category, serviceType, quantity];

  GarmentItem copyWith({
    String? id,
    String? category,
    String? serviceType,
    int? quantity,
    double? unitPrice,
    double? totalPrice,
    String? beforePhotoUrl,
    String? afterPhotoUrl,
    String? damageNotes,
    bool? hasDamage,
  }) {
    return GarmentItem(
      id: id ?? this.id,
      category: category ?? this.category,
      serviceType: serviceType ?? this.serviceType,
      quantity: quantity ?? this.quantity,
      unitPrice: unitPrice ?? this.unitPrice,
      totalPrice: totalPrice ?? this.totalPrice,
      beforePhotoUrl: beforePhotoUrl ?? this.beforePhotoUrl,
      afterPhotoUrl: afterPhotoUrl ?? this.afterPhotoUrl,
      damageNotes: damageNotes ?? this.damageNotes,
      hasDamage: hasDamage ?? this.hasDamage,
    );
  }
}

class PaymentRecord extends Equatable {
  final String id;
  final String method;
  final double amount;
  final DateTime paidAt;
  final String? reference;

  const PaymentRecord({
    required this.id,
    required this.method,
    required this.amount,
    required this.paidAt,
    this.reference,
  });

  @override
  List<Object?> get props => [id, method, amount, paidAt];
}

class OrderEntity extends Equatable {
  final String id;
  final String orderNumber;
  final String businessId;
  final String? branchId;
  final String? customerId;
  final String? customerName;
  final String? customerPhone;
  final OrderStatus status;
  final OrderPriority priority;
  final String? serviceType;
  final List<GarmentItem> garments;
  final List<PaymentRecord> payments;
  final List<String> garmentPhotos;
  final String? specialInstructions;
  final DateTime? pickupDate;
  final DateTime? deliveryDate;
  final String? deliveryTime;
  final String? assignedStaffId;
  final String? assignedStaffName;
  final double subtotal;
  final double discount;

  /// Discount ka breakdown — reporting ke liye ke kaunsa discount kitna para.
  final double manualDiscount;
  final double couponDiscount;
  final double membershipDiscount;

  final double tax;
  final double taxPercent;
  final double totalAmount;
  final double paidAmount;
  final double outstandingAmount;
  final String? couponCode;
  final String? notes;
  final String? qrCode;
  final String? barcodeData;
  final DateTime createdAt;
  final DateTime updatedAt;
  final List<Map<String, dynamic>> statusHistory;

  /// Customer ki apni raye — sirf delivered order pe lag sakti hai.
  final int? customerRating;
  final String? customerReview;

  /// Online order (customer app se) ya counter pe bana hua.
  final bool isOnlineOrder;

  /// Pickup / delivery ka pata jo customer ne diya.
  final String? pickupAddress;
  final String? pickupSlot;

  const OrderEntity({
    required this.id,
    required this.orderNumber,
    required this.businessId,
    this.branchId,
    this.customerId,
    this.customerName,
    this.customerPhone,
    this.status = OrderStatus.pending,
    this.priority = OrderPriority.normal,
    this.serviceType,
    this.garments = const [],
    this.payments = const [],
    this.garmentPhotos = const [],
    this.specialInstructions,
    this.pickupDate,
    this.deliveryDate,
    this.deliveryTime,
    this.assignedStaffId,
    this.assignedStaffName,
    this.subtotal = 0,
    this.discount = 0,
    this.manualDiscount = 0,
    this.couponDiscount = 0,
    this.membershipDiscount = 0,
    this.tax = 0,
    this.taxPercent = 0,
    this.totalAmount = 0,
    this.paidAmount = 0,
    this.outstandingAmount = 0,
    this.couponCode,
    this.notes,
    this.qrCode,
    this.barcodeData,
    required this.createdAt,
    required this.updatedAt,
    this.statusHistory = const [],
    this.customerRating,
    this.customerReview,
    this.isOnlineOrder = false,
    this.pickupAddress,
    this.pickupSlot,
  });

  @override
  List<Object?> get props => [id, orderNumber, businessId, status];

  bool get isFullyPaid => outstandingAmount <= 0;
  int get totalItems => garments.fold(0, (sum, g) => sum + g.quantity);

  OrderEntity copyWith({
    String? id,
    String? orderNumber,
    String? businessId,
    String? branchId,
    String? customerId,
    String? customerName,
    String? customerPhone,
    OrderStatus? status,
    OrderPriority? priority,
    String? serviceType,
    List<GarmentItem>? garments,
    List<PaymentRecord>? payments,
    List<String>? garmentPhotos,
    String? specialInstructions,
    DateTime? pickupDate,
    DateTime? deliveryDate,
    String? deliveryTime,
    String? assignedStaffId,
    String? assignedStaffName,
    double? subtotal,
    double? discount,
    double? manualDiscount,
    double? couponDiscount,
    double? membershipDiscount,
    double? tax,
    double? taxPercent,
    double? totalAmount,
    double? paidAmount,
    double? outstandingAmount,
    String? couponCode,
    String? notes,
    String? qrCode,
    String? barcodeData,
    DateTime? createdAt,
    DateTime? updatedAt,
    List<Map<String, dynamic>>? statusHistory,
    int? customerRating,
    String? customerReview,
    bool? isOnlineOrder,
    String? pickupAddress,
    String? pickupSlot,
  }) {
    return OrderEntity(
      id: id ?? this.id,
      orderNumber: orderNumber ?? this.orderNumber,
      businessId: businessId ?? this.businessId,
      branchId: branchId ?? this.branchId,
      customerId: customerId ?? this.customerId,
      customerName: customerName ?? this.customerName,
      customerPhone: customerPhone ?? this.customerPhone,
      status: status ?? this.status,
      priority: priority ?? this.priority,
      serviceType: serviceType ?? this.serviceType,
      garments: garments ?? this.garments,
      payments: payments ?? this.payments,
      garmentPhotos: garmentPhotos ?? this.garmentPhotos,
      specialInstructions: specialInstructions ?? this.specialInstructions,
      pickupDate: pickupDate ?? this.pickupDate,
      deliveryDate: deliveryDate ?? this.deliveryDate,
      deliveryTime: deliveryTime ?? this.deliveryTime,
      assignedStaffId: assignedStaffId ?? this.assignedStaffId,
      assignedStaffName: assignedStaffName ?? this.assignedStaffName,
      subtotal: subtotal ?? this.subtotal,
      discount: discount ?? this.discount,
      manualDiscount: manualDiscount ?? this.manualDiscount,
      couponDiscount: couponDiscount ?? this.couponDiscount,
      membershipDiscount: membershipDiscount ?? this.membershipDiscount,
      tax: tax ?? this.tax,
      taxPercent: taxPercent ?? this.taxPercent,
      totalAmount: totalAmount ?? this.totalAmount,
      paidAmount: paidAmount ?? this.paidAmount,
      outstandingAmount: outstandingAmount ?? this.outstandingAmount,
      couponCode: couponCode ?? this.couponCode,
      notes: notes ?? this.notes,
      qrCode: qrCode ?? this.qrCode,
      barcodeData: barcodeData ?? this.barcodeData,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      statusHistory: statusHistory ?? this.statusHistory,
      customerRating: customerRating ?? this.customerRating,
      customerReview: customerReview ?? this.customerReview,
      isOnlineOrder: isOnlineOrder ?? this.isOnlineOrder,
      pickupAddress: pickupAddress ?? this.pickupAddress,
      pickupSlot: pickupSlot ?? this.pickupSlot,
    );
  }
}
