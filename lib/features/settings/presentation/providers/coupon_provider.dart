import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../auth/presentation/providers/auth_provider.dart';
import '../../domain/entities/coupon_entity.dart';

class CouponRepository {
  CouponRepository(this._ref);

  final Ref _ref;

  SupabaseClient get _client => Supabase.instance.client;

  /// Code check kar ke discount nikalta hai.
  ///
  /// Ye sirf pre-check hai — asal usage count DB ke `redeem_coupon()` se
  /// atomically barhta hai, taake do cashier ek hi waqt aakhri coupon na laga sakein.
  Future<CouponResult> validate(String code, double subtotal) async {
    final trimmed = code.trim();
    if (trimmed.isEmpty) return CouponResult.failure('Coupon code likhein');

    try {
      final data = await _client
          .from('coupons')
          .select()
          .eq('business_id', _ref.read(currentBusinessIdProvider))
          .ilike('code', trimmed)
          .maybeSingle();

      if (data == null) return CouponResult.failure('Coupon code ghalat hai');

      final coupon = CouponEntity.fromMap(data);

      // Branch-specific coupon dosre branch pe na chale.
      final branch = _ref.read(currentBranchIdProvider);
      if (coupon.branchId != null && branch != null && coupon.branchId != branch) {
        return CouponResult.failure('Ye coupon is branch pe nahi chalta');
      }

      final error = coupon.validationError(subtotal);
      if (error != null) return CouponResult.failure(error);

      final discount = coupon.discountFor(subtotal);
      if (discount <= 0) {
        return CouponResult.failure('Is order pe koi discount nahi banta');
      }

      return CouponResult.success(coupon, discount);
    } catch (e) {
      return CouponResult.failure('Coupon check nahi ho saka: $e');
    }
  }

  /// Order ban jane ke baad coupon ko atomically redeem karta hai.
  /// `false` ka matlab coupon dermiyan mein khatam ho gaya.
  Future<bool> redeem({
    required String couponId,
    required String orderId,
    String? customerId,
    required double amount,
  }) async {
    try {
      final result = await _client.rpc('redeem_coupon', params: {
        'p_coupon_id': couponId,
        'p_order_id': orderId,
        'p_customer_id': customerId,
        'p_amount': amount,
      });
      return result == true;
    } catch (_) {
      return false;
    }
  }

  Future<List<CouponEntity>> list() async {
    final data = await _client
        .from('coupons')
        .select()
        .eq('business_id', _ref.read(currentBusinessIdProvider))
        .order('created_at', ascending: false);
    return (data as List).map((e) => CouponEntity.fromMap(e)).toList();
  }

  /// Kamyabi pe `null`, warna error message.
  Future<String?> create({
    required String code,
    required CouponDiscountType type,
    required double value,
    double minOrderTotal = 0,
    double? maxDiscount,
    DateTime? validUntil,
    int? usageLimit,
    int? perCustomerLimit,
    String? description,
  }) async {
    try {
      await _client.from('coupons').insert({
        'business_id': _ref.read(currentBusinessIdProvider),
        'code': code.trim().toUpperCase(),
        'description': description,
        'discount_type': type == CouponDiscountType.fixed ? 'fixed' : 'percent',
        'value': value,
        'min_order_total': minOrderTotal,
        'max_discount': maxDiscount,
        'valid_until': validUntil?.toIso8601String(),
        'usage_limit': usageLimit,
        'per_customer_limit': perCustomerLimit,
        'is_active': true,
      });
      return null;
    } on PostgrestException catch (e) {
      // Unique index (business_id, upper(code))
      if (e.code == '23505') return 'Ye coupon code pehle se mojood hai';
      return e.message;
    } catch (e) {
      return e.toString();
    }
  }

  Future<String?> setActive(String couponId, bool isActive) async {
    try {
      await _client
          .from('coupons')
          .update({'is_active': isActive}).eq('id', couponId);
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  Future<String?> delete(String couponId) async {
    try {
      await _client.from('coupons').delete().eq('id', couponId);
      return null;
    } catch (e) {
      return e.toString();
    }
  }
}

final couponRepositoryProvider = Provider<CouponRepository>(CouponRepository.new);

final couponListProvider = FutureProvider<List<CouponEntity>>((ref) {
  return ref.watch(couponRepositoryProvider).list();
});
