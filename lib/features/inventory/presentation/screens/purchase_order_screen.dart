import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../shared/widgets/lp_button.dart';
import '../../domain/entities/inventory_entity.dart';
import '../../domain/entities/supplier_entity.dart';
import '../providers/inventory_provider.dart';
import '../providers/supplier_provider.dart';

class PurchaseOrderScreen extends ConsumerWidget {
  const PurchaseOrderScreen({super.key});

  static final _dateFmt = DateFormat('d MMM yyyy');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final ordersAsync = ref.watch(purchaseOrderListProvider);

    return Scaffold(
      backgroundColor: isDark ? AppColors.bgDark : AppColors.bgLight,
      appBar: AppBar(title: const Text('Purchase Orders')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showModalBottomSheet<void>(
          context: context,
          isScrollControlled: true,
          backgroundColor: Colors.transparent,
          builder: (_) => const _CreatePurchaseOrderSheet(),
        ),
        icon: const Icon(Icons.add_rounded),
        label: const Text('New PO'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
      ),
      body: RefreshIndicator(
        onRefresh: () async => ref.invalidate(purchaseOrderListProvider),
        child: ordersAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => ListView(
            padding: const EdgeInsets.all(40),
            children: [Text('Load nahi huye: $e', textAlign: TextAlign.center)],
          ),
          data: (orders) {
            if (orders.isEmpty) {
              return ListView(
                padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 80),
                children: [
                  Icon(Icons.receipt_long_outlined,
                      size: 56,
                      color: AppColors.primary.withValues(alpha: 0.5)),
                  const SizedBox(height: 16),
                  Text('Koi purchase order nahi',
                      textAlign: TextAlign.center,
                      style: AppTextStyles.titleMedium.copyWith(
                        color: isDark
                            ? AppColors.textPrimaryDark
                            : AppColors.textPrimaryLight,
                      )),
                  const SizedBox(height: 8),
                  Text(
                    'Supplier se maal mangwane pe PO banayein — receive karte hi stock khud barh jayega.',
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
              itemCount: orders.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, i) =>
                  _poCard(context, ref, orders[i], isDark),
            );
          },
        ),
      ),
    );
  }

  Widget _poCard(BuildContext context, WidgetRef ref, PurchaseOrderEntity po,
      bool isDark) {
    final statusColor = switch (po.status) {
      PurchaseOrderStatus.received => AppColors.success,
      PurchaseOrderStatus.cancelled => AppColors.error,
      PurchaseOrderStatus.ordered => AppColors.warning,
      PurchaseOrderStatus.draft => AppColors.textTertiaryLight,
    };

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
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(po.poNumber,
                        style: AppTextStyles.cardTitle.copyWith(
                          color: isDark
                              ? AppColors.textPrimaryDark
                              : AppColors.textPrimaryLight,
                        )),
                    Text(
                      [
                        po.supplierName ?? 'No supplier',
                        _dateFmt.format(po.orderDate),
                        '${po.items.length} items',
                      ].join(' · '),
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
                child: Text(po.status.label,
                    style:
                        AppTextStyles.labelSmall.copyWith(color: statusColor)),
              ),
            ],
          ),
          const Divider(height: 20),
          ...po.items.map((i) => Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Text('${i.name}  ×${_trim(i.quantity)}',
                          style: AppTextStyles.bodySmall.copyWith(
                            color: isDark
                                ? AppColors.textSecondaryDark
                                : AppColors.textSecondaryLight,
                          )),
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
              Text('Total',
                  style: AppTextStyles.labelMedium.copyWith(
                    color: isDark
                        ? AppColors.textPrimaryDark
                        : AppColors.textPrimaryLight,
                  )),
              Text('Rs. ${po.total.toStringAsFixed(0)}',
                  style: AppTextStyles.titleSmall
                      .copyWith(color: AppColors.primary)),
            ],
          ),
          if (po.status == PurchaseOrderStatus.ordered) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: LPButton(
                    label: 'Mark Received',
                    prefixIcon: Icons.check_circle_outline_rounded,
                    onPressed: () async {
                      final ok = await ref
                          .read(supplierRepositoryProvider)
                          .receivePurchaseOrder(po.id);

                      if (!context.mounted) return;

                      ref.invalidate(purchaseOrderListProvider);
                      ref.read(inventoryProvider.notifier).fetch();
                      ref.invalidate(supplierListProvider);

                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(ok
                              ? 'Stock update ho gaya'
                              : 'Receive nahi ho saka'),
                          backgroundColor:
                              ok ? AppColors.success : AppColors.error,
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
                        .read(supplierRepositoryProvider)
                        .cancelPurchaseOrder(po.id);
                    ref.invalidate(purchaseOrderListProvider);
                  },
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  static String _trim(double v) =>
      v.truncateToDouble() == v ? v.toStringAsFixed(0) : v.toStringAsFixed(2);
}

// ─── Create PO ──────────────────────────────────────────────────────────────

class _CreatePurchaseOrderSheet extends ConsumerStatefulWidget {
  const _CreatePurchaseOrderSheet();

  @override
  ConsumerState<_CreatePurchaseOrderSheet> createState() =>
      _CreatePurchaseOrderSheetState();
}

class _CreatePurchaseOrderSheetState
    extends ConsumerState<_CreatePurchaseOrderSheet> {
  final List<PurchaseOrderItem> _items = [];

  String? _supplierId;
  bool _receiveNow = true;
  bool _saving = false;
  String? _error;

  final _qtyCtrl = TextEditingController(text: '1');
  final _costCtrl = TextEditingController();
  String? _pickedItemId;

  @override
  void dispose() {
    _qtyCtrl.dispose();
    _costCtrl.dispose();
    super.dispose();
  }

  double get _total => _items.fold(0.0, (sum, i) => sum + i.total);

  void _addLine() {
    final inventory = ref.read(inventoryProvider).items;
    final item = inventory.where((i) => i.id == _pickedItemId).firstOrNull;
    if (item == null) {
      setState(() => _error = 'Item chunein');
      return;
    }

    final qty = double.tryParse(_qtyCtrl.text) ?? 0;
    if (qty <= 0) {
      setState(() => _error = 'Quantity likhein');
      return;
    }

    setState(() {
      _items.add(PurchaseOrderItem(
        itemId: item.id,
        name: item.name,
        quantity: qty,
        unitCost: double.tryParse(_costCtrl.text) ?? item.unitCost,
      ));
      _pickedItemId = null;
      _qtyCtrl.text = '1';
      _costCtrl.clear();
      _error = null;
    });
  }

  Future<void> _save() async {
    if (_supplierId == null) {
      setState(() => _error = 'Supplier chunein');
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });

    final error = await ref.read(supplierRepositoryProvider).createPurchaseOrder(
          supplierId: _supplierId!,
          items: _items,
          receiveNow: _receiveNow,
        );

    if (!mounted) return;

    if (error != null) {
      setState(() {
        _saving = false;
        _error = error;
      });
      return;
    }

    ref.invalidate(purchaseOrderListProvider);
    ref.invalidate(supplierListProvider);
    ref.read(inventoryProvider.notifier).fetch();
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final suppliersAsync = ref.watch(supplierListProvider);
    final inventory = ref.watch(inventoryProvider).items;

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
              Text('New Purchase Order',
                  style: AppTextStyles.titleMedium.copyWith(
                    color: isDark
                        ? AppColors.textPrimaryDark
                        : AppColors.textPrimaryLight,
                  )),
              const SizedBox(height: 16),

              suppliersAsync.when(
                loading: () => const LinearProgressIndicator(),
                error: (_, __) => const Text('Suppliers load nahi huye'),
                data: (suppliers) => DropdownButtonFormField<String>(
                  initialValue: _supplierId,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Supplier *'),
                  items: suppliers
                      .map((SupplierEntity s) =>
                          DropdownMenuItem(value: s.id, child: Text(s.name)))
                      .toList(),
                  onChanged: (v) => setState(() => _supplierId = v),
                ),
              ),
              const SizedBox(height: 20),

              Text('Items',
                  style: AppTextStyles.cardTitle.copyWith(
                    color: isDark
                        ? AppColors.textPrimaryDark
                        : AppColors.textPrimaryLight,
                  )),
              const SizedBox(height: 8),

              ..._items.asMap().entries.map((e) => Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${e.value.name}  ×${PurchaseOrderScreen._trim(e.value.quantity)}',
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

              if (inventory.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Text(
                    'Pehle inventory mein item add karein.',
                    style: AppTextStyles.bodySmall
                        .copyWith(color: AppColors.warning),
                  ),
                )
              else ...[
                DropdownButtonFormField<String>(
                  initialValue: _pickedItemId,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Item'),
                  items: inventory
                      .map((InventoryItemEntity i) => DropdownMenuItem(
                          value: i.id, child: Text('${i.name} (${i.unit})')))
                      .toList(),
                  onChanged: (v) {
                    final item = inventory.where((i) => i.id == v).firstOrNull;
                    setState(() {
                      _pickedItemId = v;
                      if (item != null && item.unitCost > 0) {
                        _costCtrl.text = item.unitCost.toStringAsFixed(0);
                      }
                    });
                  },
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
                        controller: _costCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        decoration: const InputDecoration(
                            labelText: 'Unit cost', prefixText: 'Rs. '),
                      ),
                    ),
                    const SizedBox(width: 10),
                    IconButton.filled(
                      onPressed: _addLine,
                      icon: const Icon(Icons.add_rounded),
                    ),
                  ],
                ),
              ],

              const Divider(height: 28),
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

              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: _receiveNow,
                onChanged: (v) => setState(() => _receiveNow = v),
                title: const Text('Maal mil gaya hai'),
                subtitle: const Text('Stock turant update ho jayega'),
              ),

              if (_error != null)
                Text(_error!,
                    style:
                        AppTextStyles.bodySmall.copyWith(color: AppColors.error)),

              const SizedBox(height: 12),
              LPButton(
                label: _saving ? 'Saving...' : 'Create PO',
                onPressed: _saving || _items.isEmpty ? null : _save,
              ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
  }
}
