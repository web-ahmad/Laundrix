import 'package:equatable/equatable.dart';

import '../../../customers/domain/entities/customer_entity.dart';

/// Business ki settings — POS billing aur invoice dono isi se chalte hain.
class BusinessEntity extends Equatable {
  final String id;
  final String name;
  final String? legalName;
  final String? phone;
  final String? email;
  final String? address;
  final String? logoUrl;
  final String currency;

  /// Tax % (0 = tax band).
  final double taxPercent;

  /// Invoice pe kya likha jaye — 'GST', 'VAT', 'Sales Tax' etc.
  final String taxLabel;

  /// true = prices mein tax pehle se shamil hai.
  final bool taxInclusive;

  final double discountSilver;
  final double discountGold;
  final double discountPlatinum;

  final String? invoiceFooter;
  final String? receiptFooter;

  /// Business chal raha hai ya suspend hai. Super Admin isay toggle karta hai.
  final bool isActive;

  const BusinessEntity({
    required this.id,
    required this.name,
    this.legalName,
    this.phone,
    this.email,
    this.address,
    this.logoUrl,
    this.currency = 'PKR',
    this.taxPercent = 0,
    this.taxLabel = 'Tax',
    this.taxInclusive = false,
    this.discountSilver = 0,
    this.discountGold = 5,
    this.discountPlatinum = 10,
    this.invoiceFooter,
    this.receiptFooter,
    this.isActive = true,
  });

  /// Customer ke membership tier ka discount %.
  double membershipDiscountPercent(MembershipTier? tier) {
    switch (tier) {
      case MembershipTier.gold:
        return discountGold;
      case MembershipTier.platinum:
        return discountPlatinum;
      case MembershipTier.silver:
        return discountSilver;
      case null:
        return 0;
    }
  }

  factory BusinessEntity.fromMap(Map<String, dynamic> data) {
    double num_(dynamic v, [double fallback = 0]) =>
        (v as num?)?.toDouble() ?? fallback;

    return BusinessEntity(
      id: data['id'].toString(),
      name: data['name'] ?? 'My Laundry',
      legalName: data['legal_name'],
      phone: data['phone'],
      email: data['email'],
      address: data['address'],
      logoUrl: data['logo_url'],
      currency: data['currency'] ?? 'PKR',
      taxPercent: num_(data['tax_percent']),
      taxLabel: data['tax_label'] ?? 'Tax',
      taxInclusive: data['tax_inclusive'] ?? false,
      discountSilver: num_(data['discount_silver']),
      discountGold: num_(data['discount_gold'], 5),
      discountPlatinum: num_(data['discount_platinum'], 10),
      invoiceFooter: data['invoice_footer'],
      receiptFooter: data['receipt_footer'],
      isActive: data['is_active'] ?? true,
    );
  }

  @override
  List<Object?> get props => [
        id,
        name,
        currency,
        taxPercent,
        taxLabel,
        taxInclusive,
        discountSilver,
        discountGold,
        discountPlatinum,
        isActive,
      ];
}
