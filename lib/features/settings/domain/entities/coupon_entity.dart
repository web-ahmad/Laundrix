import 'package:equatable/equatable.dart';

enum CouponDiscountType { percent, fixed }

/// Coupon apply karne ka nateeja.
class CouponResult {
  final CouponEntity? coupon;
  final double discount;
  final String? error;

  const CouponResult._({this.coupon, this.discount = 0, this.error});

  factory CouponResult.success(CouponEntity coupon, double discount) =>
      CouponResult._(coupon: coupon, discount: discount);

  factory CouponResult.failure(String error) => CouponResult._(error: error);

  bool get isValid => error == null && coupon != null;
}

class CouponEntity extends Equatable {
  final String id;
  final String businessId;
  final String? branchId;
  final String code;
  final String? description;
  final CouponDiscountType type;
  final double value;
  final double minOrderTotal;
  final double? maxDiscount;
  final DateTime? validFrom;
  final DateTime? validUntil;
  final int? usageLimit;
  final int usedCount;
  final int? perCustomerLimit;
  final bool isActive;

  const CouponEntity({
    required this.id,
    required this.businessId,
    this.branchId,
    required this.code,
    this.description,
    this.type = CouponDiscountType.percent,
    this.value = 0,
    this.minOrderTotal = 0,
    this.maxDiscount,
    this.validFrom,
    this.validUntil,
    this.usageLimit,
    this.usedCount = 0,
    this.perCustomerLimit,
    this.isActive = true,
  });

  /// Coupon is order pe lag sakta hai ya nahi — wajah ke saath.
  ///
  /// `null` return ka matlab: sab theek hai.
  String? validationError(double orderSubtotal, {DateTime? now}) {
    final at = now ?? DateTime.now();

    if (!isActive) return 'Ye coupon band hai';
    if (validFrom != null && at.isBefore(validFrom!)) {
      return 'Ye coupon abhi shuru nahi hua';
    }
    if (validUntil != null && at.isAfter(validUntil!)) {
      return 'Is coupon ki tareekh guzar chuki hai';
    }
    if (usageLimit != null && usedCount >= usageLimit!) {
      return 'Is coupon ki limit khatam ho chuki hai';
    }
    if (orderSubtotal < minOrderTotal) {
      return 'Kam se kam Rs. ${minOrderTotal.toStringAsFixed(0)} ka order zaroori hai';
    }
    return null;
  }

  /// Discount ki raqam — cap aur order total dono ka khayal rakhte hue.
  double discountFor(double amount) {
    if (!amount.isFinite || amount <= 0 || !value.isFinite || value <= 0) {
      return 0;
    }
    if (type == CouponDiscountType.percent &&
        maxDiscount != null &&
        !maxDiscount!.isFinite) {
      return 0;
    }

    double discount;
    if (type == CouponDiscountType.percent) {
      discount = amount * (value / 100);
      if (maxDiscount != null && discount > maxDiscount!) {
        discount = maxDiscount!;
      }
    } else {
      discount = value;
    }

    // Discount kabhi order se bara nahi ho sakta.
    return discount.clamp(0, amount).toDouble();
  }

  String get label => type == CouponDiscountType.percent
      ? '${value.toStringAsFixed(value.truncateToDouble() == value ? 0 : 1)}% off'
      : 'Rs. ${value.toStringAsFixed(0)} off';

  factory CouponEntity.fromMap(Map<String, dynamic> data) {
    return CouponEntity(
      id: data['id'].toString(),
      businessId: data['business_id']?.toString() ?? '',
      branchId: data['branch_id']?.toString(),
      code: data['code'] ?? '',
      description: data['description'],
      type: data['discount_type'] == 'fixed'
          ? CouponDiscountType.fixed
          : CouponDiscountType.percent,
      value: (data['value'] as num?)?.toDouble() ?? 0,
      minOrderTotal: (data['min_order_total'] as num?)?.toDouble() ?? 0,
      maxDiscount: (data['max_discount'] as num?)?.toDouble(),
      validFrom: data['valid_from'] != null
          ? DateTime.parse(data['valid_from'])
          : null,
      validUntil: data['valid_until'] != null
          ? DateTime.parse(data['valid_until'])
          : null,
      usageLimit: data['usage_limit'],
      usedCount: data['used_count'] ?? 0,
      perCustomerLimit: data['per_customer_limit'],
      isActive: data['is_active'] ?? true,
    );
  }

  @override
  List<Object?> get props => [id, code, type, value, isActive];
}
