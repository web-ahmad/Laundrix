import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../auth/presentation/providers/auth_provider.dart';
import '../../domain/entities/inventory_entity.dart';

class InventoryState {
  final List<InventoryItemEntity> items;
  final bool isLoading;
  final String? error;
  final String searchQuery;
  final String? categoryFilter;
  final bool lowStockOnly;

  const InventoryState({
    this.items = const [],
    this.isLoading = false,
    this.error,
    this.searchQuery = '',
    this.categoryFilter,
    this.lowStockOnly = false,
  });

  InventoryState copyWith({
    List<InventoryItemEntity>? items,
    bool? isLoading,
    String? error,
    bool clearError = false,
    String? searchQuery,
    String? categoryFilter,
    bool clearCategoryFilter = false,
    bool? lowStockOnly,
  }) {
    return InventoryState(
      items: items ?? this.items,
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : (error ?? this.error),
      searchQuery: searchQuery ?? this.searchQuery,
      categoryFilter:
          clearCategoryFilter ? null : (categoryFilter ?? this.categoryFilter),
      lowStockOnly: lowStockOnly ?? this.lowStockOnly,
    );
  }

  List<InventoryItemEntity> get filtered {
    var list = items;
    if (categoryFilter != null) {
      list = list.where((i) => i.category == categoryFilter).toList();
    }
    if (lowStockOnly) {
      list = list.where((i) => i.isLowStock).toList();
    }
    if (searchQuery.isNotEmpty) {
      final q = searchQuery.toLowerCase();
      list = list
          .where((i) =>
              i.name.toLowerCase().contains(q) ||
              i.category.toLowerCase().contains(q))
          .toList();
    }
    return list;
  }

  List<InventoryItemEntity> get lowStockItems =>
      items.where((i) => i.isLowStock).toList();

  /// Poore stock ki maliyat.
  double get totalStockValue =>
      items.fold(0.0, (sum, i) => sum + i.stockValue);

  List<String> get usedCategories {
    final set = items.map((i) => i.category).toSet().toList()..sort();
    return set;
  }
}

class InventoryNotifier extends StateNotifier<InventoryState> {
  InventoryNotifier(this._ref) : super(const InventoryState()) {
    fetch();
  }

  final Ref _ref;

  SupabaseClient get _client => Supabase.instance.client;
  String get _businessId => _ref.read(currentBusinessIdProvider);

  Future<void> fetch() async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      var query = _client
          .from('inventory')
          .select('*, suppliers(name)')
          .eq('business_id', _businessId)
          .eq('is_active', true);

      // Har branch ka apna stock. Owner ko sab dikhta hai.
      final branch = _ref.read(scopedBranchIdProvider);
      if (branch != null) {
        query = query.or('branch_id.eq.$branch,branch_id.is.null');
      }

      final data = await query.order('name');
      state = state.copyWith(
        items: (data as List).map((e) => InventoryItemEntity.fromMap(e)).toList(),
        isLoading: false,
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  void setSearch(String q) => state = state.copyWith(searchQuery: q);

  void setCategoryFilter(String? category) => state = category == null
      ? state.copyWith(clearCategoryFilter: true)
      : state.copyWith(categoryFilter: category);

  void toggleLowStockOnly() =>
      state = state.copyWith(lowStockOnly: !state.lowStockOnly);

  /// Naya item. Opening stock bhi ledger ke through jata hai.
  Future<String?> addItem({
    required String name,
    required String category,
    required String unit,
    double openingStock = 0,
    double lowStockThreshold = 0,
    double unitCost = 0,
    String? supplierId,
    String? notes,
  }) async {
    try {
      final inserted = await _client
          .from('inventory')
          .insert({
            'business_id': _businessId,
            'branch_id': _ref.read(currentBranchIdProvider),
            'name': name.trim(),
            'category': category,
            'unit': unit,
            'low_stock_threshold': lowStockThreshold,
            'unit_cost': unitCost,
            'supplier_id': supplierId,
            'notes': notes,
            'is_active': true,
          })
          .select()
          .single();

      if (openingStock > 0) {
        await _addTransaction(
          itemId: inserted['id'].toString(),
          type: StockMovement.purchase,
          quantity: openingStock,
          unitCost: unitCost,
          note: 'Opening stock',
        );
      }

      await fetch();
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  Future<String?> updateItem(InventoryItemEntity item) async {
    try {
      // stock yahan nahi bhejte — wo sirf ledger se badalta hai.
      await _client.from('inventory').update({
        'name': item.name,
        'category': item.category,
        'unit': item.unit,
        'low_stock_threshold': item.lowStockThreshold,
        'unit_cost': item.unitCost,
        'supplier_id': item.supplierId,
        'notes': item.notes,
      }).eq('id', item.id);

      await fetch();
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  /// Soft delete — purani transactions ka record bacha rehta hai.
  Future<String?> deactivateItem(String id) async {
    try {
      await _client.from('inventory').update({'is_active': false}).eq('id', id);
      await fetch();
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  /// Stock in / out. Quantity hamesha musbat dein — sign type se tay hota hai.
  Future<String?> recordMovement({
    required String itemId,
    required StockMovement type,
    required double quantity,
    double unitCost = 0,
    String? reference,
    String? note,
  }) async {
    if (quantity <= 0) return 'Quantity 0 se zyada honi chahiye';

    try {
      await _addTransaction(
        itemId: itemId,
        type: type,
        quantity: quantity,
        unitCost: unitCost,
        reference: reference,
        note: note,
      );
      await fetch();
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  /// Ginti theek karna — naya stock jitna hai, utna set kar deta hai.
  Future<String?> setStockTo(String itemId, double actualStock, {String? note}) async {
    final item = state.items.where((i) => i.id == itemId).firstOrNull;
    if (item == null) return 'Item nahi mila';

    final delta = actualStock - item.stock;
    if (delta == 0) return null;

    try {
      await _client.from('inventory_transactions').insert({
        'business_id': _businessId,
        'branch_id': item.branchId,
        'item_id': itemId,
        'type': 'adjust',
        'quantity_delta': delta,
        'unit_cost': item.unitCost,
        'note': note ?? 'Physical count',
        'created_by': _ref.read(currentUserProvider)?.id,
      });
      await fetch();
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  Future<void> _addTransaction({
    required String itemId,
    required StockMovement type,
    required double quantity,
    double unitCost = 0,
    String? reference,
    String? note,
  }) async {
    await _client.from('inventory_transactions').insert({
      'business_id': _businessId,
      'branch_id': _ref.read(currentBranchIdProvider),
      'item_id': itemId,
      'type': type.key,
      // consume/waste stock ghatate hain
      'quantity_delta': type.isInbound ? quantity : -quantity,
      'unit_cost': unitCost,
      'reference': reference,
      'note': note,
      'created_by': _ref.read(currentUserProvider)?.id,
    });
  }

  InventoryItemEntity? getById(String id) =>
      state.items.where((i) => i.id == id).firstOrNull;
}

final inventoryProvider =
    StateNotifierProvider<InventoryNotifier, InventoryState>(
        InventoryNotifier.new);

/// Ek item ki stock history.
final stockHistoryProvider =
    FutureProvider.family<List<StockTransactionEntity>, String>((ref, itemId) async {
  final data = await Supabase.instance.client
      .from('inventory_transactions')
      .select()
      .eq('item_id', itemId)
      .order('created_at', ascending: false)
      .limit(50);

  return (data as List).map((e) => StockTransactionEntity.fromMap(e)).toList();
});

/// Dashboard ke stock alerts ke liye.
final lowStockCountProvider = Provider<int>((ref) {
  return ref.watch(inventoryProvider).lowStockItems.length;
});
