import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../shared/widgets/lp_button.dart';
import '../../../businesses/presentation/providers/business_provider.dart';
import '../../domain/entities/coupon_entity.dart';
import '../providers/coupon_provider.dart';

/// Tax, membership discounts, aur coupons — POS billing ki saari settings.
class BillingSettingsScreen extends ConsumerStatefulWidget {
  const BillingSettingsScreen({super.key});

  @override
  ConsumerState<BillingSettingsScreen> createState() =>
      _BillingSettingsScreenState();
}

class _BillingSettingsScreenState extends ConsumerState<BillingSettingsScreen> {
  final _taxCtrl = TextEditingController();
  final _taxLabelCtrl = TextEditingController();
  final _silverCtrl = TextEditingController();
  final _goldCtrl = TextEditingController();
  final _platinumCtrl = TextEditingController();

  bool _saving = false;
  bool _loaded = false;

  @override
  void dispose() {
    _taxCtrl.dispose();
    _taxLabelCtrl.dispose();
    _silverCtrl.dispose();
    _goldCtrl.dispose();
    _platinumCtrl.dispose();
    super.dispose();
  }

  /// Business load hone ke baad ek hi baar fields bharni hain — warna user
  /// ki typing har rebuild pe reset ho jaye.
  void _hydrate() {
    if (_loaded) return;
    final b = ref.read(businessSettingsProvider);
    _taxCtrl.text = _fmt(b.taxPercent);
    _taxLabelCtrl.text = b.taxLabel;
    _silverCtrl.text = _fmt(b.discountSilver);
    _goldCtrl.text = _fmt(b.discountGold);
    _platinumCtrl.text = _fmt(b.discountPlatinum);
    _loaded = true;
  }

  String _fmt(double v) =>
      v.truncateToDouble() == v ? v.toStringAsFixed(0) : v.toString();

  Future<void> _save() async {
    setState(() => _saving = true);

    final error = await ref.read(businessRepositoryProvider).updateSettings(
          taxPercent: double.tryParse(_taxCtrl.text) ?? 0,
          taxLabel: _taxLabelCtrl.text.trim().isEmpty
              ? 'Tax'
              : _taxLabelCtrl.text.trim(),
          discountSilver: double.tryParse(_silverCtrl.text) ?? 0,
          discountGold: double.tryParse(_goldCtrl.text) ?? 0,
          discountPlatinum: double.tryParse(_platinumCtrl.text) ?? 0,
        );

    if (!mounted) return;
    setState(() => _saving = false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(error ?? 'Billing settings save ho gayin'),
        backgroundColor: error != null ? AppColors.error : AppColors.success,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final businessAsync = ref.watch(businessProvider);

    return Scaffold(
      backgroundColor: isDark ? AppColors.bgDark : AppColors.bgLight,
      appBar: AppBar(
        title: const Text('Billing & Tax'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => context.pop(),
        ),
      ),
      body: businessAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Load nahi ho saka: $e')),
        data: (_) {
          _hydrate();
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _sectionCard(
                isDark: isDark,
                title: 'Tax',
                subtitle: 'Har naye order pe apply hoga',
                children: [
                  Row(
                    children: [
                      Expanded(
                        flex: 2,
                        child: _numberField(
                          controller: _taxLabelCtrl,
                          label: 'Label',
                          hint: 'GST / VAT / Tax',
                          isDark: isDark,
                          numeric: false,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _numberField(
                          controller: _taxCtrl,
                          label: 'Percent',
                          hint: '0',
                          suffix: '%',
                          isDark: isDark,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _sectionCard(
                isDark: isDark,
                title: 'Membership Discounts',
                subtitle: 'Customer ka tier chunte hi khud lag jata hai',
                children: [
                  _numberField(
                    controller: _silverCtrl,
                    label: 'Silver',
                    hint: '0',
                    suffix: '%',
                    isDark: isDark,
                  ),
                  const SizedBox(height: 12),
                  _numberField(
                    controller: _goldCtrl,
                    label: 'Gold',
                    hint: '5',
                    suffix: '%',
                    isDark: isDark,
                  ),
                  const SizedBox(height: 12),
                  _numberField(
                    controller: _platinumCtrl,
                    label: 'Platinum',
                    hint: '10',
                    suffix: '%',
                    isDark: isDark,
                  ),
                ],
              ),
              const SizedBox(height: 20),
              LPButton(
                label: _saving ? 'Saving...' : 'Save Settings',
                prefixIcon: Icons.save_rounded,
                onPressed: _saving ? null : _save,
              ),
              const SizedBox(height: 28),
              _CouponSection(isDark: isDark),
              const SizedBox(height: 32),
            ],
          );
        },
      ),
    );
  }

  Widget _sectionCard({
    required bool isDark,
    required String title,
    required String subtitle,
    required List<Widget> children,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
            color: isDark ? AppColors.borderDark : AppColors.borderLight),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: AppTextStyles.cardTitle.copyWith(
                color:
                    isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
              )),
          Text(subtitle,
              style: AppTextStyles.bodySmall.copyWith(
                color: isDark
                    ? AppColors.textSecondaryDark
                    : AppColors.textSecondaryLight,
              )),
          const SizedBox(height: 16),
          ...children,
        ],
      ),
    );
  }

  Widget _numberField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required bool isDark,
    String? suffix,
    bool numeric = true,
  }) {
    return TextField(
      controller: controller,
      keyboardType: numeric
          ? const TextInputType.numberWithOptions(decimal: true)
          : TextInputType.text,
      style: AppTextStyles.bodyMedium.copyWith(
        color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
      ),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        suffixText: suffix,
        isDense: true,
        filled: true,
        fillColor: isDark ? AppColors.surfaceDark2 : AppColors.surfaceLight2,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
              color: isDark ? AppColors.borderDark : AppColors.borderLight),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      ),
    );
  }
}

// ─── Coupons ────────────────────────────────────────────────────────────────

class _CouponSection extends ConsumerWidget {
  const _CouponSection({required this.isDark});

  final bool isDark;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final couponsAsync = ref.watch(couponListProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text('Coupons',
                style: AppTextStyles.titleMedium.copyWith(
                  color: isDark
                      ? AppColors.textPrimaryDark
                      : AppColors.textPrimaryLight,
                )),
            const Spacer(),
            TextButton.icon(
              onPressed: () => _showCreateSheet(context, ref),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('New'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        couponsAsync.when(
          loading: () => const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (e, _) => Text('Coupons load nahi huye: $e',
              style: AppTextStyles.bodySmall.copyWith(color: AppColors.error)),
          data: (coupons) {
            if (coupons.isEmpty) {
              return Container(
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                      color: isDark
                          ? AppColors.borderDark
                          : AppColors.borderLight),
                ),
                child: Column(
                  children: [
                    const Icon(Icons.local_offer_outlined,
                        size: 36, color: AppColors.primary),
                    const SizedBox(height: 10),
                    Text('Abhi koi coupon nahi hai',
                        style: AppTextStyles.bodyMedium.copyWith(
                          color: isDark
                              ? AppColors.textSecondaryDark
                              : AppColors.textSecondaryLight,
                        )),
                  ],
                ),
              );
            }

            return Column(
              children: coupons
                  .map((c) => _couponTile(context, ref, c))
                  .toList(),
            );
          },
        ),
      ],
    );
  }

  Widget _couponTile(BuildContext context, WidgetRef ref, CouponEntity coupon) {
    final expired = coupon.validUntil != null &&
        DateTime.now().isAfter(coupon.validUntil!);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: coupon.isActive && !expired
              ? AppColors.success.withValues(alpha: 0.4)
              : (isDark ? AppColors.borderDark : AppColors.borderLight),
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.local_offer_rounded,
                color: AppColors.primary, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(coupon.code,
                        style: AppTextStyles.labelMedium.copyWith(
                          color: isDark
                              ? AppColors.textPrimaryDark
                              : AppColors.textPrimaryLight,
                        )),
                    const SizedBox(width: 8),
                    Text(coupon.label,
                        style: AppTextStyles.labelSmall
                            .copyWith(color: AppColors.success)),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  [
                    if (coupon.minOrderTotal > 0)
                      'Min Rs. ${coupon.minOrderTotal.toStringAsFixed(0)}',
                    if (coupon.usageLimit != null)
                      'Used ${coupon.usedCount}/${coupon.usageLimit}'
                    else
                      'Used ${coupon.usedCount}',
                    if (coupon.validUntil != null)
                      'Till ${DateFormat('d MMM').format(coupon.validUntil!)}',
                    if (expired) 'EXPIRED',
                  ].join(' · '),
                  style: AppTextStyles.bodySmall.copyWith(
                    color: expired
                        ? AppColors.error
                        : (isDark
                            ? AppColors.textSecondaryDark
                            : AppColors.textSecondaryLight),
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: coupon.isActive,
            onChanged: (v) async {
              await ref.read(couponRepositoryProvider).setActive(coupon.id, v);
              ref.invalidate(couponListProvider);
            },
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline_rounded, size: 20),
            color: AppColors.error,
            onPressed: () async {
              await ref.read(couponRepositoryProvider).delete(coupon.id);
              ref.invalidate(couponListProvider);
            },
          ),
        ],
      ),
    );
  }

  void _showCreateSheet(BuildContext context, WidgetRef ref) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const _CreateCouponSheet(),
    );
  }
}

class _CreateCouponSheet extends ConsumerStatefulWidget {
  const _CreateCouponSheet();

  @override
  ConsumerState<_CreateCouponSheet> createState() => _CreateCouponSheetState();
}

class _CreateCouponSheetState extends ConsumerState<_CreateCouponSheet> {
  final _codeCtrl = TextEditingController();
  final _valueCtrl = TextEditingController();
  final _minCtrl = TextEditingController();
  final _maxCtrl = TextEditingController();
  final _limitCtrl = TextEditingController();

  CouponDiscountType _type = CouponDiscountType.percent;
  DateTime? _validUntil;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _codeCtrl.dispose();
    _valueCtrl.dispose();
    _minCtrl.dispose();
    _maxCtrl.dispose();
    _limitCtrl.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    final value = double.tryParse(_valueCtrl.text) ?? 0;
    if (_codeCtrl.text.trim().isEmpty) {
      setState(() => _error = 'Code likhein');
      return;
    }
    if (value <= 0) {
      setState(() => _error = 'Discount value likhein');
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });

    final error = await ref.read(couponRepositoryProvider).create(
          code: _codeCtrl.text,
          type: _type,
          value: value,
          minOrderTotal: double.tryParse(_minCtrl.text) ?? 0,
          maxDiscount: double.tryParse(_maxCtrl.text),
          usageLimit: int.tryParse(_limitCtrl.text),
          validUntil: _validUntil,
        );

    if (!mounted) return;

    if (error != null) {
      setState(() {
        _saving = false;
        _error = error;
      });
      return;
    }

    ref.invalidate(couponListProvider);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: isDark ? AppColors.borderDark : AppColors.borderLight,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text('New Coupon',
                style: AppTextStyles.titleMedium.copyWith(
                  color: isDark
                      ? AppColors.textPrimaryDark
                      : AppColors.textPrimaryLight,
                )),
            const SizedBox(height: 16),

            TextField(
              controller: _codeCtrl,
              textCapitalization: TextCapitalization.characters,
              decoration: const InputDecoration(
                labelText: 'Code',
                hintText: 'WELCOME10',
              ),
            ),
            const SizedBox(height: 14),

            SegmentedButton<CouponDiscountType>(
              segments: const [
                ButtonSegment(
                  value: CouponDiscountType.percent,
                  label: Text('Percent'),
                  icon: Icon(Icons.percent_rounded, size: 16),
                ),
                ButtonSegment(
                  value: CouponDiscountType.fixed,
                  label: Text('Fixed'),
                  icon: Icon(Icons.money_rounded, size: 16),
                ),
              ],
              selected: {_type},
              onSelectionChanged: (s) => setState(() => _type = s.first),
            ),
            const SizedBox(height: 14),

            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _valueCtrl,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                      labelText: 'Value',
                      suffixText:
                          _type == CouponDiscountType.percent ? '%' : 'Rs.',
                    ),
                  ),
                ),
                if (_type == CouponDiscountType.percent) ...[
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      controller: _maxCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Max discount',
                        hintText: 'optional',
                        prefixText: 'Rs. ',
                      ),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 14),

            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _minCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Min order',
                      hintText: '0',
                      prefixText: 'Rs. ',
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: _limitCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Usage limit',
                      hintText: 'unlimited',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            InkWell(
              onTap: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: DateTime.now().add(const Duration(days: 30)),
                  firstDate: DateTime.now(),
                  lastDate: DateTime.now().add(const Duration(days: 365 * 3)),
                );
                if (picked != null) setState(() => _validUntil = picked);
              },
              child: InputDecorator(
                decoration: const InputDecoration(labelText: 'Valid until'),
                child: Text(
                  _validUntil == null
                      ? 'No expiry'
                      : DateFormat('d MMM yyyy').format(_validUntil!),
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: isDark
                        ? AppColors.textPrimaryDark
                        : AppColors.textPrimaryLight,
                  ),
                ),
              ),
            ),

            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(_error!,
                  style: AppTextStyles.bodySmall
                      .copyWith(color: AppColors.error)),
            ],

            const SizedBox(height: 20),
            LPButton(
              label: _saving ? 'Creating...' : 'Create Coupon',
              onPressed: _saving ? null : _create,
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }
}
