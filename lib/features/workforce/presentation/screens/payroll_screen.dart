import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../shared/widgets/lp_button.dart';
import '../../../auth/domain/entities/user_entity.dart';
import '../../../businesses/presentation/providers/business_provider.dart';
import '../../../employees/presentation/providers/employee_provider.dart';
import '../../domain/entities/workforce_entities.dart';
import '../../domain/services/payslip_service.dart';
import '../providers/workforce_provider.dart';

/// Payroll dashboard — har worker ka is mahine ka hisab, payslip, aur performance.
class PayrollScreen extends ConsumerWidget {
  const PayrollScreen({super.key});

  static final _monthFmt = DateFormat('MMMM yyyy');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final (from, to) = ref.watch(payrollPeriodProvider);
    final employees = ref.watch(employeeListProvider).employees;
    final payslipsAsync = ref.watch(payslipListProvider);
    final performanceAsync = ref.watch(workerPerformanceProvider);

    final staff = employees
        .where((e) => e.role != UserRole.customer && e.isActive)
        .toList();

    return Scaffold(
      backgroundColor: isDark ? AppColors.bgDark : AppColors.bgLight,
      appBar: AppBar(
        title: const Text('Payroll'),
        actions: [
          IconButton(
            tooltip: 'Attendance',
            icon: const Icon(Icons.fact_check_rounded),
            onPressed: () => context.push('/attendance'),
          ),
          IconButton(
            tooltip: 'Piece rates',
            icon: const Icon(Icons.price_change_rounded),
            onPressed: () => context.push('/piece-rates'),
          ),
          IconButton(
            tooltip: 'Print payroll report',
            icon: const Icon(Icons.print_rounded),
            onPressed: () async {
              final payslips = payslipsAsync.valueOrNull ?? const [];
              if (payslips.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                      content: Text('Pehle payslips generate karein')),
                );
                return;
              }
              await payslipService.printPayrollReport(
                payslips: payslips,
                business: ref.read(businessSettingsProvider),
                periodStart: from,
              );
            },
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(payslipListProvider);
          ref.invalidate(workerPerformanceProvider);
        },
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          children: [
            _periodBar(context, ref, from, to, isDark),
            const SizedBox(height: 16),
            payslipsAsync.when(
              loading: () => const SizedBox.shrink(),
              error: (_, __) => const SizedBox.shrink(),
              data: (payslips) => _totalsCard(payslips, isDark),
            ),
            const SizedBox(height: 20),
            if (staff.isEmpty)
              Padding(
                padding: const EdgeInsets.all(40),
                child: Text(
                  'Koi staff nahi mila.\nPehle Employees mein staff add karein.',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: isDark
                        ? AppColors.textSecondaryDark
                        : AppColors.textSecondaryLight,
                  ),
                ),
              )
            else
              ...staff.map((e) => _WorkerCard(
                    employee: e,
                    isDark: isDark,
                    payslip: payslipsAsync.valueOrNull
                        ?.where((p) => p.employeeId == e.id)
                        .firstOrNull,
                    performance: performanceAsync.valueOrNull?[e.id],
                  )),
          ],
        ),
      ),
    );
  }

  Widget _periodBar(BuildContext context, WidgetRef ref, DateTime from,
      DateTime to, bool isDark) {
    void shift(int months) {
      final next = DateTime(from.year, from.month + months, 1);
      ref.read(payrollPeriodProvider.notifier).state =
          (next, DateTime(next.year, next.month + 1, 0));
    }

    final isCurrentMonth = from.year == DateTime.now().year &&
        from.month == DateTime.now().month;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
            color: isDark ? AppColors.borderDark : AppColors.borderLight),
      ),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.chevron_left_rounded),
            onPressed: () => shift(-1),
          ),
          Expanded(
            child: Text(_monthFmt.format(from),
                textAlign: TextAlign.center,
                style: AppTextStyles.labelMedium.copyWith(
                  color: isDark
                      ? AppColors.textPrimaryDark
                      : AppColors.textPrimaryLight,
                )),
          ),
          IconButton(
            icon: const Icon(Icons.chevron_right_rounded),
            // Aane wale mahine ka payroll nahi banta.
            onPressed: isCurrentMonth ? null : () => shift(1),
          ),
        ],
      ),
    );
  }

  Widget _totalsCard(List<PayslipEntity> payslips, bool isDark) {
    final net = payslips.fold(0.0, (s, p) => s + p.netPayable);
    final paid = payslips
        .where((p) => p.status == PayslipStatus.paid)
        .fold(0.0, (s, p) => s + p.netPayable);
    final pending = net - paid;

    Widget tile(String label, double value, Color color) => Expanded(
          child: Column(
            children: [
              Text('Rs. ${NumberFormat('#,##0').format(value)}',
                  style: AppTextStyles.titleSmall.copyWith(color: color)),
              Text(label,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: isDark
                        ? AppColors.textSecondaryDark
                        : AppColors.textSecondaryLight,
                  )),
            ],
          ),
        );

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColors.primary.withValues(alpha: 0.1),
            AppColors.primary.withValues(alpha: 0.03),
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          tile('Total payroll', net, AppColors.primary),
          tile('Paid', paid, AppColors.success),
          tile('Pending', pending, AppColors.warning),
        ],
      ),
    );
  }
}

// ─── Worker card ────────────────────────────────────────────────────────────

class _WorkerCard extends ConsumerWidget {
  const _WorkerCard({
    required this.employee,
    required this.isDark,
    this.payslip,
    this.performance,
  });

  final UserEntity employee;
  final bool isDark;
  final PayslipEntity? payslip;
  final WorkerPerformance? performance;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final calcAsync = ref.watch(payrollCalculationProvider(employee.id));

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: payslip?.status == PayslipStatus.paid
              ? AppColors.success.withValues(alpha: 0.4)
              : (isDark ? AppColors.borderDark : AppColors.borderLight),
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: AppColors.primary.withValues(alpha: 0.12),
                child: Text(
                  employee.name.isNotEmpty
                      ? employee.name[0].toUpperCase()
                      : '?',
                  style: AppTextStyles.labelMedium
                      .copyWith(color: AppColors.primary),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(employee.name,
                        style: AppTextStyles.cardTitle.copyWith(
                          color: isDark
                              ? AppColors.textPrimaryDark
                              : AppColors.textPrimaryLight,
                        )),
                    Text(employee.role.displayName,
                        style: AppTextStyles.bodySmall.copyWith(
                          color: isDark
                              ? AppColors.textSecondaryDark
                              : AppColors.textSecondaryLight,
                        )),
                  ],
                ),
              ),
              if (payslip != null)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: (payslip!.status == PayslipStatus.paid
                            ? AppColors.success
                            : AppColors.warning)
                        .withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(payslip!.status.label,
                      style: AppTextStyles.labelSmall.copyWith(
                        color: payslip!.status == PayslipStatus.paid
                            ? AppColors.success
                            : AppColors.warning,
                      )),
                ),
            ],
          ),
          const SizedBox(height: 14),

          calcAsync.when(
            loading: () => const LinearProgressIndicator(minHeight: 2),
            error: (_, __) => Text('Hisab nahi ho saka',
                style:
                    AppTextStyles.bodySmall.copyWith(color: AppColors.error)),
            data: (calc) => Column(
              children: [
                _row('Present / Absent / Leave',
                    '${calc.presentDays} / ${calc.absentDays} / ${calc.leaveDays}'),
                if (calc.baseSalary > 0)
                  _row('Base salary', 'Rs. ${_fmt(calc.baseSalary)}'),
                if (calc.pieceEarnings > 0)
                  _row(
                      'Piece rate (${_fmt(calc.garmentsCompleted)} pcs)',
                      'Rs. ${_fmt(calc.pieceEarnings)}'),
                if (calc.overtimeAmount > 0)
                  _row('Overtime (${calc.overtimeHours.toStringAsFixed(1)}h)',
                      'Rs. ${_fmt(calc.overtimeAmount)}'),
                if (calc.absentDeduction > 0)
                  _row('Absence deduction',
                      '- Rs. ${_fmt(calc.absentDeduction)}',
                      color: AppColors.error),
                if (calc.advanceOutstanding > 0)
                  _row('Advance outstanding',
                      'Rs. ${_fmt(calc.advanceOutstanding)}',
                      color: AppColors.warning),
                const Divider(height: 18),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Net payable',
                        style: AppTextStyles.labelMedium.copyWith(
                          color: isDark
                              ? AppColors.textPrimaryDark
                              : AppColors.textPrimaryLight,
                        )),
                    Text(
                      'Rs. ${_fmt(payslip?.netPayable ?? calc.netPayable(advance: calc.advanceOutstanding))}',
                      style: AppTextStyles.titleSmall
                          .copyWith(color: AppColors.primary),
                    ),
                  ],
                ),
              ],
            ),
          ),

          if (performance != null && performance!.totalAssignments > 0) ...[
            const SizedBox(height: 12),
            _performanceStrip(performance!),
          ],

          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _miniButton(
                  icon: Icons.add_card_rounded,
                  label: 'Advance',
                  color: AppColors.warning,
                  onTap: () => _advanceDialog(context, ref),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 2,
                child: payslip == null
                    ? _miniButton(
                        icon: Icons.receipt_long_rounded,
                        label: 'Generate Payslip',
                        color: AppColors.primary,
                        onTap: () => _generate(context, ref),
                      )
                    : _miniButton(
                        icon: Icons.visibility_rounded,
                        label: 'View Payslip',
                        color: AppColors.primary,
                        onTap: () => _showPayslipSheet(context, ref),
                      ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _performanceStrip(WorkerPerformance p) {
    final score = p.productivityScore;
    final color = score >= 90
        ? AppColors.success
        : (score >= 75 ? AppColors.primary : AppColors.warning);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Productivity — ${p.grade}',
                  style: AppTextStyles.labelSmall.copyWith(color: color)),
              Text('${score.toStringAsFixed(0)}/100',
                  style: AppTextStyles.labelMedium.copyWith(color: color)),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: score / 100,
              minHeight: 4,
              backgroundColor: color.withValues(alpha: 0.15),
              valueColor: AlwaysStoppedAnimation(color),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _perfStat('Done', '${p.completedCount}'),
              _perfStat('Delayed', '${p.delayedCount}'),
              _perfStat('Rejected', _fmt(p.rejectedQuantity)),
              _perfStat('Damage', '${p.damageReports}'),
              if (p.avgHours != null)
                _perfStat('Avg', '${p.avgHours!.toStringAsFixed(1)}h'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _perfStat(String label, String value) => Column(
        children: [
          Text(value, style: AppTextStyles.labelSmall),
          Text(label,
              style: AppTextStyles.bodySmall.copyWith(
                fontSize: 10,
                color: isDark
                    ? AppColors.textSecondaryDark
                    : AppColors.textSecondaryLight,
              )),
        ],
      );

  Widget _row(String label, String value, {Color? color}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label,
                style: AppTextStyles.bodySmall.copyWith(
                  color: isDark
                      ? AppColors.textSecondaryDark
                      : AppColors.textSecondaryLight,
                )),
            Text(value,
                style: AppTextStyles.bodySmall.copyWith(
                  color: color ??
                      (isDark
                          ? AppColors.textPrimaryDark
                          : AppColors.textPrimaryLight),
                )),
          ],
        ),
      );

  Widget _miniButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 9),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 15, color: color),
            const SizedBox(width: 5),
            Text(label, style: AppTextStyles.labelSmall.copyWith(color: color)),
          ],
        ),
      ),
    );
  }

  static String _fmt(double v) => NumberFormat('#,##0').format(v);

  // ── Actions ───────────────────────────────────────────────────────────────

  Future<void> _advanceDialog(BuildContext context, WidgetRef ref) async {
    final amountCtrl = TextEditingController();
    final noteCtrl = TextEditingController();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Advance — ${employee.name}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: amountCtrl,
              autofocus: true,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Amount',
                prefixText: 'Rs. ',
                helperText: 'Agli salary se kaat liya jayega',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: noteCtrl,
              decoration: const InputDecoration(labelText: 'Note (optional)'),
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Give Advance')),
        ],
      ),
    );

    if (confirmed != true) return;

    final error = await ref.read(payrollRepositoryProvider).giveAdvance(
          employeeId: employee.id,
          amount: double.tryParse(amountCtrl.text) ?? 0,
          note: noteCtrl.text.trim().isEmpty ? null : noteCtrl.text.trim(),
        );

    ref.invalidate(payrollCalculationProvider(employee.id));

    if (error != null && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error), backgroundColor: AppColors.error),
      );
    }
  }

  Future<void> _generate(BuildContext context, WidgetRef ref) async {
    final (from, to) = ref.read(payrollPeriodProvider);
    final calc = await ref.read(payrollCalculationProvider(employee.id).future);

    if (!context.mounted) return;

    final bonusCtrl = TextEditingController();
    final deductCtrl = TextEditingController();
    // Jo advance abhi tak settle nahi hua, default mein poora kaat lete hain.
    final advanceCtrl =
        TextEditingController(text: calc.advanceOutstanding.toStringAsFixed(0));

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Generate Payslip'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: bonusCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                    labelText: 'Bonus', prefixText: 'Rs. '),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: deductCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Extra deduction',
                  prefixText: 'Rs. ',
                  helperText: 'Penalty wagera',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: advanceCtrl,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: 'Advance recovery',
                  prefixText: 'Rs. ',
                  helperText:
                      'Outstanding: Rs. ${_fmt(calc.advanceOutstanding)}',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Generate')),
        ],
      ),
    );

    if (confirmed != true) return;

    final error = await ref.read(payrollRepositoryProvider).generatePayslip(
          employeeId: employee.id,
          from: from,
          to: to,
          bonus: double.tryParse(bonusCtrl.text) ?? 0,
          extraDeductions: double.tryParse(deductCtrl.text) ?? 0,
          advanceDeducted: double.tryParse(advanceCtrl.text) ?? 0,
        );

    ref.invalidate(payslipListProvider);

    if (!context.mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(error ?? 'Payslip ban gaya'),
        backgroundColor: error != null ? AppColors.error : AppColors.success,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _showPayslipSheet(BuildContext context, WidgetRef ref) {
    final slip = payslip;
    if (slip == null) return;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _PayslipSheet(payslip: slip),
    );
  }
}

// ─── Payslip sheet ──────────────────────────────────────────────────────────

class _PayslipSheet extends ConsumerWidget {
  const _PayslipSheet({required this.payslip});

  final PayslipEntity payslip;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final business = ref.watch(businessSettingsProvider);
    final isPaid = payslip.status == PayslipStatus.paid;

    Widget row(String label, String value, {Color? color, bool bold = false}) =>
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(label,
                  style: (bold
                          ? AppTextStyles.labelMedium
                          : AppTextStyles.bodySmall)
                      .copyWith(
                    color: isDark
                        ? AppColors.textSecondaryDark
                        : AppColors.textSecondaryLight,
                  )),
              Text(value,
                  style: (bold
                          ? AppTextStyles.titleSmall
                          : AppTextStyles.bodySmall)
                      .copyWith(
                    color: color ??
                        (isDark
                            ? AppColors.textPrimaryDark
                            : AppColors.textPrimaryLight),
                  )),
            ],
          ),
        );

    return Container(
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
            Text(payslip.employeeName ?? 'Payslip',
                style: AppTextStyles.titleMedium.copyWith(
                  color: isDark
                      ? AppColors.textPrimaryDark
                      : AppColors.textPrimaryLight,
                )),
            Text(
              '${DateFormat('d MMM').format(payslip.periodStart)} — '
              '${DateFormat('d MMM yyyy').format(payslip.periodEnd)}',
              style: AppTextStyles.bodySmall.copyWith(
                color: isDark
                    ? AppColors.textSecondaryDark
                    : AppColors.textSecondaryLight,
              ),
            ),
            const Divider(height: 24),

            if (payslip.baseSalary > 0)
              row('Base salary', 'Rs. ${_WorkerCard._fmt(payslip.baseSalary)}'),
            if (payslip.pieceEarnings > 0)
              row('Piece earnings',
                  'Rs. ${_WorkerCard._fmt(payslip.pieceEarnings)}'),
            if (payslip.overtimeAmount > 0)
              row('Overtime', 'Rs. ${_WorkerCard._fmt(payslip.overtimeAmount)}'),
            if (payslip.bonus > 0)
              row('Bonus', 'Rs. ${_WorkerCard._fmt(payslip.bonus)}',
                  color: AppColors.success),
            if (payslip.deductions > 0)
              row('Deductions', '- Rs. ${_WorkerCard._fmt(payslip.deductions)}',
                  color: AppColors.error),
            if (payslip.advanceDeducted > 0)
              row('Advance recovered',
                  '- Rs. ${_WorkerCard._fmt(payslip.advanceDeducted)}',
                  color: AppColors.error),

            const Divider(height: 20),
            row('Net payable', 'Rs. ${_WorkerCard._fmt(payslip.netPayable)}',
                color: AppColors.primary, bold: true),

            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => payslipService.printPayslip(
                        payslip: payslip, business: business),
                    icon: const Icon(Icons.print_rounded, size: 18),
                    label: const Text('Print'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => payslipService.sharePayslip(
                        payslip: payslip, business: business),
                    icon: const Icon(Icons.share_rounded, size: 18),
                    label: const Text('Share'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            if (!isPaid)
              LPButton(
                label: 'Mark as Paid',
                prefixIcon: Icons.check_circle_outline_rounded,
                onPressed: () async {
                  final error = await ref
                      .read(payrollRepositoryProvider)
                      .markPaid(payslip.id);

                  ref.invalidate(payslipListProvider);

                  if (!context.mounted) return;
                  Navigator.of(context).pop();

                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(error ??
                          'Paid mark ho gaya — expense mein bhi darj'),
                      backgroundColor:
                          error != null ? AppColors.error : AppColors.success,
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                },
              )
            else
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.success.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  'Paid'
                  '${payslip.paidAt != null ? ' — ${DateFormat('d MMM yyyy').format(payslip.paidAt!)}' : ''}',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.labelMedium
                      .copyWith(color: AppColors.success),
                ),
              ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }
}
