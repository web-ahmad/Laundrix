// lib/features/orders/presentation/screens/online_order_scheduling_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../shared/widgets/lp_button.dart';
import '../../../businesses/presentation/providers/business_provider.dart';
import '../../../customers/domain/entities/customer_entity.dart';
import '../../../customers/presentation/providers/customer_portal_provider.dart';
import '../../../settings/domain/entities/item_entity.dart';
import '../../../settings/presentation/providers/catalog_provider.dart';

/// Customer khud order deta hai.
///
/// Pehle ye screen sirf "Order Placed Successfully" ka dialog dikhati thi aur
/// order kahin save nahi hota tha — customer samajhta ke order chala gaya,
/// shop ko kuch pata na chalta. Ab `place_online_order()` RPC se banta hai,
/// jahan qeemat server par ginti jati hai.
class OnlineOrderSchedulingScreen extends ConsumerStatefulWidget {
  const OnlineOrderSchedulingScreen({super.key, required this.branchId});

  final String branchId;

  @override
  ConsumerState<OnlineOrderSchedulingScreen> createState() =>
      _OnlineOrderSchedulingScreenState();
}

class _CartLine {
  _CartLine({
    required this.service,
    required this.garment,
    required this.unitPrice,
  });

  final String service;
  final String garment;
  final double unitPrice;
  int quantity = 1;

  double get total => unitPrice * quantity;
}

class _OnlineOrderSchedulingScreenState
    extends ConsumerState<OnlineOrderSchedulingScreen> {
  final _addressCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();

  final List<_CartLine> _lines = [];

  DateTime? _pickupDate;
  String? _pickupSlot;
  DateTime? _deliveryDate;

  bool _placing = false;
  String? _error;

  static const _slots = [
    '9:00 AM – 12:00 PM',
    '12:00 PM – 3:00 PM',
    '3:00 PM – 6:00 PM',
    '6:00 PM – 9:00 PM',
  ];

  static final _dateFmt = DateFormat('EEE, d MMM');

  @override
  void initState() {
    super.initState();
    // Kal pickup, parso delivery — sab se aam soorat.
    final tomorrow = DateTime.now().add(const Duration(days: 1));
    _pickupDate = DateTime(tomorrow.year, tomorrow.month, tomorrow.day);
    _deliveryDate = _pickupDate!.add(const Duration(days: 2));
    _pickupSlot = _slots.first;
  }

  @override
  void dispose() {
    _addressCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  double get _subtotal => _lines.fold(0.0, (s, l) => s + l.total);
  int get _pieces => _lines.fold(0, (s, l) => s + l.quantity);

  // ── Place order ───────────────────────────────────────────────────────────
  Future<void> _placeOrder() async {
    if (_lines.isEmpty) {
      setState(() => _error = 'Kam se kam ek item add karein');
      return;
    }
    if (_pickupDate == null || _pickupSlot == null) {
      setState(() => _error = 'Pickup ki tareekh aur waqt chunein');
      return;
    }
    if (_addressCtrl.text.trim().isEmpty) {
      setState(() => _error = 'Pickup ka pata likhein');
      return;
    }

    setState(() {
      _placing = true;
      _error = null;
    });

    final result =
        await ref.read(customerOrderActionsProvider).placeOrder(
              branchId: widget.branchId,
              serviceType: _lines.first.service,
              items: _lines
                  .map((l) => {
                        'category': l.service,
                        'service_type': l.garment,
                        'quantity': l.quantity,
                        'unit_price': l.unitPrice,
                      })
                  .toList(),
              pickupDate: _pickupDate!,
              pickupSlot: _pickupSlot!,
              deliveryDate: _deliveryDate,
              address: _addressCtrl.text.trim(),
              notes: _notesCtrl.text.trim().isEmpty
                  ? null
                  : _notesCtrl.text.trim(),
            );

    if (!mounted) return;

    if (result.error != null || result.orderId == null) {
      setState(() {
        _placing = false;
        _error = result.error ?? 'Order place nahi hua';
      });
      return;
    }

    // Seedha tracking pe — customer ko foran nazar aaye ke order lag gaya.
    context.pushReplacement('/customer/track/${result.orderId}');
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    // Wohi catalog jo POS aur Services & Pricing screen use karte hain —
    // pehle ye alag `services` table parhta tha, is liye shop aur customer
    // ko alag alag qeematein nazar aati thin.
    final catalog = ref.watch(catalogProvider);
    final business = ref.watch(businessSettingsProvider);
    final profile = ref.watch(myCustomerProfileProvider).valueOrNull;

    // Pehli baar pata khud bhar dete hain.
    if (_addressCtrl.text.isEmpty && (profile?.address ?? '').isNotEmpty) {
      _addressCtrl.text = profile!.address!;
    }

    final memberPct =
        business.membershipDiscountPercent(profile?.membershipTier);
    final memberDiscount = _subtotal * (memberPct / 100);
    final taxable = _subtotal - memberDiscount;
    final tax = taxable * (business.taxPercent / 100);
    final total = taxable + tax;

    return Scaffold(
      backgroundColor: isDark ? AppColors.bgDark : AppColors.bgLight,
      appBar: AppBar(title: const Text('Naya Order')),
      bottomNavigationBar: _bottomBar(total, isDark),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: [
          _stepLabel('1', 'Kya bhejna hai', isDark),
          const SizedBox(height: 10),
          _itemPicker(catalog, isDark),
          if (_lines.isNotEmpty) ...[
            const SizedBox(height: 12),
            _cartCard(isDark),
          ],
          const SizedBox(height: 24),

          _stepLabel('2', 'Pickup kab', isDark),
          const SizedBox(height: 10),
          _scheduleCard(isDark),
          const SizedBox(height: 24),

          _stepLabel('3', 'Pata aur hidayat', isDark),
          const SizedBox(height: 10),
          _addressCard(isDark),
          const SizedBox(height: 24),

          if (_lines.isNotEmpty) ...[
            _estimateCard(
              memberPct: memberPct,
              memberDiscount: memberDiscount,
              tax: tax,
              taxPercent: business.taxPercent,
              total: total,
              tier: profile?.membershipTier,
              isDark: isDark,
            ),
            const SizedBox(height: 16),
          ],

          if (_error != null)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.error.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  const Icon(Icons.error_outline_rounded,
                      color: AppColors.error, size: 18),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(_error!,
                        style: AppTextStyles.bodySmall
                            .copyWith(color: AppColors.error)),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _stepLabel(String number, String text, bool isDark) {
    return Row(
      children: [
        Container(
          width: 24,
          height: 24,
          alignment: Alignment.center,
          decoration: const BoxDecoration(
            color: AppColors.primary,
            shape: BoxShape.circle,
          ),
          child: Text(number,
              style: AppTextStyles.labelSmall.copyWith(color: Colors.white)),
        ),
        const SizedBox(width: 10),
        Text(text,
            style: AppTextStyles.titleSmall.copyWith(
              color:
                  isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
            )),
      ],
    );
  }

  // ── Items ─────────────────────────────────────────────────────────────────
  Widget _itemPicker(CatalogState catalog, bool isDark) {
    // Is branch ki qeemat lagi hui items hi dikhani hain — jin ka rate set
    // nahi, un ka total ghalat banega.
    final priced = catalog.items.where((item) {
      final price = _priceFor(catalog, item.id);
      return price != null && price > 0;
    }).toList();

    if (catalog.isLoading && priced.isEmpty) {
      return _shell(
        isDark: isDark,
        child: const Center(
          child: Padding(
            padding: EdgeInsets.symmetric(vertical: 20),
            child: CircularProgressIndicator(),
          ),
        ),
      );
    }

    if (priced.isEmpty) {
      return _shell(
        isDark: isDark,
        child: Row(
          children: [
            const Icon(Icons.info_outline_rounded,
                size: 18, color: AppColors.warning),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Is branch ki rate list abhi set nahi hui. Shop se rabta karein.',
                style: AppTextStyles.bodySmall
                    .copyWith(color: AppColors.warning),
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      children: catalog.categories.map((category) {
        final items =
            priced.where((i) => i.categoryId == category.id).toList();
        if (items.isEmpty) return const SizedBox.shrink();

        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
                color: isDark ? AppColors.borderDark : AppColors.borderLight),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(category.name,
                  style: AppTextStyles.cardTitle.copyWith(
                    color: isDark
                        ? AppColors.textPrimaryDark
                        : AppColors.textPrimaryLight,
                  )),
              const SizedBox(height: 10),
              ...items.map((i) => _itemRow(category.name, i, catalog, isDark)),
            ],
          ),
        );
      }).toList(),
    );
  }

  double? _priceFor(CatalogState catalog, String itemId) {
    return catalog.branchPrices
        .where((p) => p.branchId == widget.branchId && p.itemId == itemId)
        .firstOrNull
        ?.price;
  }

  Widget _itemRow(
      String categoryName, ItemEntity item, CatalogState catalog, bool isDark) {
    final price = _priceFor(catalog, item.id) ?? 0;
    final index = _lines.indexWhere(
        (l) => l.service == categoryName && l.garment == item.name);
    final qty = index >= 0 ? _lines[index].quantity : 0;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.name,
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: isDark
                          ? AppColors.textPrimaryDark
                          : AppColors.textPrimaryLight,
                    )),
                Text('Rs. ${price.toStringAsFixed(0)} per piece',
                    style: AppTextStyles.bodySmall.copyWith(
                      color: isDark
                          ? AppColors.textSecondaryDark
                          : AppColors.textSecondaryLight,
                    )),
              ],
            ),
          ),
          if (qty == 0)
            OutlinedButton(
              onPressed: () => setState(() {
                _lines.add(_CartLine(
                  service: categoryName,
                  garment: item.name,
                  unitPrice: price,
                ));
                _error = null;
              }),
              style: OutlinedButton.styleFrom(
                visualDensity: VisualDensity.compact,
                padding: const EdgeInsets.symmetric(horizontal: 14),
              ),
              child: const Text('Add'),
            )
          else
            Row(
              children: [
                IconButton(
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.remove_circle_outline_rounded, size: 20),
                  color: AppColors.primary,
                  onPressed: () => setState(() {
                    if (_lines[index].quantity > 1) {
                      _lines[index].quantity--;
                    } else {
                      _lines.removeAt(index);
                    }
                  }),
                ),
                SizedBox(
                  width: 24,
                  child: Text('$qty',
                      textAlign: TextAlign.center,
                      style: AppTextStyles.labelMedium.copyWith(
                        color: isDark
                            ? AppColors.textPrimaryDark
                            : AppColors.textPrimaryLight,
                      )),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.add_circle_outline_rounded, size: 20),
                  color: AppColors.primary,
                  onPressed: () => setState(() => _lines[index].quantity++),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _cartCard(bool isDark) {
    return _shell(
      isDark: isDark,
      accent: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('$_pieces pieces chune gaye',
              style: AppTextStyles.labelMedium
                  .copyWith(color: AppColors.primary)),
          const SizedBox(height: 8),
          ..._lines.map((l) => Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Text('${l.garment} × ${l.quantity}',
                          style: AppTextStyles.bodySmall.copyWith(
                            color: isDark
                                ? AppColors.textSecondaryDark
                                : AppColors.textSecondaryLight,
                          )),
                    ),
                    Text('Rs. ${l.total.toStringAsFixed(0)}',
                        style: AppTextStyles.bodySmall.copyWith(
                          color: isDark
                              ? AppColors.textSecondaryDark
                              : AppColors.textSecondaryLight,
                        )),
                  ],
                ),
              )),
        ],
      ),
    );
  }

  // ── Schedule ──────────────────────────────────────────────────────────────
  Widget _scheduleCard(bool isDark) {
    return _shell(
      isDark: isDark,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _dateRow(
            label: 'Pickup',
            value: _pickupDate,
            isDark: isDark,
            onPick: (d) => setState(() {
              _pickupDate = d;
              // Delivery pickup se pehle nahi ho sakti.
              if (_deliveryDate == null || _deliveryDate!.isBefore(d)) {
                _deliveryDate = d.add(const Duration(days: 2));
              }
            }),
            first: DateTime.now(),
          ),
          const SizedBox(height: 12),
          Text('Waqt',
              style: AppTextStyles.bodySmall.copyWith(
                color: isDark
                    ? AppColors.textSecondaryDark
                    : AppColors.textSecondaryLight,
              )),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _slots
                .map((slot) => ChoiceChip(
                      selected: _pickupSlot == slot,
                      label: Text(slot,
                          style: AppTextStyles.labelSmall.copyWith(
                            color: _pickupSlot == slot
                                ? Colors.white
                                : (isDark
                                    ? AppColors.textSecondaryDark
                                    : AppColors.textSecondaryLight),
                          )),
                      selectedColor: AppColors.primary,
                      onSelected: (_) => setState(() => _pickupSlot = slot),
                    ))
                .toList(),
          ),
          const Divider(height: 26),
          _dateRow(
            label: 'Delivery (andazan)',
            value: _deliveryDate,
            isDark: isDark,
            onPick: (d) => setState(() => _deliveryDate = d),
            first: _pickupDate ?? DateTime.now(),
          ),
        ],
      ),
    );
  }

  Widget _dateRow({
    required String label,
    required DateTime? value,
    required bool isDark,
    required ValueChanged<DateTime> onPick,
    required DateTime first,
  }) {
    return InkWell(
      onTap: () async {
        final picked = await showDatePicker(
          context: context,
          initialDate: value ?? first,
          firstDate: first,
          lastDate: DateTime.now().add(const Duration(days: 60)),
        );
        if (picked != null) onPick(picked);
      },
      borderRadius: BorderRadius.circular(10),
      child: Row(
        children: [
          const Icon(Icons.event_rounded, size: 18, color: AppColors.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Text(label,
                style: AppTextStyles.bodyMedium.copyWith(
                  color: isDark
                      ? AppColors.textSecondaryDark
                      : AppColors.textSecondaryLight,
                )),
          ),
          Text(value == null ? 'Chunein' : _dateFmt.format(value),
              style: AppTextStyles.labelMedium.copyWith(
                color: isDark
                    ? AppColors.textPrimaryDark
                    : AppColors.textPrimaryLight,
              )),
          const Icon(Icons.chevron_right_rounded, size: 18),
        ],
      ),
    );
  }

  // ── Address ───────────────────────────────────────────────────────────────
  Widget _addressCard(bool isDark) {
    return _shell(
      isDark: isDark,
      child: Column(
        children: [
          TextField(
            controller: _addressCtrl,
            maxLines: 2,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Pickup ka pata *',
              hintText: 'Ghar ka number, gali, area',
              prefixIcon: Icon(Icons.location_on_outlined, size: 20),
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _notesCtrl,
            maxLines: 2,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Khaas hidayat (optional)',
              hintText: 'e.g. Sirf thanda paani, koi starch nahi',
              prefixIcon: Icon(Icons.notes_rounded, size: 20),
            ),
          ),
        ],
      ),
    );
  }

  // ── Estimate ──────────────────────────────────────────────────────────────
  Widget _estimateCard({
    required double memberPct,
    required double memberDiscount,
    required double tax,
    required double taxPercent,
    required double total,
    required MembershipTier? tier,
    required bool isDark,
  }) {
    return _shell(
      isDark: isDark,
      accent: true,
      child: Column(
        children: [
          _amountRow('Subtotal', _subtotal, isDark),
          if (memberDiscount > 0)
            _amountRow(
              '${tier?.label ?? 'Member'} discount (${memberPct.toStringAsFixed(0)}%)',
              -memberDiscount,
              isDark,
              color: AppColors.success,
            ),
          if (tax > 0)
            _amountRow('Tax (${taxPercent.toStringAsFixed(0)}%)', tax, isDark),
          const Divider(height: 20),
          _amountRow('Andazan total', total, isDark, bold: true),
          const SizedBox(height: 8),
          Row(
            children: [
              Icon(Icons.info_outline_rounded,
                  size: 13,
                  color: isDark
                      ? AppColors.textTertiaryDark
                      : AppColors.textTertiaryLight),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Aakhri raqam shop mein ginti ke baad tay hogi.',
                  style: AppTextStyles.bodySmall.copyWith(
                    fontSize: 11,
                    color: isDark
                        ? AppColors.textTertiaryDark
                        : AppColors.textTertiaryLight,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _amountRow(String label, double value, bool isDark,
      {Color? color, bool bold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Expanded(
            child: Text(label,
                style: AppTextStyles.bodySmall.copyWith(
                  color: isDark
                      ? AppColors.textSecondaryDark
                      : AppColors.textSecondaryLight,
                )),
          ),
          Text(
            '${value < 0 ? '- ' : ''}Rs. ${value.abs().toStringAsFixed(0)}',
            style: (bold ? AppTextStyles.titleSmall : AppTextStyles.labelMedium)
                .copyWith(
              color: color ??
                  (isDark
                      ? AppColors.textPrimaryDark
                      : AppColors.textPrimaryLight),
            ),
          ),
        ],
      ),
    );
  }

  // ── Bottom bar ────────────────────────────────────────────────────────────
  Widget _bottomBar(double total, bool isDark) {
    return Container(
      padding: EdgeInsets.fromLTRB(
          16, 12, 16, MediaQuery.of(context).padding.bottom + 12),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
        border: Border(
          top: BorderSide(
              color: isDark ? AppColors.borderDark : AppColors.borderLight),
        ),
      ),
      child: Row(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('$_pieces pieces',
                  style: AppTextStyles.bodySmall.copyWith(
                    color: isDark
                        ? AppColors.textSecondaryDark
                        : AppColors.textSecondaryLight,
                  )),
              Text('Rs. ${total.toStringAsFixed(0)}',
                  style: AppTextStyles.titleMedium
                      .copyWith(color: AppColors.primary)),
            ],
          ),
          const SizedBox(width: 16),
          Expanded(
            child: LPButton(
              label: _placing ? 'Bheja ja raha hai...' : 'Order Confirm Karein',
              prefixIcon: Icons.check_rounded,
              onPressed: _placing || _lines.isEmpty ? null : _placeOrder,
            ),
          ),
        ],
      ),
    );
  }

  Widget _shell({
    required bool isDark,
    required Widget child,
    bool accent = false,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: accent
            ? AppColors.primary.withValues(alpha: 0.06)
            : (isDark ? AppColors.surfaceDark : AppColors.surfaceLight),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: accent
              ? AppColors.primary.withValues(alpha: 0.25)
              : (isDark ? AppColors.borderDark : AppColors.borderLight),
        ),
      ),
      child: child,
    );
  }
}
