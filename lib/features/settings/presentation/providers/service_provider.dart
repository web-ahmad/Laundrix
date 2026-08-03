import 'package:flutter/foundation.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../domain/entities/service_entity.dart';
import '../../../auth/presentation/providers/auth_provider.dart';

class ServiceListState extends Equatable {
  final List<ServiceEntity> services;
  final bool isLoading;
  final String? error;

  const ServiceListState({
    this.services = const [],
    this.isLoading = false,
    this.error,
  });

  @override
  List<Object?> get props => [services, isLoading, error];

  ServiceListState copyWith({
    List<ServiceEntity>? services,
    bool? isLoading,
    String? error,
  }) {
    return ServiceListState(
      services: services ?? this.services,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }
}

class ServiceListNotifier extends StateNotifier<ServiceListState> {
  final SupabaseClient _client;
  final Ref _ref;

  ServiceListNotifier(this._client, this._ref) : super(const ServiceListState()) {
    fetchServices();
  }

  String get _businessId => _ref.read(currentBusinessIdProvider);

  Future<void> fetchServices() async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final data = await _client
          .from('services')
          .select()
          .eq('business_id', _businessId)
          .order('category')
          .order('name');
      final services = (data as List).map((e) => _fromMap(e)).toList();
      state = state.copyWith(services: services, isLoading: false);
    } catch (e) {
      debugPrint('SUPABASE ERROR (services): $e');
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<void> addService({
    required String name,
    required String category,
    required double price,
  }) async {
    try {
      final inserted = await _client.from('services').insert({
        'business_id': _businessId,
        'name': name,
        'category': category,
        'price': price,
        'is_active': true,
        'created_at': DateTime.now().toIso8601String(),
      }).select().single();
      
      final newService = _fromMap(inserted);
      state = state.copyWith(services: [...state.services, newService]);
    } catch (e) {
      debugPrint('SUPABASE ERROR (services): $e');
      state = state.copyWith(error: e.toString());
    }
  }

  Future<void> updateService(ServiceEntity service) async {
    try {
      await _client.from('services').update({
        'name': service.name,
        'category': service.category,
        'price': service.price,
        'is_active': service.isActive,
      }).eq('id', service.id);

      final updated = state.services.map((s) => s.id == service.id ? service : s).toList();
      state = state.copyWith(services: updated);
    } catch (e) {
      debugPrint('SUPABASE ERROR (services): $e');
      state = state.copyWith(error: e.toString());
    }
  }

  Future<void> deleteService(String id) async {
    try {
      await _client.from('services').delete().eq('id', id);
      state = state.copyWith(
        services: state.services.where((s) => s.id != id).toList(),
      );
    } catch (e) {
      debugPrint('SUPABASE ERROR (services): $e');
      state = state.copyWith(error: e.toString());
    }
  }

  Future<void> loadDefaults() async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final defaults = [
        {'name': 'Shirt', 'category': 'Wash & Iron', 'price': 100},
        {'name': 'Pant', 'category': 'Wash & Iron', 'price': 120},
        {'name': 'Shalwar Kameez', 'category': 'Wash & Iron', 'price': 150},
        {'name': 'Coat', 'category': 'Dry Clean', 'price': 300},
        {'name': 'Blanket (Single)', 'category': 'Dry Clean', 'price': 500},
        {'name': 'Blanket (Double)', 'category': 'Dry Clean', 'price': 800},
        {'name': 'Express Delivery (24 hrs)', 'category': 'Smart Add-on', 'price': 200},
        {'name': 'Stain Removal', 'category': 'Smart Add-on', 'price': 100},
        {'name': 'Extra Starch', 'category': 'Smart Add-on', 'price': 50},
      ];

      for (final item in defaults) {
        await _client.from('services').insert({
          'business_id': _businessId,
          'name': item['name'],
          'category': item['category'],
          'price': item['price'],
          'is_active': true,
          'created_at': DateTime.now().toIso8601String(),
        });
      }
      
      await fetchServices();
    } catch (e) {
      debugPrint('SUPABASE ERROR (services): $e');
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  ServiceEntity _fromMap(Map<String, dynamic> data) {
    return ServiceEntity(
      id: data['id'].toString(),
      businessId: data['business_id']?.toString() ?? '',
      branchId: data['branch_id']?.toString(),
      name: data['name'] ?? '',
      category: data['category'] ?? '',
      price: (data['price'] ?? 0).toDouble(),
      isActive: data['is_active'] ?? true,
      createdAt: data['created_at'] != null
          ? DateTime.parse(data['created_at'])
          : DateTime.now(),
    );
  }
}

final serviceProvider = StateNotifierProvider<ServiceListNotifier, ServiceListState>((ref) {
  return ServiceListNotifier(Supabase.instance.client, ref);
});
