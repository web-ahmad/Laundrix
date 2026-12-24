import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../shared/widgets/lp_button.dart';
import '../../../inventory/domain/entities/supplier_entity.dart';
import '../../../inventory/presentation/providers/supplier_provider.dart';
import '../../domain/entities/workforce_entities.dart';
import '../providers/vendor_work_provider.dart';

/// Bahar ke washer/dhobi ko bheja gaya maal — work slips.
class VendorWorkSlipScreen extends ConsumerWidget {
  const VendorWorkSlipScreen({super.key});

  static final _dateFmt = DateFormat('d MMM yyyy');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final slipsAsync = ref.watch(vendorWorkSlipListProvider);

    return Scaffold(
      backgroundColor: isDark ? AppColors.bgDark : AppColors.bgLight,
      appBar: AppBar(
        title: const Text('Outsourced Work'),
        actions: [
          IconButton(
            tooltip: 'Add vendor',
            icon: const Icon(Icons.person_add_alt_rounded),
            onPressed: () => showModalBottomSheet<void>(
              context: context,
              isScrollControlled: true,
              backgroundColor: Colors.transparent,
              builder: (_) => const _AddVendorSheet(),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showModalBottomSheet<void>(
          context: context,
          isScrollControlled: true,
          backgroundColor: Colors.transparent,
          builder: (_) => const _CreateSlipSheet(),
        ),
        icon: const Icon(Icons.add_rounded),
        label: const Text('New Slip'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
      ),
      body: RefreshIndicator(
        onRefresh: () async => ref.invalidate(vendorWorkSlipListProvider),
        child: slipsAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => ListView(
            padding: const EdgeInsets.all(40),
            children: [Text('Load nahi huye\n$e', textAlign: TextAlign.center)],
          ),
          data: (slips) {
            if (slips.isEmpty) {
              return ListView(
                padding:
                    const EdgeInsets.symmetric(horizontal: 40, vertical: 80),
                children: [
                  Icon(Icons.local_shipping_outlined,
                      size: 56,
                      color: AppColors.primary.withValues(alpha: 0.5)),
                  const SizedBox(height: 16),
                  Text('Koi work slip nahi',
                      textAlign: TextAlign.center,
                      style: AppTextStyles.titleMedium.copyWith(
                        color: isDark
                            ? AppColors.textPrimaryDark
                            : AppColors.textPrimaryLight,
                      )),
                  const SizedBox(height: 8),
                  Text(
                    'Bahar ke washer ko maal bhejne ki parchi. Wapas aane pe vendor ka due khud barh jata hai.',
                    textAlign: TextAlign.center,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: isDark
                          ? AppColors.textSecondaryDark
                          : AppColors.textSecondaryLight,
                    ),
                  ),
                ],
              );
            }

            return ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
              itemCount: slips.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, i) =>
                  _slipCard(context, ref, slips[i], isDark),
            );
          },
        ),
      ),
    );
  }

  Widget _slipCard(BuildContext context, WidgetRef ref,
      VendorWorkSlipEntity slip, bool isDark) {
    final statusColor = switch (slip.status) {
      WorkSlipStatus.returned => AppColors.success,
      WorkSlipStatus.cancelled => AppColors.error,
      WorkSlipStatus.partial => AppColors.warning,
      WorkSlipStatus.sent => AppColors.primary,
    };

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: slip.isOverdue
              ? AppColors.error.withValues(alpha: 0.5)
              : (isDark ? AppColors.borderDark : AppColors.borderLight),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(slip.slipNumber,
                        style: AppTextStyles.cardTitle.copyWith(
                          color: isDark
                              ? AppColors.textPrimaryDark
                              : AppColors.textPrimaryLight,
                        )),
                    Text(
                      '${slip.supplierName ?? 'Vendor'} · '
                      '${slip.totalQuantity.toStringAsFixed(0)} pcs · '
                      'Sent ${_dateFmt.format(slip.sentAt)}',
                      style: AppTextStyles.bodySmall.copyWith(
                        color: isDark
                            ? AppColors.textSecondaryDark
                            : AppColors.textSecondaryLight,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(slip.status.label,
                    style:
                        AppTextStyles.labelSmall.copyWith(color: statusColor)),
              ),
            ],
          ),

          if (slip.isOverdue) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(Icons.warning_amber_rounded,
                    size: 14, color: AppColors.error),
                const SizedBox(width: 6),
                Text(
                  'Overdue — expected ${_dateFmt.format(slip.expectedReturn!)}',
                  style: AppTextStyles.bodySmall
                      .copyWith(color: AppColors.error),
                ),
              ],
            ),
          ],

          const Divider(height: 20),
          ...slip.items.map((i) => Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${WorkType.label(i.workType)} ${i.garmentCategory} × ${i.quantity.toStringAsFixed(0)}',
                        style: AppTextStyles.bodySmall.copyWith(
                          color: isDark
                              ? AppColors.textSecondaryDark
                              : AppColors.textSecondaryLight,
                        ),
                      ),
                    ),
                    Text('Rs. ${i.total.toStringAsFixed(0)}',
                        style: AppTextStyles.bodySmall.copyWith(
                          color: isDark
                              ? AppColors.textSecondaryDark
                              : AppColors.textSecondaryLight,
                        )),
                  ],
                ),
              )),

          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Vendor cost',
                  style: AppTextStyles.labelMedium.copyWith(
                    color: isDark
                        ? AppColors.textPrimaryDark
                        : AppColors.textPrimaryLight,
                  )),
              Text('Rs. ${slip.totalAmount.toStringAsFixed(0)}',
                  style: AppTextStyles.titleSmall
                      .copyWith(color: AppColors.primary)),
            ],
          ),

          if (slip.status == WorkSlipStatus.sent ||
              slip.status == WorkSlipStatus.partial) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: LPButton(
                    label: 'Mark Returned',
                    prefixIcon: Icons.assignment_turned_in_rounded,
                    onPressed: () async {
                      final error = await ref
                          .read(vendorWorkRepositoryProvider)
                          .markReturned(slip.id);

                      ref.invalidate(vendorWorkSlipListProvider);
                      ref.invalidate(supplierListProvider);

                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(error ??
                              'Wapas mil gaya — vendor ka due update ho gaya'),
                          backgroundColor: error != null
                              ? AppColors.error
                              : AppColors.success,
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(width: 10),
                IconButton(
                  icon: const Icon(Icons.cancel_outlined),
                  color: AppColors.error,
                  onPressed: () async {
                    await ref
                        .read(vendorWorkRepositoryProvider)
                        .cancelSlip(slip.id);
                    ref.invalidate(vendorWorkSlipListProvider);
                  },
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

// ─── Add vendor ─────────────────────────────────────────────────────────────

class _AddVendorSheet extends ConsumerStatefulWidget {
  const _AddVendorSheet();

  @override
  ConsumerState<_AddVendorSheet> createState() => _AddVendorSheetState();
}

class _AddVendorSheetState extends ConsumerState<_AddVendorSheet> {
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();

  String? _terms;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _addressCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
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
            Text('Outsourced Vendor',
                style: AppTextStyles.titleMedium.copyWith(
                  color: isDark
                      ? AppColors.textPrimaryDark
                      : AppColors.textPrimaryLight,
                )),
            Text('Bahar ka washer / dhobi',
                style: AppTextStyles.bodySmall.copyWith(
                  color: isDark
                      ? AppColors.textSecondaryDark
                      : AppColors.textSecondaryLight,
                )),
            const SizedBox(height: 16),
            TextField(
              controller: _nameCtrl,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(
                  labelText: 'Vendor name *', errorText: _error),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _phoneCtrl,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(labelText: 'Phone'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _addressCtrl,
              maxLines: 2,
              decoration: const InputDecoration(labelText: 'Address'),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _terms,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Payment terms'),
              items: SupplierEntity.paymentTermOptions
                  .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                  .toList(),
              onChanged: (v) => setState(() => _terms = v),
            ),
            const SizedBox(height: 20),
            LPButton(
              label: _saving ? 'Saving...' : 'Add Vendor',
              onPressed: _saving
                  ? null
                  : () async {
                      if (_nameCtrl.text.trim().isEmpty) {
                        setState(() => _error = 'Naam likhein');
                        return;
                      }
                      setState(() {
                        _saving = true;
                        _error = null;
                      });

                      final error = await ref
                          .read(vendorWorkRepositoryProvider)
                          .createVendor(
                            name: _nameCtrl.text,
                            phone: _phoneCtrl.text.trim().isEmpty
                                ? null
                                : _phoneCtrl.text.trim(),
                            address: _addressCtrl.text.trim().isEmpty
                                ? null
                                : _addressCtrl.text.trim(),
                            paymentTerms: _terms,
                          );

                      if (!mounted) return;

                      if (error != null) {
                        setState(() {
                          _saving = false;
                          _error = error;
                        });
                        return;
                      }

                      ref.invalidate(serviceVendorListProvider);
                      ref.invalidate(supplierListProvider);
                      if (!context.mounted) return;
                      Navigator.of(context).pop();
                    },
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }
}

// ─── Create slip ────────────────────────────────────────────────────────────

class _CreateSlipSheet extends ConsumerStatefulWidget {
  const _CreateSlipSheet();

  @override
  ConsumerState<_CreateSlipSheet> createState() => _CreateSlipSheetState();
}

class _CreateSlipSheetState extends ConsumerState<_CreateSlipSheet> {
  final List<WorkSlipItem> _items = [];
  final _qtyCtrl = TextEditingController(text: '1');
  final _rateCtrl = TextEditingController();

  String? _supplierId;
  String _category = AppConstants.garmentCategories.first;
  String _workType = WorkType.wash;
  DateTime? _expectedReturn;

  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final in2Days = DateTime.now().add(const Duration(days: 2));
    _expectedReturn = DateTime(in2Days.year, in2Days.month, in2Days.day, 18);
  }

  @override
  void dispose() {
    _qtyCtrl.dispose();
    _rateCtrl.dispose();
    super.dispose();
  }

  double get _total => _items.fold(0.0, (s, i) => s + i.total);

  void _addLine() {
    final qty = double.tryParse(_qtyCtrl.text) ?? 0;
    final rate = double.tryParse(_rateCtrl.text) ?? 0;

    if (qty <= 0) {
      setState(() => _error = 'Quantity likhein');
      return;
    }

    setState(() {
      _items.add(WorkSlipItem(
        garmentCategory: _category,
        workType: _workType,
        quantity: qty,
        rate: rate,
      ));
      _qtyCtrl.text = '1';
      _rateCtrl.clear();
      _error = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final vendorsAsync = ref.watch(serviceVendorListProvider);

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.9,
        ),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('New Work Slip',
                  style: AppTextStyles.titleMedium.copyWith(
                    color: isDark
                        ? AppColors.textPrimaryDark
                        : AppColors.textPrimaryLight,
                  )),
              const SizedBox(height: 16),

              vendorsAsync.when(
                loading: () => const LinearProgressIndicator(),
                error: (_, __) => const Text('Vendors load nahi huye'),
                data: (vendors) => vendors.isEmpty
                    ? Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.warning.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          'Pehle vendor add karein (upar wala icon).',
                          style: AppTextStyles.bodySmall
                              .copyWith(color: AppColors.warning),
                        ),
                      )
                    : DropdownButtonFormField<String>(
                        initialValue: _supplierId,
                        isExpanded: true,
                        decoration: const InputDecoration(labelText: 'Vendor *'),
                        items: vendors
                            .map((SupplierEntity v) => DropdownMenuItem(
                                value: v.id, child: Text(v.name)))
                            .toList(),
                        onChanged: (v) => setState(() => _supplierId = v),
                      ),
              ),
              const SizedBox(height: 18),

              ..._items.asMap().entries.map((e) => Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${WorkType.label(e.value.workType)} ${e.value.garmentCategory} × ${e.value.quantity.toStringAsFixed(0)}',
                            style: AppTextStyles.bodyMedium.copyWith(
                              color: isDark
                                  ? AppColors.textPrimaryDark
                                  : AppColors.textPrimaryLight,
                            ),
                          ),
                        ),
                        Text('Rs. ${e.value.total.toStringAsFixed(0)}',
                            style: AppTextStyles.labelMedium
                                .copyWith(color: AppColors.primary)),
                        IconButton(
                          icon: const Icon(Icons.close_rounded, size: 18),
                          color: AppColors.error,
                          visualDensity: VisualDensity.compact,
                          onPressed: () =>
                              setState(() => _items.removeAt(e.key)),
                        ),
                      ],
                    ),
                  )),

              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: _workType,
                      decoration: const InputDecoration(labelText: 'Work'),
                      items: WorkType.all
                          .map((w) => DropdownMenuItem(
                              value: w, child: Text(WorkType.label(w))))
                          .toList(),
                      onChanged: (v) => setState(() => _workType = v!),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: _category,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'Garment'),
                      items: AppConstants.garmentCategories
                          .map((c) =>
                              DropdownMenuItem(value: c, child: Text(c)))
                          .toList(),
                      onChanged: (v) => setState(() => _category = v!),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _qtyCtrl,
                      keyboardType: const TextInputType.numberWithOptions(
                          decimal: true),
                      decoration: const InputDecoration(labelText: 'Qty'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: _rateCtrl,
                      keyboardType: const TextInputType.numberWithOptions(
                          decimal: true),
                      decoration: const InputDecoration(
                          labelText: 'Rate', prefixText: 'Rs. '),
                    ),
                  ),
                  const SizedBox(width: 10),
                  IconButton.filled(
                    onPressed: _addLine,
                    icon: const Icon(Icons.add_rounded),
                  ),
                ],
              ),

              const SizedBox(height: 14),
              InkWell(
                onTap: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: _expectedReturn ?? DateTime.now(),
                    firstDate: DateTime.now(),
                    lastDate: DateTime.now().add(const Duration(days: 60)),
                  );
                  if (picked != null) {
                    setState(() => _expectedReturn =
                        DateTime(picked.year, picked.month, picked.day, 18));
                  }
                },
                child: InputDecorator(
                  decoration: const InputDecoration(
                    labelText: 'Expected return',
                    prefixIcon: Icon(Icons.event_available_rounded, size: 18),
                  ),
                  child: Text(_expectedReturn == null
                      ? 'Not set'
                      : DateFormat('d MMM yyyy').format(_expectedReturn!)),
                ),
              ),

              const Divider(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Total',
                      style: AppTextStyles.titleSmall.copyWith(
                        color: isDark
                            ? AppColors.textPrimaryDark
                            : AppColors.textPrimaryLight,
                      )),
                  Text('Rs. ${_total.toStringAsFixed(0)}',
                      style: AppTextStyles.titleMedium
                          .copyWith(color: AppColors.primary)),
                ],
              ),

              if (_error != null) ...[
                const SizedBox(height: 10),
                Text(_error!,
                    style:
                        AppTextStyles.bodySmall.copyWith(color: AppColors.error)),
              ],

              const SizedBox(height: 16),
              LPButton(
                label: _saving ? 'Saving...' : 'Create Slip',
                onPressed: _saving || _items.isEmpty
                    ? null
                    : () async {
                        if (_supplierId == null) {
                          setState(() => _error = 'Vendor chunein');
                          return;
                        }
                        setState(() {
                          _saving = true;
                          _error = null;
                        });

                        final error = await ref
                            .read(vendorWorkRepositoryProvider)
                            .createSlip(
                              supplierId: _supplierId!,
                              items: _items,
                              expectedReturn: _expectedReturn,
                            );

                        if (!mounted) return;

                        if (error != null) {
                          setState(() {
                            _saving = false;
                            _error = error;
                          });
                          return;
                        }

                        ref.invalidate(vendorWorkSlipListProvider);
                        if (!context.mounted) return;
                        Navigator.of(context).pop();
                      },
              ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
  }
}
