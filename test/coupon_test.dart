import 'package:flutter_test/flutter_test.dart';
import 'package:laundrypro/features/settings/domain/entities/coupon_entity.dart';

void main() {
  CouponEntity coupon({
    double value = 10,
    double? cap,
    CouponDiscountType type = CouponDiscountType.percent,
  }) =>
      CouponEntity(
        id: 'one',
        businessId: 'shop',
        code: 'SAVE',
        value: value,
        type: type,
        maxDiscount: cap,
      );

  test('percentage discounts respect the maximum', () {
    final offer = coupon(cap: 50);
    expect(offer.discountFor(200), 20);
    expect(offer.discountFor(800), 50);
  });

  test('fixed discounts cannot exceed the basket', () {
    final offer = coupon(type: CouponDiscountType.fixed, value: 150);
    expect(offer.discountFor(100), 100);
    expect(offer.discountFor(200), 150);
  });

  test('invalid numbers never grant a discount', () {
    for (final n in [double.nan, double.infinity, -1.0, 0.0]) {
      expect(coupon().discountFor(n), 0);
      expect(coupon(value: n).discountFor(100), 0);
      expect(coupon(cap: n).discountFor(100), 0);
    }
  });

  test('start, end and minimum order are inclusive', () {
    final start = DateTime.utc(2026, 1, 1);
    final end = DateTime.utc(2026, 1, 2);
    final offer = CouponEntity(
      id: 'two',
      businessId: 'shop',
      code: 'DAY',
      validFrom: start,
      validUntil: end,
      minOrderTotal: 500,
    );
    const tick = Duration(seconds: 1);
    expect(offer.validationError(500, now: start), isNull);
    expect(offer.validationError(500, now: end), isNull);
    expect(offer.validationError(499, now: start), isNotNull);
    expect(offer.validationError(500, now: start.subtract(tick)), isNotNull);
    expect(offer.validationError(500, now: end.add(tick)), isNotNull);
  });

  test('exhausted coupon cannot be redeemed', () {
    final offer = CouponEntity.fromMap({
      'id': 'three',
      'code': 'ONCE',
      'usage_limit': 1,
      'used_count': 1,
      'is_active': true,
    });
    expect(offer.validationError(100), isNotNull);
  });
}
