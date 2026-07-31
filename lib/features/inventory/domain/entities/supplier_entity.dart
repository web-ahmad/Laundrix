import 'package:equatable/equatable.dart';

class SupplierEntity extends Equatable {
  final String id;
  final String businessId;
  final String name;
  final String? contactPerson;
  final String? phone;
  final String? whatsapp;
  final String? email;
  final String? address;
  final String? paymentTerms;
  final double openingBalance;
  final String? notes;
  final bool isActive;
  final DateTime createdAt;

  /// `supplier_balances` view se — kitna baqi hai.
  final double balance;
  final double totalPurchased;
  final double totalPaid;

  const SupplierEntity({
    required this.id,
    required this.businessId,
    required this.name,
    this.contactPerson,
    this.phone,
    this.whatsapp,
    this.email,
    this.address,
    this.paymentTerms,
    this.openingBalance = 0,
    this.notes,
    this.isActive = true,
    required this.createdAt,
    this.balance = 0,
    this.totalPurchased = 0,
    this.totalPaid = 0,
  });

  bool get hasDue => balance > 0;

  static const List<String> paymentTermOptions = [
    'Cash on delivery',
    '7 days',
    '15 days',
    '30 days',
    '60 days',
  ];

  factory SupplierEntity.fromMap(
    Map<String, dynamic> data, {
    Map<String, dynamic>? balanceRow,
  }) {
    double num_(dynamic v) => (v as num?)?.toDouble() ?? 0;

    return SupplierEntity(
      id: data['id'].toString(),
      businessId: data['business_id']?.toString() ?? '',
      name: data['name'] ?? '',
      contactPerson: data['contact_person'],
      phone: data['phone'],
      whatsapp: data['whatsapp'],
      email: data['email'],
      address: data['address'],
      paymentTerms: data['payment_terms'],
      openingBalance: num_(data['opening_balance']),
      notes: data['notes'],
      isActive: data['is_active'] ?? true,
      createdAt: data['created_at'] != null
          ? DateTime.parse(data['created_at'])
          : DateTime.now(),
      balance: num_(balanceRow?['balance']),
      totalPurchased: num_(balanceRow?['total_purchased']),
      totalPaid: num_(balanceRow?['total_paid']),
    );
  }

  @override
  List<Object?> get props => [id, name, balance, isActive];
}

// ─── Purchase Orders ────────────────────────────────────────────────────────

enum PurchaseOrderStatus { draft, ordered, received, cancelled }

extension PurchaseOrderStatusExt on PurchaseOrderStatus {
  String get key => name;

  String get label {
    switch (this) {
      case PurchaseOrderStatus.draft:
        return 'Draft';
      case PurchaseOrderStatus.ordered:
        return 'Ordered';
      case PurchaseOrderStatus.received:
        return 'Received';
      case PurchaseOrderStatus.cancelled:
        return 'Cancelled';
    }
  }

  static PurchaseOrderStatus fromKey(String? key) {
    switch (key) {
      case 'ordered':
        return PurchaseOrderStatus.ordered;
      case 'received':
        return PurchaseOrderStatus.received;
      case 'cancelled':
        return PurchaseOrderStatus.cancelled;
      default:
        return PurchaseOrderStatus.draft;
    }
  }
}

class PurchaseOrderItem extends Equatable {
  final String id;
  final String? itemId;
  final String name;
  final double quantity;
  final double unitCost;

  const PurchaseOrderItem({
    this.id = '',
    this.itemId,
    required this.name,
    this.quantity = 1,
    this.unitCost = 0,
  });

  double get total => quantity * unitCost;

  factory PurchaseOrderItem.fromMap(Map<String, dynamic> data) {
    return PurchaseOrderItem(
      id: data['id'].toString(),
      itemId: data['item_id']?.toString(),
      name: data['name'] ?? '',
      quantity: (data['quantity'] as num?)?.toDouble() ?? 0,
      unitCost: (data['unit_cost'] as num?)?.toDouble() ?? 0,
    );
  }

  @override
  List<Object?> get props => [id, itemId, name, quantity, unitCost];
}

class PurchaseOrderEntity extends Equatable {
  final String id;
  final String businessId;
  final String? branchId;
  final String? supplierId;
  final String? supplierName;
  final String poNumber;
  final PurchaseOrderStatus status;
  final DateTime orderDate;
  final DateTime? expectedDate;
  final DateTime? receivedDate;
  final double subtotal;
  final double tax;
  final double total;
  final String? notes;
  final List<PurchaseOrderItem> items;

  const PurchaseOrderEntity({
    required this.id,
    required this.businessId,
    this.branchId,
    this.supplierId,
    this.supplierName,
    this.poNumber = '',
    this.status = PurchaseOrderStatus.draft,
    required this.orderDate,
    this.expectedDate,
    this.receivedDate,
    this.subtotal = 0,
    this.tax = 0,
    this.total = 0,
    this.notes,
    this.items = const [],
  });

  bool get isReceived => status == PurchaseOrderStatus.received;

  factory PurchaseOrderEntity.fromMap(Map<String, dynamic> data) {
    double num_(dynamic v) => (v as num?)?.toDouble() ?? 0;

    return PurchaseOrderEntity(
      id: data['id'].toString(),
      businessId: data['business_id']?.toString() ?? '',
      branchId: data['branch_id']?.toString(),
      supplierId: data['supplier_id']?.toString(),
      supplierName: data['suppliers'] is Map
          ? (data['suppliers'] as Map)['name'] as String?
          : null,
      poNumber: data['po_number'] ?? '',
      status: PurchaseOrderStatusExt.fromKey(data['status']),
      orderDate: data['order_date'] != null
          ? DateTime.parse(data['order_date'])
          : DateTime.now(),
      expectedDate: data['expected_date'] != null
          ? DateTime.parse(data['expected_date'])
          : null,
      receivedDate: data['received_date'] != null
          ? DateTime.parse(data['received_date'])
          : null,
      subtotal: num_(data['subtotal']),
      tax: num_(data['tax']),
      total: num_(data['total']),
      notes: data['notes'],
      items: (data['purchase_order_items'] as List? ?? [])
          .map((e) => PurchaseOrderItem.fromMap(e))
          .toList(),
    );
  }

  @override
  List<Object?> get props => [id, poNumber, status, total];
}
