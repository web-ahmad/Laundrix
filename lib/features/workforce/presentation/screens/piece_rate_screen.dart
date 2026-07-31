import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../shared/widgets/lp_button.dart';
import '../../../auth/domain/entities/user_entity.dart';
import '../../../employees/presentation/providers/employee_provider.dart';
import '../../domain/entities/workforce_entities.dart';
import '../providers/workforce_provider.dart';

/// Piece rate list — "Shirt Iron = Rs. 20, Suit Iron = Rs. 80".
///
/// Default rates poore business pe lagte hain; kisi worker ka alag rate ho
/// to us ki apni row bana di jati hai jo default ko override karti hai.
class PieceRateScreen extends ConsumerWidget {
  const PieceRateScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final ratesAsync = ref.watch(pieceRateListProvider);

    return Scaffold(
      backgroundColor: isDark ? AppColors.bgDark : AppColors.bgLight,
      appBar: AppBar(title: const Text('Piece Rates')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showModalBottomSheet<void>(
          context: context,
          isScrollControlled: true,
          backgroundColor: Colors.transparent,
          builder: (_) => const _RateSheet(),
        ),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add Rate'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
      ),
      body: RefreshIndicator(
        onRefresh: () async => ref.invalidate(pieceRateListProvider),
        child: ratesAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => ListView(
            padding: const EdgeInsets.all(40),
            children: [Text('Rates load nahi huye\n$e',
                textAlign: TextAlign.center)],
          ),
          data: (rates) {
            if (rates.isEmpty) return _empty(isDark);

            final defaults = rates.where((r) => r.isDefault).toList();
            final custom = rates.where((r) => !r.isDefault).toList();

            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
              children: [
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.info_outline_rounded,
                          size: 18, color: AppColors.primary),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Kaam assign karte waqt rate yahin se uthta hai aur assignment pe save ho jata hai. Baad mein rate badalne se purani kamai nahi badalti.',
                          style: AppTextStyles.bodySmall.copyWith(
                            color: isDark
                                ? AppColors.textSecondaryDark
                                : AppColors.textSecondaryLight,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                if (defaults.isNotEmpty) ...[
                  _sectionHeader('Default rates (sab workers)', isDark),
                  ...defaults.map((r) => _rateTile(context, ref, r, isDark)),
                  const SizedBox(height: 20),
                ],

                if (custom.isNotEmpty) ...[
                  _sectionHeader('Worker-specific rates', isDark),
                  ...custom.map((r) => _rateTile(context, ref, r, isDark)),
                ],
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _sectionHeader(String text, bool isDark) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Text(text,
            style: AppTextStyles.titleSmall.copyWith(
              color:
                  isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
            )),
      );

  Widget _rateTile(
      BuildContext context, WidgetRef ref, PieceRateEntity rate, bool isDark) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
            color: isDark ? AppColors.borderDark : AppColors.borderLight),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.accent.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(_iconFor(rate.workType),
                color: AppColors.accent, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${WorkType.label(rate.workType)} — ${rate.garmentCategory}',
                    style: AppTextStyles.labelMedium.copyWith(
                      color: isDark
                          ? AppColors.textPrimaryDark
                          : AppColors.textPrimaryLight,
                    )),
                Text(
                  rate.isDefault
                      ? 'Sab workers'
                      : (rate.employeeName ?? 'Specific worker'),
                  style: AppTextStyles.bodySmall.copyWith(
                    color: isDark
                        ? AppColors.textSecondaryDark
                        : AppColors.textSecondaryLight,
                  ),
                ),
              ],
            ),
          ),
          Text('Rs. ${rate.rate.toStringAsFixed(0)}',
              style:
                  AppTextStyles.titleSmall.copyWith(color: AppColors.primary)),
          IconButton(
            icon: const Icon(Icons.delete_outline_rounded, size: 20),
            color: AppColors.error,
            onPressed: () async {
              await ref.read(pieceRateRepositoryProvider).delete(rate.id);
              ref.invalidate(pieceRateListProvider);
            },
          ),
        ],
      ),
    );
  }

  IconData _iconFor(String workType) {
    switch (workType) {
      case WorkType.iron:
        return Icons.iron_rounded;
      case WorkType.wash:
        return Icons.local_laundry_service_rounded;
      case WorkType.fold:
        return Icons.dry_cleaning_rounded;
      case WorkType.pack:
        return Icons.inventory_2_rounded;
      case WorkType.stitch:
        return Icons.content_cut_rounded;
      default:
        return Icons.work_rounded;
    }
  }

  Widget _empty(bool isDark) {
    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 80),
      children: [
        Icon(Icons.payments_outlined,
            size: 56, color: AppColors.primary.withValues(alpha: 0.5)),
        const SizedBox(height: 16),
        Text('Abhi koi piece rate nahi',
            textAlign: TextAlign.center,
            style: AppTextStyles.titleMedium.copyWith(
              color:
                  isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
            )),
        const SizedBox(height: 8),
        Text(
          'Jaise "Shirt Iron = Rs. 20". Piece-rate workers ki kamai isi hisab se banti hai.',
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
}

// ─── Add / edit rate ────────────────────────────────────────────────────────

class _RateSheet extends ConsumerStatefulWidget {
  const _RateSheet();

  @override
  ConsumerState<_RateSheet> createState() => _RateSheetState();
}

class _RateSheetState extends ConsumerState<_RateSheet> {
  final _rateCtrl = TextEditingController();

  String _category = AppConstants.garmentCategories.first;
  String _workType = WorkType.iron;
  String? _employeeId;

  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _rateCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final rate = double.tryParse(_rateCtrl.text) ?? 0;
    if (rate <= 0) {
      setState(() => _error = 'Rate likhein');
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });

    final error = await ref.read(pieceRateRepositoryProvider).upsertRate(
          garmentCategory: _category,
          workType: _workType,
          rate: rate,
          employeeId: _employeeId,
        );

    if (!mounted) return;

    if (error != null) {
      setState(() {
        _saving = false;
        _error = error;
      });
      return;
    }

    ref.invalidate(pieceRateListProvider);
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

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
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
              Text('Piece Rate',
                  style: AppTextStyles.titleMedium.copyWith(
                    color: isDark
                        ? AppColors.textPrimaryDark
                        : AppColors.textPrimaryLight,
                  )),
              const SizedBox(height: 16),

              DropdownButtonFormField<String>(
                initialValue: _workType,
                decoration: const InputDecoration(labelText: 'Work type'),
                items: WorkType.all
                    .map((w) => DropdownMenuItem(
                        value: w, child: Text(WorkType.label(w))))
                    .toList(),
                onChanged: (v) => setState(() => _workType = v!),
              ),
              const SizedBox(height: 14),

              DropdownButtonFormField<String>(
                initialValue: _category,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Garment'),
                items: AppConstants.garmentCategories
                    .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                    .toList(),
                onChanged: (v) => setState(() => _category = v!),
              ),
              const SizedBox(height: 14),

              DropdownButtonFormField<String?>(
                initialValue: _employeeId,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Applies to',
                  helperText: 'Khali chhorein to sab workers pe lagega',
                ),
                items: <DropdownMenuItem<String?>>[
                  const DropdownMenuItem(
                      value: null, child: Text('All workers (default)')),
                  ...workers.map((UserEntity w) => DropdownMenuItem<String?>(
                      value: w.id, child: Text(w.name))),
                ],
                onChanged: (v) => setState(() => _employeeId = v),
              ),
              const SizedBox(height: 14),

              TextField(
                controller: _rateCtrl,
                autofocus: true,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText: 'Rate per piece',
                  prefixText: 'Rs. ',
                  errorText: _error,
                ),
              ),

              const SizedBox(height: 20),
              LPButton(
                label: _saving ? 'Saving...' : 'Save Rate',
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
