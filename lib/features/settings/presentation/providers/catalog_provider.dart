import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../domain/entities/service_category_entity.dart';
import '../../domain/entities/item_entity.dart';
import '../../domain/entities/branch_price_entity.dart';
import '../../../businesses/presentation/providers/business_provider.dart';

class CatalogState {
  final List<ServiceCategoryEntity> categories;
  final List<ItemEntity> items;
  final List<BranchPriceEntity> branchPrices;
  final bool isLoading;
  final String? error;

  CatalogState({
    this.categories = const [],
    this.items = const [],
    this.branchPrices = const [],
    this.isLoading = false,
    this.error,
  });

  CatalogState copyWith({
    List<ServiceCategoryEntity>? categories,
    List<ItemEntity>? items,
    List<BranchPriceEntity>? branchPrices,
    bool? isLoading,
    String? error,
    bool clearError = false,
  }) {
    return CatalogState(
      categories: categories ?? this.categories,
      items: items ?? this.items,
      branchPrices: branchPrices ?? this.branchPrices,
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class CatalogNotifier extends StateNotifier<CatalogState> {
  final SupabaseClient _client = Supabase.instance.client;
  final Ref _ref;
  String? _businessId;

  CatalogNotifier(this._ref) : super(CatalogState()) {
    _init();
  }

  void _init() {
    // businessSettingsProvider hamesha ek BusinessEntity deta hai (load na ho
    // to defaults), is liye yahan null check ki zaroorat nahi.
    _businessId = _ref.read(businessSettingsProvider).id;
    if (_businessId != null) {
      fetchCatalog();
    }
  }

  Future<void> fetchCatalog() async {
    if (_businessId == null) return;
    state = state.copyWith(isLoading: true, clearError: true);
    
    try {
      final categoriesRes = await _client
          .from('service_categories')
          .select()
          .eq('business_id', _businessId!)
          .order('created_at', ascending: true);
          
      final itemsRes = await _client
          .from('items')
          .select()
          .eq('business_id', _businessId!)
          .order('name', ascending: true);
          
      final pricesRes = await _client
          .from('branch_prices')
          .select('''
            id, branch_id, category_id, item_id, price, express_price,
            turnaround_hours, is_available, created_at,
            branches!inner(business_id)
          ''')
          .eq('branches.business_id', _businessId!);
          
      final List<ServiceCategoryEntity> loadedCategories = (categoriesRes as List).map((row) => ServiceCategoryEntity(
        id: row['id'],
        businessId: row['business_id'],
        name: row['name'],
        icon: row['icon'],
        isActive: row['is_active'] ?? true,
        createdAt: DateTime.parse(row['created_at']),
      )).toList();
      
      final List<ItemEntity> loadedItems = (itemsRes as List).map((row) => ItemEntity(
        id: row['id'],
        businessId: row['business_id'],
        categoryId: row['category_id'],
        name: row['name'],
        icon: row['icon'],
        isActive: row['is_active'] ?? true,
        createdAt: DateTime.parse(row['created_at']),
      )).toList();
      
      final List<BranchPriceEntity> loadedPrices = (pricesRes as List).map((row) => BranchPriceEntity(
        id: row['id'],
        branchId: row['branch_id'],
        itemId: row['item_id'],
        price: (row['price'] as num).toDouble(),
        turnaroundHours: row['turnaround_hours'] ?? 24,
        // branch_prices mein column ka naam `is_available` hai, `is_active` nahi
        isActive: row['is_available'] ?? true,
        createdAt: DateTime.parse(row['created_at']),
      )).toList();
      
      state = state.copyWith(
        categories: loadedCategories,
        items: loadedItems,
        branchPrices: loadedPrices,
        isLoading: false,
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  // --- Category Management ---
  
  Future<void> addCategory(String name, {String? icon}) async {
    if (_businessId == null) return;
    try {
      final res = await _client.from('service_categories').insert({
        'business_id': _businessId,
        'name': name,
        'icon': icon,
        'is_active': true,
      }).select().single();
      
      final newCat = ServiceCategoryEntity(
        id: res['id'],
        businessId: res['business_id'],
        name: res['name'],
        icon: res['icon'],
        isActive: res['is_active'],
        createdAt: DateTime.parse(res['created_at']),
      );
      
      state = state.copyWith(categories: [...state.categories, newCat]);
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }
  
  Future<void> updateCategory(ServiceCategoryEntity cat) async {
    try {
      await _client.from('service_categories').update({
        'name': cat.name,
        'icon': cat.icon,
        'is_active': cat.isActive,
      }).eq('id', cat.id);
      
      final updated = state.categories.map((e) => e.id == cat.id ? cat : e).toList();
      state = state.copyWith(categories: updated);
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }

  // --- Item Management ---
  
  Future<void> addItem(String categoryId, String name, {String? icon}) async {
    if (_businessId == null) return;
    try {
      final res = await _client.from('items').insert({
        'business_id': _businessId,
        'category_id': categoryId,
        'name': name,
        'icon': icon,
        'is_active': true,
      }).select().single();
      
      final newItem = ItemEntity(
        id: res['id'],
        businessId: res['business_id'],
        categoryId: res['category_id'],
        name: res['name'],
        icon: res['icon'],
        isActive: res['is_active'],
        createdAt: DateTime.parse(res['created_at']),
      );
      
      state = state.copyWith(items: [...state.items, newItem]);
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }
  
  Future<void> updateItem(ItemEntity item) async {
    try {
      await _client.from('items').update({
        'name': item.name,
        'icon': item.icon,
        'is_active': item.isActive,
      }).eq('id', item.id);
      
      final updated = state.items.map((e) => e.id == item.id ? item : e).toList();
      state = state.copyWith(items: updated);
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }

  // --- Branch Price Management ---
  
  /// Kisi branch mein kisi item ki qeemat set karta hai.
  ///
  /// `category_id` item se khud nikalti hai — call karne wale ko dobara
  /// bhejne ki zaroorat nahi, aur dono kabhi aapas mein ulat nahi sakte.
  Future<String?> setBranchPrice(
    String branchId,
    String itemId,
    double price,
    int turnaroundHours, {
    double expressPrice = 0,
  }) async {
    try {
      final item = state.items.where((i) => i.id == itemId).firstOrNull;

      final payload = {
        'branch_id': branchId,
        'category_id': item?.categoryId,
        'item_id': itemId,
        'price': price,
        'express_price': expressPrice,
        'turnaround_hours': turnaroundHours,
        // Column ka naam `is_available` hai — `is_active` yahan mojood hi nahi.
        'is_available': true,
      };

      final existing = state.branchPrices
          .where((p) => p.branchId == branchId && p.itemId == itemId)
          .firstOrNull;

      final res = existing != null
          ? await _client
              .from('branch_prices')
              .update(payload)
              .eq('id', existing.id)
              .select()
              .single()
          : await _client
              .from('branch_prices')
              .insert(payload)
              .select()
              .single();

      final saved = BranchPriceEntity(
        id: res['id'],
        branchId: res['branch_id'],
        itemId: res['item_id'],
        price: (res['price'] as num).toDouble(),
        turnaroundHours: res['turnaround_hours'] ?? 24,
        isActive: res['is_available'] ?? true,
        createdAt: DateTime.parse(res['created_at']),
      );

      state = state.copyWith(
        branchPrices: existing != null
            ? state.branchPrices
                .map((e) => e.id == existing.id ? saved : e)
                .toList()
            : [...state.branchPrices, saved],
      );
      return null;
    } catch (e) {
      state = state.copyWith(error: e.toString());
      return e.toString();
    }
  }

  // --- Delete ---

  /// Category ke saath us ke items aur prices bhi jate hain (DB cascade).
  Future<String?> deleteCategory(String categoryId) async {
    try {
      await _client.from('service_categories').delete().eq('id', categoryId);
      state = state.copyWith(
        categories: state.categories.where((c) => c.id != categoryId).toList(),
        items: state.items.where((i) => i.categoryId != categoryId).toList(),
      );
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  Future<String?> deleteItem(String itemId) async {
    try {
      await _client.from('items').delete().eq('id', itemId);
      state = state.copyWith(
        items: state.items.where((i) => i.id != itemId).toList(),
        branchPrices:
            state.branchPrices.where((p) => p.itemId != itemId).toList(),
      );
      return null;
    } catch (e) {
      return e.toString();
    }
  }

}

final catalogProvider = StateNotifierProvider<CatalogNotifier, CatalogState>((ref) {
  return CatalogNotifier(ref);
});
