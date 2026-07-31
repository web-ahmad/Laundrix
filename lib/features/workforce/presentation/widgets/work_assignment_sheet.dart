import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../shared/widgets/lp_button.dart';
import '../../../auth/domain/entities/user_entity.dart';
import '../../../employees/presentation/providers/employee_provider.dart';
import '../../../inventory/domain/entities/supplier_entity.dart';
import '../../domain/entities/workforce_entities.dart';
import '../providers/vendor_work_provider.dart';
import '../providers/workforce_provider.dart';

/// Order ka kaam kisi ko dena — andar ka worker ya bahar ka vendor.
///
/// Rate piece-rate list se khud uth kar aa jata hai; cashier chahe to badal
/// sakta hai. Jo rate yahan set hota hai wohi assignment pe save hota hai.
class WorkAssignmentSheet extends ConsumerStatefulWidget {
  const WorkAssignmentSheet({
    super.key,
    this.orderId,
    this.defaultCategory,
  });

  final String? orderId;
  final String? defaultCategory;

  @override
  ConsumerState<WorkAssignmentSheet> createState() =>
      _WorkAssignmentSheetState();
}

class _WorkAssignmentSheetState extends ConsumerState<WorkAssignmentSheet> {
  final _qtyCtrl = TextEditingController(text: '1');
  final _rateCtrl = TextEditingController();
  final _remarksCtrl = TextEditingController();

  bool _outsource = false;
  String? _employeeId;
  String? _supplierId;
  late String _category = widget.defaultCategory ??
      AppConstants.garmentCategories.first;
  String _workType = WorkType.iron;
  DateTime? _expected;

  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    // Kal shaam tak ki default deadline.
    final tomorrow = DateTime.now().add(const Duration(days: 1));
    _expected = DateTime(tomorrow.year, tomorrow.month, tomorrow.day, 18);
  }

  @override
  void dispose() {
    _qtyCtrl.dispose();
    _rateCtrl.dispose();
    _remarksCtrl.dispose();
    super.dispose();
  }

  /// Rate list se rate utha kar field mein daal deta hai.
  Future<void> _prefillRate() async {
    if (_outsource) return;

    final rate = await ref.read(pieceRateRepositoryProvider).resolveRate(
          garmentCategory: _category,
          workType: _workType,
          employeeId: _employeeId,
        );

    if (!mounted) return;
    if (rate > 0) _rateCtrl.text = rate.toStringAsFixed(0);
  }

  Future<void> _save() async {
    setState(() {
      _saving = true;
      _error = null;
    });

    final error = await ref.read(workAssignmentRepositoryProvider).assign(
          orderId: widget.orderId,
          employeeId: _outsource ? null : _employeeId,
          supplierId: _outsource ? _supplierId : null,
          garmentCategory: _category,
          workType: _workType,
          quantity: double.tryParse(_qtyCtrl.text) ?? 0,
          rate: _rateCtrl.text.trim().isEmpty
              ? null
              : double.tryParse(_rateCtrl.text),
          expectedCompletion: _expected,
          remarks: _remarksCtrl.text.trim().isEmpty
              ? null
              : _remarksCtrl.text.trim(),
        );

    if (!mounted) return;

    if (error != null) {
      setState(() {
        _saving = false;
        _error = error;
      });
      return;
    }

    ref.invalidate(workAssignmentListProvider);
    if (widget.orderId != null) {
      ref.invalidate(orderAssignmentsProvider(widget.orderId!));
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final workers = ref
        .watch(employeeListProvider)
        .employees
        .where((e) => e.role != UserRole.customer && e.isActive)
        .toList();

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
              Text('Assign Work',
                  style: AppTextStyles.titleMedium.copyWith(
                    color: isDark
                        ? AppColors.textPrimaryDark
                        : AppColors.textPrimaryLight,
                  )),
              const SizedBox(height: 16),

              // Andar ka worker ya bahar ka vendor
              SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(
                    value: false,
                    label: Text('Own Staff'),
                    icon: Icon(Icons.person_rounded, size: 16),
                  ),
                  ButtonSegment(
                    value: true,
                    label: Text('Outsource'),
                    icon: Icon(Icons.local_shipping_rounded, size: 16),
                  ),
                ],
                selected: {_outsource},
                onSelectionChanged: (s) => setState(() {
                  _outsource = s.first;
                  _error = null;
                }),
              ),
              const SizedBox(height: 16),

              if (_outsource)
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
                            'Koi outsourced vendor nahi. Work Slips screen se add karein.',
                            style: AppTextStyles.bodySmall
                                .copyWith(color: AppColors.warning),
                          ),
                        )
                      : DropdownButtonFormField<String>(
                          initialValue: _supplierId,
                          isExpanded: true,
                          decoration:
                              const InputDecoration(labelText: 'Vendor *'),
                          items: vendors
                              .map((SupplierEntity v) => DropdownMenuItem(
                                  value: v.id, child: Text(v.name)))
                              .toList(),
                          onChanged: (v) => setState(() => _supplierId = v),
                        ),
                )
              else
                DropdownButtonFormField<String>(
                  initialValue: _employeeId,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Worker *'),
                  items: workers
                      .map((UserEntity w) => DropdownMenuItem(
                          value: w.id,
                          child: Text('${w.name} · ${w.role.displayName}')))
                      .toList(),
                  onChanged: (v) {
                    setState(() => _employeeId = v);
                    _prefillRate();
                  },
                ),

              const SizedBox(height: 14),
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
                      onChanged: (v) {
                        setState(() => _workType = v!);
                        _prefillRate();
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: _category,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'Garment'),
                      items: AppConstants.garmentCategories
                          .map((c) =>
                              DropdownMenuItem(value: c, child: Text(c)))
                          .toList(),
                      onChanged: (v) {
                        setState(() => _category = v!);
                        _prefillRate();
                      },
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _qtyCtrl,
                      keyboardType: const TextInputType.numberWithOptions(
                          decimal: true),
                      decoration: const InputDecoration(labelText: 'Quantity'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      controller: _rateCtrl,
                      keyboardType: const TextInputType.numberWithOptions(
                          decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'Rate / piece',
                        prefixText: 'Rs. ',
                      ),
                      onChanged: (_) => setState(() {}),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 14),
              InkWell(
                onTap: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: _expected ?? DateTime.now(),
                    firstDate: DateTime.now(),
                    lastDate: DateTime.now().add(const Duration(days: 90)),
                  );
                  if (picked != null) {
                    setState(() => _expected =
                        DateTime(picked.year, picked.month, picked.day, 18));
                  }
                },
                child: InputDecorator(
                  decoration: const InputDecoration(
                    labelText: 'Expected completion',
                    prefixIcon: Icon(Icons.schedule_rounded, size: 18),
                  ),
                  child: Text(
                    _expected == null
                        ? 'Not set'
                        : DateFormat('d MMM yyyy, h:mm a').format(_expected!),
                  ),
                ),
              ),

              const SizedBox(height: 14),
              TextField(
                controller: _remarksCtrl,
                decoration: const InputDecoration(
                  labelText: 'Remarks (optional)',
                  hintText: 'Koi khaas hidayat',
                ),
              ),

              const SizedBox(height: 16),
              Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(_outsource ? 'Vendor cost' : 'Worker earning',
                        style: AppTextStyles.bodySmall.copyWith(
                          color: isDark
                              ? AppColors.textSecondaryDark
                              : AppColors.textSecondaryLight,
                        )),
                    Text(
                      'Rs. ${((double.tryParse(_qtyCtrl.text) ?? 0) * (double.tryParse(_rateCtrl.text) ?? 0)).toStringAsFixed(0)}',
                      style: AppTextStyles.titleSmall
                          .copyWith(color: AppColors.primary),
                    ),
                  ],
                ),
              ),

              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(_error!,
                    style:
                        AppTextStyles.bodySmall.copyWith(color: AppColors.error)),
              ],

              const SizedBox(height: 18),
              LPButton(
                label: _saving ? 'Assigning...' : 'Assign Work',
                onPressed: _saving ? null : _save,
              ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
  }
}

/// Kaam mukammal karne ki sheet — rejected quantity aur damage yahan darj hote hain.
class CompleteAssignmentSheet extends ConsumerStatefulWidget {
  const CompleteAssignmentSheet({super.key, required this.assignment});

  final WorkAssignmentEntity assignment;

  @override
  ConsumerState<CompleteAssignmentSheet> createState() =>
      _CompleteAssignmentSheetState();
}

class _CompleteAssignmentSheetState
    extends ConsumerState<CompleteAssignmentSheet> {
  final _rejectedCtrl = TextEditingController(text: '0');
  final _remarksCtrl = TextEditingController();

  bool _damage = false;
  bool _saving = false;

  @override
  void dispose() {
    _rejectedCtrl.dispose();
    _remarksCtrl.dispose();
    super.dispose();
  }

  double get _rejected => double.tryParse(_rejectedCtrl.text) ?? 0;

  double get _finalEarning =>
      (widget.assignment.quantity - _rejected).clamp(0, double.infinity) *
      widget.assignment.rate;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final a = widget.assignment;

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
            Text('Complete Work',
                style: AppTextStyles.titleMedium.copyWith(
                  color: isDark
                      ? AppColors.textPrimaryDark
                      : AppColors.textPrimaryLight,
                )),
            Text(
              '${a.workerName} · ${WorkType.label(a.workType)} '
              '${a.garmentCategory} × ${a.quantity.toStringAsFixed(0)}',
              style: AppTextStyles.bodySmall.copyWith(
                color: isDark
                    ? AppColors.textSecondaryDark
                    : AppColors.textSecondaryLight,
              ),
            ),
            const SizedBox(height: 16),

            TextField(
              controller: _rejectedCtrl,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'Rejected quantity',
                helperText: 'Jo dobara karna paray — is ki kamai nahi banegi',
              ),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 14),

            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: _damage,
              onChanged: (v) => setState(() => _damage = v),
              title: const Text('Damage report'),
              subtitle: const Text('Performance score pe asar parega'),
            ),

            TextField(
              controller: _remarksCtrl,
              decoration: const InputDecoration(labelText: 'Remarks'),
            ),

            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: AppColors.success.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Final earning',
                      style: AppTextStyles.bodySmall
                          .copyWith(color: AppColors.success)),
                  Text('Rs. ${_finalEarning.toStringAsFixed(0)}',
                      style: AppTextStyles.titleSmall
                          .copyWith(color: AppColors.success)),
                ],
              ),
            ),

            const SizedBox(height: 18),
            LPButton(
              label: _saving ? 'Saving...' : 'Mark Completed',
              onPressed: _saving
                  ? null
                  : () async {
                      setState(() => _saving = true);

                      await ref
                          .read(workAssignmentRepositoryProvider)
                          .complete(
                            a.id,
                            rejectedQuantity: _rejected,
                            damageReported: _damage,
                            remarks: _remarksCtrl.text.trim().isEmpty
                                ? null
                                : _remarksCtrl.text.trim(),
                          );

                      ref.invalidate(workAssignmentListProvider);
                      ref.invalidate(workerPerformanceProvider);
                      if (a.orderId != null) {
                        ref.invalidate(orderAssignmentsProvider(a.orderId!));
                      }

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
