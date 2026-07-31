import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../shared/widgets/lp_button.dart';
import '../../domain/entities/inventory_entity.dart';
import '../providers/inventory_provider.dart';

/// Stock in / use / waste / adjust — sab ek hi sheet se.
///
/// Adjust ka matlab hai "asal ginti itni hai" (absolute), baqi sab
/// quantity add ya minus karte hain.
class StockMovementSheet extends ConsumerStatefulWidget {
  const StockMovementSheet({
    super.key,
    required this.item,
    this.initialType = StockMovement.purchase,
  });

  final InventoryItemEntity item;
  final StockMovement initialType;

  @override
  ConsumerState<StockMovementSheet> createState() => _StockMovementSheetState();
}

class _StockMovementSheetState extends ConsumerState<StockMovementSheet> {
  final _qtyCtrl = TextEditingController();
  final _costCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();

  late StockMovement _type = widget.initialType;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _costCtrl.text = widget.item.unitCost > 0
        ? widget.item.unitCost.toStringAsFixed(0)
        : '';
    if (_type == StockMovement.adjust) {
      _qtyCtrl.text = _trim(widget.item.stock);
    }
  }

  @override
  void dispose() {
    _qtyCtrl.dispose();
    _costCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  String _trim(double v) =>
      v.truncateToDouble() == v ? v.toStringAsFixed(0) : v.toStringAsFixed(2);

  bool get _isAdjust => _type == StockMovement.adjust;

  /// Save ke baad stock kitna ho jayega.
  double get _resultingStock {
    final qty = double.tryParse(_qtyCtrl.text) ?? 0;
    if (_isAdjust) return qty;
    return _type.isInbound ? widget.item.stock + qty : widget.item.stock - qty;
  }

  Future<void> _save() async {
    final qty = double.tryParse(_qtyCtrl.text) ?? 0;

    if (!_isAdjust && qty <= 0) {
      setState(() => _error = 'Quantity likhein');
      return;
    }
    if (_isAdjust && _qtyCtrl.text.trim().isEmpty) {
      setState(() => _error = 'Nayi ginti likhein');
      return;
    }
    if (!_isAdjust && !_type.isInbound && qty > widget.item.stock) {
      setState(() => _error =
          'Stock mein sirf ${_trim(widget.item.stock)} ${widget.item.unit} hai');
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });

    final notifier = ref.read(inventoryProvider.notifier);
    final note = _noteCtrl.text.trim().isEmpty ? null : _noteCtrl.text.trim();

    final error = _isAdjust
        ? await notifier.setStockTo(widget.item.id, qty, note: note)
        : await notifier.recordMovement(
            itemId: widget.item.id,
            type: _type,
            quantity: qty,
            unitCost: double.tryParse(_costCtrl.text) ?? widget.item.unitCost,
            note: note,
          );

    if (!mounted) return;

    if (error != null) {
      setState(() {
        _saving = false;
        _error = error;
      });
      return;
    }

    ref.invalidate(stockHistoryProvider(widget.item.id));
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final historyAsync = ref.watch(stockHistoryProvider(widget.item.id));

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.9,
        ),
        decoration: BoxDecoration(
          color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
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

              Text(widget.item.name,
                  style: AppTextStyles.titleMedium.copyWith(
                    color: isDark
                        ? AppColors.textPrimaryDark
                        : AppColors.textPrimaryLight,
                  )),
              Text(
                'Abhi stock: ${_trim(widget.item.stock)} ${widget.item.unit}',
                style: AppTextStyles.bodySmall.copyWith(
                  color: isDark
                      ? AppColors.textSecondaryDark
                      : AppColors.textSecondaryLight,
                ),
              ),
              const SizedBox(height: 16),

              // Movement type
              Wrap(
                spacing: 8,
                children: [
                  StockMovement.purchase,
                  StockMovement.consume,
                  StockMovement.waste,
                  StockMovement.adjust,
                ].map((t) {
                  return ChoiceChip(
                    selected: _type == t,
                    label: Text(t.label),
                    onSelected: (_) {
                      setState(() {
                        _type = t;
                        _error = null;
                        _qtyCtrl.text =
                            t == StockMovement.adjust ? _trim(widget.item.stock) : '';
                      });
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),

              TextField(
                controller: _qtyCtrl,
                autofocus: true,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText: _isAdjust
                      ? 'Asal ginti (${widget.item.unit})'
                      : 'Quantity (${widget.item.unit})',
                  errorText: _error,
                ),
                onChanged: (_) => setState(() => _error = null),
              ),

              if (_type == StockMovement.purchase) ...[
                const SizedBox(height: 14),
                TextField(
                  controller: _costCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    labelText: 'Unit cost',
                    prefixText: 'Rs. ',
                    helperText: 'Item ki qeemat isi se update hogi',
                  ),
                ),
              ],

              const SizedBox(height: 14),
              TextField(
                controller: _noteCtrl,
                decoration: const InputDecoration(
                  labelText: 'Note (optional)',
                  hintText: 'e.g. Washing dept, damaged bottle',
                ),
              ),

              const SizedBox(height: 16),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Naya stock',
                        style: AppTextStyles.bodySmall.copyWith(
                          color: isDark
                              ? AppColors.textSecondaryDark
                              : AppColors.textSecondaryLight,
                        )),
                    Text(
                      '${_trim(_resultingStock)} ${widget.item.unit}',
                      style: AppTextStyles.titleSmall.copyWith(
                        color: _resultingStock < 0
                            ? AppColors.error
                            : AppColors.primary,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 18),
              LPButton(
                label: _saving ? 'Saving...' : 'Save',
                onPressed: _saving ? null : _save,
              ),

              const SizedBox(height: 24),
              Text('Recent movements',
                  style: AppTextStyles.cardTitle.copyWith(
                    color: isDark
                        ? AppColors.textPrimaryDark
                        : AppColors.textPrimaryLight,
                  )),
              const SizedBox(height: 8),
              historyAsync.when(
                loading: () => const Padding(
                  padding: EdgeInsets.all(16),
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (e, _) => Text('History load nahi hui',
                    style: AppTextStyles.bodySmall
                        .copyWith(color: AppColors.error)),
                data: (history) {
                  if (history.isEmpty) {
                    return Text('Abhi koi movement nahi',
                        style: AppTextStyles.bodySmall.copyWith(
                          color: isDark
                              ? AppColors.textSecondaryDark
                              : AppColors.textSecondaryLight,
                        ));
                  }
                  return Column(
                    children: history.take(10).map((tx) {
                      final positive = tx.quantityDelta > 0;
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Row(
                          children: [
                            Icon(
                              positive
                                  ? Icons.arrow_downward_rounded
                                  : Icons.arrow_upward_rounded,
                              size: 15,
                              color: positive
                                  ? AppColors.success
                                  : AppColors.warning,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(tx.type.label,
                                      style: AppTextStyles.labelSmall.copyWith(
                                        color: isDark
                                            ? AppColors.textPrimaryDark
                                            : AppColors.textPrimaryLight,
                                      )),
                                  Text(
                                    [
                                      DateFormat('d MMM, h:mm a')
                                          .format(tx.createdAt),
                                      if (tx.note != null) tx.note!,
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
                            Text(
                              '${positive ? '+' : ''}${_trim(tx.quantityDelta)}',
                              style: AppTextStyles.labelMedium.copyWith(
                                color: positive
                                    ? AppColors.success
                                    : AppColors.warning,
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  );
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
