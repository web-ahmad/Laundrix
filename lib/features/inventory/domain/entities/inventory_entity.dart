import 'package:equatable/equatable.dart';

/// Stock movement ki qism.
enum StockMovement { purchase, consume, waste, adjust, returned }

extension StockMovementExt on StockMovement {
  String get key {
    switch (this) {
      case StockMovement.purchase:
        return 'purchase';
      case StockMovement.consume:
        return 'consume';
      case StockMovement.waste:
        return 'waste';
      case StockMovement.adjust:
        return 'adjust';
      case StockMovement.returned:
        return 'return';
    }
  }

  String get label {
    switch (this) {
      case StockMovement.purchase:
        return 'Stock In';
      case StockMovement.consume:
        return 'Used';
      case StockMovement.waste:
        return 'Wasted';
      case StockMovement.adjust:
        return 'Adjusted';
      case StockMovement.returned:
        return 'Returned';
    }
  }

  /// Stock barhata hai ya ghatata hai.
  bool get isInbound =>
      this == StockMovement.purchase || this == StockMovement.returned;

  static StockMovement fromKey(String? key) {
    switch (key) {
      case 'purchase':
        return StockMovement.purchase;
      case 'consume':
        return StockMovement.consume;
      case 'waste':
        return StockMovement.waste;
      case 'return':
        return StockMovement.returned;
      default:
        return StockMovement.adjust;
    }
  }
}

class InventoryItemEntity extends Equatable {
  final String id;
  final String businessId;
  final String? branchId;
  final String name;
  final String category;
  final String unit;
  final double stock;
  final double lowStockThreshold;
  final double unitCost;
  final String? supplierId;
  final String? supplierName;
  final String? imageUrl;
  final String? notes;
  final bool isActive;
  final DateTime createdAt;

  const InventoryItemEntity({
    required this.id,
    required this.businessId,
    this.branchId,
    required this.name,
    this.category = 'Chemicals',
    this.unit = 'Pcs',
    this.stock = 0,
    this.lowStockThreshold = 0,
    this.unitCost = 0,
    this.supplierId,
    this.supplierName,
    this.imageUrl,
    this.notes,
    this.isActive = true,
    required this.createdAt,
  });

  bool get isLowStock => stock <= lowStockThreshold;
  bool get isOutOfStock => stock <= 0;

  /// Is item ke stock ki kul maliyat.
  double get stockValue => stock * unitCost;

  /// Spec ki inventory categories.
  static const List<String> categories = [
    'Detergents',
    'Chemicals',
    'Softeners',
    'Plastic Bags',
    'Hangers',
    'Tags',
    'Packing Material',
    'Gloves',
    'Cleaning Tools',
    'Other',
  ];

  static const List<String> units = [
    'Pcs',
    'Liters',
    'Kg',
    'Bottles',
    'Boxes',
    'Rolls',
    'Packs',
  ];

  factory InventoryItemEntity.fromMap(Map<String, dynamic> data) {
    double num_(dynamic v) => (v as num?)?.toDouble() ?? 0;

    return InventoryItemEntity(
      id: data['id'].toString(),
      businessId: data['business_id']?.toString() ?? '',
      branchId: data['branch_id']?.toString(),
      name: data['name'] ?? '',
      category: data['category'] ?? 'Chemicals',
      unit: data['unit'] ?? 'Pcs',
      stock: num_(data['stock']),
      lowStockThreshold: num_(data['low_stock_threshold']),
      unitCost: num_(data['unit_cost']),
      supplierId: data['supplier_id']?.toString(),
      supplierName: data['suppliers'] is Map
          ? (data['suppliers'] as Map)['name'] as String?
          : null,
      imageUrl: data['image_url'],
      notes: data['notes'],
      isActive: data['is_active'] ?? true,
      createdAt: data['created_at'] != null
          ? DateTime.parse(data['created_at'])
          : DateTime.now(),
    );
  }

  InventoryItemEntity copyWith({
    String? name,
    String? category,
    String? unit,
    double? stock,
    double? lowStockThreshold,
    double? unitCost,
    String? supplierId,
    String? supplierName,
    String? imageUrl,
    String? notes,
    bool? isActive,
  }) {
    return InventoryItemEntity(
      id: id,
      businessId: businessId,
      branchId: branchId,
      name: name ?? this.name,
      category: category ?? this.category,
      unit: unit ?? this.unit,
      stock: stock ?? this.stock,
      lowStockThreshold: lowStockThreshold ?? this.lowStockThreshold,
      unitCost: unitCost ?? this.unitCost,
      supplierId: supplierId ?? this.supplierId,
      supplierName: supplierName ?? this.supplierName,
      imageUrl: imageUrl ?? this.imageUrl,
      notes: notes ?? this.notes,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt,
    );
  }

  @override
  List<Object?> get props => [id, name, stock, category, isActive];
}

/// Stock ledger ki ek row.
class StockTransactionEntity extends Equatable {
  final String id;
  final String itemId;
  final StockMovement type;
  final double quantityDelta;
  final double unitCost;
  final String? reference;
  final String? note;
  final DateTime createdAt;

  const StockTransactionEntity({
    required this.id,
    required this.itemId,
    required this.type,
    required this.quantityDelta,
    this.unitCost = 0,
    this.reference,
    this.note,
    required this.createdAt,
  });

  factory StockTransactionEntity.fromMap(Map<String, dynamic> data) {
    return StockTransactionEntity(
      id: data['id'].toString(),
      itemId: data['item_id'].toString(),
      type: StockMovementExt.fromKey(data['type']),
      quantityDelta: (data['quantity_delta'] as num?)?.toDouble() ?? 0,
      unitCost: (data['unit_cost'] as num?)?.toDouble() ?? 0,
      reference: data['reference'],
      note: data['note'],
      createdAt: data['created_at'] != null
          ? DateTime.parse(data['created_at'])
          : DateTime.now(),
    );
  }

  @override
  List<Object?> get props => [id, itemId, quantityDelta, createdAt];
}
