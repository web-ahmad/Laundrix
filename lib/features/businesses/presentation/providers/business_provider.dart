import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../auth/presentation/providers/auth_provider.dart';
import '../../domain/entities/business_entity.dart';

/// Logged-in user ka business — tax %, currency, membership discounts,
/// aur invoice header ki tafseelat.
///
/// POS aur invoice dono is pe depend karte hain, is liye ye load hone tak
/// screens ko [BusinessEntity] ka default use karna chahiye.
final businessProvider = FutureProvider<BusinessEntity>((ref) async {
  final businessId = ref.watch(currentBusinessIdProvider);

  try {
    final data = await Supabase.instance.client
        .from('businesses')
        .select()
        .eq('id', businessId)
        .maybeSingle();

    if (data == null) {
      return BusinessEntity(id: businessId, name: 'My Laundry');
    }
    return BusinessEntity.fromMap(data);
  } catch (_) {
    // Migration abhi na chali ho ya offline ho — POS band nahi hona chahiye.
    return BusinessEntity(id: businessId, name: 'My Laundry');
  }
});

/// Business settings update karne ke liye.
class BusinessRepository {
  BusinessRepository(this._ref);

  final Ref _ref;

  /// Kamyabi pe `null`, warna error message.
  Future<String?> updateSettings({
    String? name,
    String? address,
    String? phone,
    double? taxPercent,
    String? taxLabel,
    double? discountSilver,
    double? discountGold,
    double? discountPlatinum,
    String? invoiceFooter,
    String? receiptFooter,
  }) async {
    final updates = <String, dynamic>{};
    void put(String key, dynamic value) {
      if (value != null) updates[key] = value;
    }

    put('name', name);
    put('address', address);
    put('phone', phone);
    put('tax_percent', taxPercent);
    put('tax_label', taxLabel);
    put('discount_silver', discountSilver);
    put('discount_gold', discountGold);
    put('discount_platinum', discountPlatinum);
    put('invoice_footer', invoiceFooter);
    put('receipt_footer', receiptFooter);

    if (updates.isEmpty) return null;

    try {
      await Supabase.instance.client
          .from('businesses')
          .update(updates)
          .eq('id', _ref.read(currentBusinessIdProvider));

      // POS ka tax turant update ho jaye.
      _ref.invalidate(businessProvider);
      return null;
    } catch (e) {
      return e.toString();
    }
  }
}

final businessRepositoryProvider =
    Provider<BusinessRepository>(BusinessRepository.new);

/// Sync access — jab tak load na ho, safe defaults.
final businessSettingsProvider = Provider<BusinessEntity>((ref) {
  final async = ref.watch(businessProvider);
  return async.maybeWhen(
    data: (b) => b,
    orElse: () => BusinessEntity(
      id: ref.watch(currentBusinessIdProvider),
      name: 'My Laundry',
    ),
  );
});

/// Super Admin ke liye saari businesses fetch karne ka provider.
final allBusinessesProvider = FutureProvider<List<BusinessEntity>>((ref) async {
  try {
    final data = await Supabase.instance.client
        .from('businesses')
        .select()
        .order('created_at', ascending: false);

    return (data as List).map((e) => BusinessEntity.fromMap(e)).toList();
  } catch (_) {
    return [];
  }
});

/// Business ko suspend ya bahaal karna — sirf Super Admin ke liye.
///
/// Kamyabi pe `null`, warna error message.
final toggleBusinessActiveProvider =
    Provider<Future<String?> Function(String, bool)>((ref) {
  return (String businessId, bool isActive) async {
    try {
      await Supabase.instance.client
          .from('businesses')
          .update({'is_active': isActive}).eq('id', businessId);

      ref.invalidate(allBusinessesProvider);
      ref.invalidate(businessProvider);
      return null;
    } catch (e) {
      return e.toString();
    }
  };
});
