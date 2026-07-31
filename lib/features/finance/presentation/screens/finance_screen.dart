import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../shared/widgets/lp_stat_card.dart';
import '../../../businesses/presentation/providers/business_provider.dart';
import '../../domain/entities/expense_entity.dart';
import '../../domain/services/finance_report_service.dart';
import '../providers/finance_provider.dart';

class FinanceScreen extends ConsumerWidget {
  const FinanceScreen({super.key});

  static final _dateFmt = DateFormat('d MMM');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final summaryAsync = ref.watch(financeSummaryProvider);
    final expensesAsync = ref.watch(expenseListProvider);
    final period = ref.watch(financePeriodProvider);

    return Scaffold(
      backgroundColor: isDark ? AppColors.bgDark : AppColors.bgLight,
      appBar: AppBar(
        title: const Text('Finance & Reports'),
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.ios_share_rounded),
            tooltip: 'Export',
            onSelected: (action) =>
                _export(context, ref, action, summaryAsync, expensesAsync),
            itemBuilder: (context) => const [
              PopupMenuItem(
                value: 'print',
                child: ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.print_rounded, size: 20),
                  title: Text('Print report'),
                ),
              ),
              PopupMenuItem(
                value: 'pdf',
                child: ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.picture_as_pdf_rounded, size: 20),
                  title: Text('Share PDF'),
                ),
              ),
              PopupMenuItem(
                value: 'csv',
                child: ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.table_chart_rounded, size: 20),
                  title: Text('Export CSV'),
                  subtitle: Text('Excel mein khulti hai',
                      style: TextStyle(fontSize: 11)),
                ),
              ),
            ],
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/finance/add-expense'),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add Expense'),
        backgroundColor: AppColors.error,
        foregroundColor: Colors.white,
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(financeSummaryProvider);
          ref.invalidate(expenseListProvider);
        },
        child: summaryAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => ListView(
            padding: const EdgeInsets.all(40),
            children: [
              const Icon(Icons.cloud_off_rounded,
                  size: 48, color: AppColors.error),
              const SizedBox(height: 16),
              Text('Finance data load nahi hua\n$e',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.bodySmall),
            ],
          ),
          data: (summary) => ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
            children: [
              _periodSelector(ref, period, isDark),
              const SizedBox(height: 16),
              _kpiGrid(summary, isDark),
              const SizedBox(height: 16),
              _outstandingCard(summary, isDark),
              if (summary.revenueByMethod.isNotEmpty) ...[
                const SizedBox(height: 16),
                _breakdownCard(
                  title: 'Revenue by method',
                  data: summary.revenueByMethod,
                  color: AppColors.success,
                  isDark: isDark,
                ),
              ],
              if (summary.expensesByCategory.isNotEmpty) ...[
                const SizedBox(height: 16),
                _breakdownCard(
                  title: 'Expenses by category',
                  data: summary.expensesByCategory,
                  color: AppColors.error,
                  isDark: isDark,
                ),
              ],
              const SizedBox(height: 24),
              Text('Recent Expenses',
                  style: AppTextStyles.titleMedium.copyWith(
                    color: isDark
                        ? AppColors.textPrimaryDark
                        : AppColors.textPrimaryLight,
                  )),
              const SizedBox(height: 12),
              expensesAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => Text('Expenses load nahi huye',
                    style: AppTextStyles.bodySmall
                        .copyWith(color: AppColors.error)),
                data: (expenses) => expenses.isEmpty
                    ? _emptyExpenses(isDark)
                    : Column(
                        children: expenses
                            .take(30)
                            .map((e) => _expenseTile(context, ref, e, isDark))
                            .toList(),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Period ────────────────────────────────────────────────────────────────
  Widget _periodSelector(WidgetRef ref, FinancePeriod current, bool isDark) {
    return SizedBox(
      height: 38,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          FinancePeriod.today,
          FinancePeriod.week,
          FinancePeriod.month,
          FinancePeriod.year,
        ].map((p) {
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              selected: current == p,
              label: Text(p.label),
              onSelected: (_) =>
                  ref.read(financePeriodProvider.notifier).state = p,
            ),
          );
        }).toList(),
      ),
    );
  }

  // ── KPIs ──────────────────────────────────────────────────────────────────
  Widget _kpiGrid(FinanceSummary s, bool isDark) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: LPStatCard(
                title: 'Revenue',
                value: 'Rs. ${_fmt(s.revenue)}',
                icon: Icons.trending_up_rounded,
                color: AppColors.success,
              ).animate().fadeIn(delay: 100.ms).slideY(begin: 0.1, end: 0),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: LPStatCard(
                title: 'Expenses',
                value: 'Rs. ${_fmt(s.expenses)}',
                icon: Icons.trending_down_rounded,
                color: AppColors.error,
              ).animate().fadeIn(delay: 200.ms).slideY(begin: 0.1, end: 0),
            ),
          ],
        ),
        const SizedBox(height: 12),
        LPStatCard(
          title: 'Net Profit  ·  ${s.profitMargin.toStringAsFixed(1)}% margin',
          value: 'Rs. ${_fmt(s.netProfit)}',
          icon: Icons.account_balance_wallet_rounded,
          color: s.netProfit >= 0
              ? AppColors.memberPlatinum
              : AppColors.error,
        ).animate().fadeIn(delay: 300.ms).slideY(begin: 0.1, end: 0),
      ],
    );
  }

  // ── Outstanding ───────────────────────────────────────────────────────────
  Widget _outstandingCard(FinanceSummary s, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
            color: isDark ? AppColors.borderDark : AppColors.borderLight),
      ),
      child: Column(
        children: [
          _row('Customer dues (aana hai)', 'Rs. ${_fmt(s.customerDues)}',
              isDark, AppColors.warning),
          const Divider(height: 18),
          _row('Vendor dues (dena hai)', 'Rs. ${_fmt(s.vendorDues)}', isDark,
              AppColors.error),
          const Divider(height: 18),
          _row('Tax collected', 'Rs. ${_fmt(s.taxCollected)}', isDark, null),
          const Divider(height: 18),
          _row('Orders', '${s.ordersCount}', isDark, null),
          const Divider(height: 18),
          _row('Average order', 'Rs. ${_fmt(s.averageOrderValue)}', isDark, null),
        ],
      ),
    ).animate().fadeIn(delay: 400.ms);
  }

  Widget _breakdownCard({
    required String title,
    required Map<String, double> data,
    required Color color,
    required bool isDark,
  }) {
    final entries = data.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final max = entries.first.value;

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
                color: isDark
                    ? AppColors.textPrimaryDark
                    : AppColors.textPrimaryLight,
              )),
          const SizedBox(height: 14),
          ...entries.map((e) {
            final fraction = max == 0 ? 0.0 : e.value / max;
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(e.key,
                          style: AppTextStyles.bodySmall.copyWith(
                            color: isDark
                                ? AppColors.textSecondaryDark
                                : AppColors.textSecondaryLight,
                          )),
                      Text('Rs. ${_fmt(e.value)}',
                          style:
                              AppTextStyles.labelMedium.copyWith(color: color)),
                    ],
                  ),
                  const SizedBox(height: 5),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: fraction,
                      minHeight: 5,
                      backgroundColor: color.withValues(alpha: 0.12),
                      valueColor: AlwaysStoppedAnimation(color),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _expenseTile(
      BuildContext context, WidgetRef ref, ExpenseEntity e, bool isDark) {
    return Dismissible(
      key: ValueKey(e.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        margin: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(
          color: AppColors.error,
          borderRadius: BorderRadius.circular(14),
        ),
        child: const Icon(Icons.delete_rounded, color: Colors.white),
      ),
      onDismissed: (_) async {
        await ref.read(financeRepositoryProvider).deleteExpense(e.id);
        ref.invalidate(expenseListProvider);
        ref.invalidate(financeSummaryProvider);
      },
      child: Container(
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
                color: AppColors.error.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.arrow_outward_rounded,
                  color: AppColors.error, size: 18),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(e.title,
                      style: AppTextStyles.labelMedium.copyWith(
                        color: isDark
                            ? AppColors.textPrimaryDark
                            : AppColors.textPrimaryLight,
                      )),
                  Text(
                    '${e.category} · ${_dateFmt.format(e.expenseDate)} · ${e.paymentMethod}',
                    style: AppTextStyles.bodySmall.copyWith(
                      color: isDark
                          ? AppColors.textSecondaryDark
                          : AppColors.textSecondaryLight,
                    ),
                  ),
                ],
              ),
            ),
            Text('- Rs. ${_fmt(e.amount)}',
                style:
                    AppTextStyles.labelMedium.copyWith(color: AppColors.error)),
          ],
        ),
      ),
    );
  }

  Widget _emptyExpenses(bool isDark) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
            color: isDark ? AppColors.borderDark : AppColors.borderLight),
      ),
      child: Column(
        children: [
          Icon(Icons.receipt_long_outlined,
              size: 40, color: AppColors.primary.withValues(alpha: 0.5)),
          const SizedBox(height: 10),
          Text('Is arse mein koi kharcha nahi',
              style: AppTextStyles.bodyMedium.copyWith(
                color: isDark
                    ? AppColors.textSecondaryDark
                    : AppColors.textSecondaryLight,
              )),
        ],
      ),
    );
  }

  Widget _row(String label, String value, bool isDark, Color? valueColor) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label,
            style: AppTextStyles.bodySmall.copyWith(
              color: isDark
                  ? AppColors.textSecondaryDark
                  : AppColors.textSecondaryLight,
            )),
        Text(value,
            style: AppTextStyles.labelMedium.copyWith(
              color: valueColor ??
                  (isDark
                      ? AppColors.textPrimaryDark
                      : AppColors.textPrimaryLight),
            )),
      ],
    );
  }

  static String _fmt(double v) =>
      NumberFormat('#,##0').format(v);

  // ── Export ────────────────────────────────────────────────────────────────
  Future<void> _export(
    BuildContext context,
    WidgetRef ref,
    String action,
    AsyncValue<FinanceSummary> summaryAsync,
    AsyncValue<List<ExpenseEntity>> expensesAsync,
  ) async {
    final summary = summaryAsync.valueOrNull;
    final expenses = expensesAsync.valueOrNull ?? const <ExpenseEntity>[];
    final messenger = ScaffoldMessenger.of(context);

    if (summary == null) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Data abhi load ho raha hai')),
      );
      return;
    }

    final business = ref.read(businessSettingsProvider);

    try {
      switch (action) {
        case 'print':
          await financeReportService.printReport(
              summary: summary, expenses: expenses, business: business);
          break;
        case 'pdf':
          await financeReportService.sharePdf(
              summary: summary, expenses: expenses, business: business);
          break;
        case 'csv':
          await financeReportService.shareCsv(
              summary: summary, expenses: expenses);
          break;
      }
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(
          content: Text('Export nahi ho saka: $e'),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }
}
