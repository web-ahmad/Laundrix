import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../inventory/domain/entities/supplier_entity.dart';
import '../../../inventory/presentation/providers/supplier_provider.dart';
import '../../domain/entities/workforce_entities.dart';

/// Bahar ke washer/dhobi — inhein maal bhej kar wapas liya jata hai.
///
/// Ye `suppliers` table hi use karte hain (`supplier_type = 'service'`), taake
/// vendor dues ka hisab material suppliers ke saath ek hi jagah rahe.
class VendorWorkRepository {
  VendorWorkRepository(this._ref);

  final Ref _ref;

  SupabaseClient get _client => Supabase.instance.client;
  String get _businessId => _ref.read(currentBusinessIdProvider);

  // ── Service vendors ─────────────────────────────────────────────────────

  Future<List<SupplierEntity>> listVendors() async {
    final all = await _ref.read(supplierRepositoryProvider).list();
    // Type ka filter yahan hota hai taake supplier list ek hi query se aaye.
    final rows = await _client
        .from('suppliers')
        .select('id')
        .eq('business_id', _businessId)
        .eq('supplier_type', 'service');

    final serviceIds =
        (rows as List).map((r) => r['id'].toString()).toSet();

    return all.where((s) => serviceIds.contains(s.id)).toList();
  }

  Future<String?> createVendor({
    required String name,
    String? phone,
    String? address,
    String? paymentTerms,
  }) async {
    try {
      await _client.from('suppliers').insert({
        'business_id': _businessId,
        'name': name.trim(),
        'phone': phone,
        'whatsapp': phone,
        'address': address,
        'payment_terms': paymentTerms,
        'supplier_type': 'service',
      });
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  // ── Vendor rate list ────────────────────────────────────────────────────

  Future<List<PieceRateEntity>> vendorRates(String supplierId) async {
    final data = await _client
        .from('vendor_rates')
        .select()
        .eq('supplier_id', supplierId)
        .eq('is_active', true)
        .order('garment_category');

    // vendor_rates ka shape piece_rates jaisa hai, isi entity se kaam chal jata hai.
    return (data as List)
        .map((e) => PieceRateEntity.fromMap({
              ...e as Map<String, dynamic>,
              'employee_id': null,
            }))
        .toList();
  }

  Future<String?> setVendorRate({
    required String supplierId,
    required String garmentCategory,
    required String workType,
    required double rate,
  }) async {
    try {
      await _client.from('vendor_rates').upsert({
        'business_id': _businessId,
        'supplier_id': supplierId,
        'garment_category': garmentCategory,
        'work_type': workType,
        'rate': rate,
        'is_active': true,
      }, onConflict: 'supplier_id,garment_category,work_type');
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  // ── Work slips ──────────────────────────────────────────────────────────

  Future<List<VendorWorkSlipEntity>> listSlips() async {
    final data = await _client
        .from('vendor_work_slips')
        .select('*, suppliers(name), vendor_work_slip_items(*)')
        .eq('business_id', _businessId)
        .order('created_at', ascending: false)
        .limit(100);

    return (data as List)
        .map((e) => VendorWorkSlipEntity.fromMap(e))
        .toList();
  }

  Future<String?> createSlip({
    required String supplierId,
    required List<WorkSlipItem> items,
    DateTime? expectedReturn,
    String? notes,
  }) async {
    if (items.isEmpty) return 'Kam se kam ek item add karein';

    try {
      final total = items.fold(0.0, (sum, i) => sum + i.total);

      final slip = await _client
          .from('vendor_work_slips')
          .insert({
            'business_id': _businessId,
            'branch_id': _ref.read(currentBranchIdProvider),
            'supplier_id': supplierId,
            'status': 'sent',
            'expected_return': expectedReturn?.toIso8601String(),
            'total_amount': total,
            'notes': notes,
            'created_by': _ref.read(currentUserProvider)?.id,
          })
          .select()
          .single();

      await _client.from('vendor_work_slip_items').insert(
            items
                .map((i) => {
                      'slip_id': slip['id'].toString(),
                      'garment_category': i.garmentCategory,
                      'work_type': i.workType,
                      'quantity': i.quantity,
                      'rate': i.rate,
                      'total': i.total,
                    })
                .toList(),
          );

      return null;
    } catch (e) {
      return e.toString();
    }
  }

  /// Maal wapas aa gaya. Slip 'returned' hote hi vendor ka due barh jata hai
  /// (supplier_balances view returned/partial slips ginta hai).
  Future<String?> markReturned(String slipId) async {
    try {
      await _client.from('vendor_work_slips').update({
        'status': 'returned',
        'returned_at': DateTime.now().toIso8601String(),
      }).eq('id', slipId);

      // Vendor dues badal gaye.
      _ref.invalidate(supplierListProvider);
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  Future<String?> cancelSlip(String slipId) async {
    try {
      await _client
          .from('vendor_work_slips')
          .update({'status': 'cancelled'}).eq('id', slipId);
      return null;
    } catch (e) {
      return e.toString();
    }
  }
}

final vendorWorkRepositoryProvider =
    Provider<VendorWorkRepository>(VendorWorkRepository.new);

final serviceVendorListProvider = FutureProvider<List<SupplierEntity>>((ref) {
  return ref.watch(vendorWorkRepositoryProvider).listVendors();
});

final vendorWorkSlipListProvider =
    FutureProvider<List<VendorWorkSlipEntity>>((ref) {
  return ref.watch(vendorWorkRepositoryProvider).listSlips();
});

final vendorRatesProvider =
    FutureProvider.family<List<PieceRateEntity>, String>((ref, supplierId) {
  return ref.watch(vendorWorkRepositoryProvider).vendorRates(supplierId);
});
