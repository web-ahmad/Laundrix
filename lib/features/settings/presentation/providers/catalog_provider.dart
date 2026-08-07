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
            id, branch_id, item_id, price, turnaround_hours, is_active, created_at,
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
        isActive: row['is_active'] ?? true,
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
  
  Future<void> setBranchPrice(String branchId, String itemId, double price, int turnaroundHours) async {
    try {
      final existing = state.branchPrices.where((p) => p.branchId == branchId && p.itemId == itemId).firstOrNull;
      if (existing != null) {
        final res = await _client.from('branch_prices').update({
          'price': price,
          'turnaround_hours': turnaroundHours,
          'is_active': true,
        }).eq('id', existing.id).select().single();
        
        final updatedPrice = BranchPriceEntity(
          id: res['id'],
          branchId: res['branch_id'],
          itemId: res['item_id'],
          price: (res['price'] as num).toDouble(),
          turnaroundHours: res['turnaround_hours'],
          isActive: res['is_active'],
          createdAt: DateTime.parse(res['created_at']),
        );
        
        final updatedList = state.branchPrices.map((e) => e.id == existing.id ? updatedPrice : e).toList();
        state = state.copyWith(branchPrices: updatedList);
      } else {
        final res = await _client.from('branch_prices').insert({
          'branch_id': branchId,
          'item_id': itemId,
          'price': price,
          'turnaround_hours': turnaroundHours,
          'is_active': true,
        }).select().single();
        
        final newPrice = BranchPriceEntity(
          id: res['id'],
          branchId: res['branch_id'],
          itemId: res['item_id'],
          price: (res['price'] as num).toDouble(),
          turnaroundHours: res['turnaround_hours'],
          isActive: res['is_active'],
          createdAt: DateTime.parse(res['created_at']),
        );
        
        state = state.copyWith(branchPrices: [...state.branchPrices, newPrice]);
      }
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }
}

final catalogProvider = StateNotifierProvider<CatalogNotifier, CatalogState>((ref) {
  return CatalogNotifier(ref);
});
