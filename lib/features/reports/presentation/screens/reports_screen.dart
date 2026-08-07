import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../auth/domain/entities/user_entity.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../businesses/presentation/providers/branch_provider.dart';
import '../../../businesses/presentation/providers/business_provider.dart';
import '../../domain/entities/report_models.dart';
import '../../domain/services/report_export_service.dart';
import '../providers/report_provider.dart';
import '../widgets/report_chart.dart';

class ReportsScreen extends ConsumerWidget {
  const ReportsScreen({super.key});

  static final _dateFmt = DateFormat('d MMM yyyy');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final type = ref.watch(reportTypeProvider);
    final reportAsync = ref.watch(reportResultProvider);

    return Scaffold(
      backgroundColor: isDark ? AppColors.bgDark : AppColors.bgLight,
      appBar: AppBar(
        title: const Text('Reports'),
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.ios_share_rounded),
            tooltip: 'Export',
            onSelected: (action) =>
                _export(context, ref, action, reportAsync.valueOrNull),
            itemBuilder: (context) => const [
              PopupMenuItem(
                value: 'print',
                child: ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.print_rounded, size: 20),
                  title: Text('Print'),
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
      body: RefreshIndicator(
        onRefresh: () async => ref.invalidate(reportResultProvider),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          children: [
            _typePicker(ref, type, isDark),
            const SizedBox(height: 16),
            if (type.usesDateRange) _rangeBar(context, ref, isDark),
            if (type.supportsGrouping) ...[
              const SizedBox(height: 10),
              _groupingBar(ref, isDark),
            ],
            _branchFilter(ref, isDark),
            const SizedBox(height: 20),
            reportAsync.when(
              loading: () => const Padding(
                padding: EdgeInsets.symmetric(vertical: 60),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (e, _) => _errorBox('$e', isDark),
              data: (report) => _reportBody(report, isDark),
            ),
          ],
        ),
      ),
    );
  }

  // ── Report type picker ────────────────────────────────────────────────────
  Widget _typePicker(WidgetRef ref, ReportType current, bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 92,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: ReportType.values.length,
            separatorBuilder: (_, __) => const SizedBox(width: 10),
            itemBuilder: (context, i) {
              final t = ReportType.values[i];
              final selected = t == current;
              return GestureDetector(
                onTap: () => ref.read(reportTypeProvider.notifier).state = t,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  width: 112,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: selected
                        ? AppColors.primary.withValues(alpha: 0.12)
                        : (isDark
                            ? AppColors.surfaceDark
                            : AppColors.surfaceLight),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: selected
                          ? AppColors.primary
                          : (isDark
                              ? AppColors.borderDark
                              : AppColors.borderLight),
                      width: selected ? 1.5 : 1,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Icon(t.icon,
                          size: 20,
                          color: selected
                              ? AppColors.primary
                              : (isDark
                                  ? AppColors.textTertiaryDark
                                  : AppColors.textTertiaryLight)),
                      Text(
                        t.label,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.labelSmall.copyWith(
                          color: selected
                              ? AppColors.primary
                              : (isDark
                                  ? AppColors.textPrimaryDark
                                  : AppColors.textPrimaryLight),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 8),
        Text(current.description,
            style: AppTextStyles.bodySmall.copyWith(
              color: isDark
                  ? AppColors.textSecondaryDark
                  : AppColors.textSecondaryLight,
            )),
      ],
    );
  }

  // ── Date range ────────────────────────────────────────────────────────────
  Widget _rangeBar(BuildContext context, WidgetRef ref, bool isDark) {
    final (from, to) = ref.watch(reportRangeProvider);

    void setRange(DateTime f, DateTime t) =>
        ref.read(reportRangeProvider.notifier).state = (f, t);

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final endOfToday = DateTime(now.year, now.month, now.day, 23, 59, 59);

    final presets = <String, VoidCallback>{
      'Today': () => setRange(today, endOfToday),
      '7 days': () =>
          setRange(today.subtract(const Duration(days: 6)), endOfToday),
      'This month': () => setRange(DateTime(now.year, now.month, 1), endOfToday),
      'This year': () => setRange(DateTime(now.year, 1, 1), endOfToday),
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 38,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: presets.entries
                .map((e) => Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ActionChip(
                        label: Text(e.key),
                        onPressed: e.value,
                      ),
                    ))
                .toList(),
          ),
        ),
        const SizedBox(height: 8),
        InkWell(
          onTap: () async {
            final picked = await showDateRangePicker(
              context: context,
              initialDateRange: DateTimeRange(start: from, end: to),
              firstDate: DateTime(now.year - 3),
              lastDate: endOfToday,
            );
            if (picked != null) {
              setRange(
                picked.start,
                DateTime(picked.end.year, picked.end.month, picked.end.day,
                    23, 59, 59),
              );
            }
          },
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                  color: isDark ? AppColors.borderDark : AppColors.borderLight),
            ),
            child: Row(
              children: [
                const Icon(Icons.date_range_rounded,
                    size: 18, color: AppColors.primary),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    '${_dateFmt.format(from)}  —  ${_dateFmt.format(to)}',
                    style: AppTextStyles.labelMedium.copyWith(
                      color: isDark
                          ? AppColors.textPrimaryDark
                          : AppColors.textPrimaryLight,
                    ),
                  ),
                ),
                Icon(Icons.edit_calendar_rounded,
                    size: 16,
                    color: isDark
                        ? AppColors.textTertiaryDark
                        : AppColors.textTertiaryLight),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _groupingBar(WidgetRef ref, bool isDark) {
    final current = ref.watch(reportGroupingProvider);

    return SizedBox(
      height: 38,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: ReportGrouping.values
            .map((g) => Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    selected: current == g,
                    label: Text(g.label),
                    onSelected: (_) =>
                        ref.read(reportGroupingProvider.notifier).state = g,
                  ),
                ))
            .toList(),
      ),
    );
  }

  /// Branch filter sirf un logon ko dikhta hai jo sab branches dekh sakte hain.
  Widget _branchFilter(WidgetRef ref, bool isDark) {
    final user = ref.watch(currentUserProvider);
    final canSeeAll = user != null &&
        (user.role == UserRole.businessOwner ||
            user.role == UserRole.superAdmin);

    if (!canSeeAll) return const SizedBox.shrink();

    final branches = ref.watch(branchListProvider).branches;
    if (branches.length < 2) return const SizedBox.shrink();

    final selected = ref.watch(reportBranchFilterProvider);

    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: SizedBox(
        height: 38,
        child: ListView(
          scrollDirection: Axis.horizontal,
          children: [
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: FilterChip(
                selected: selected == null,
                label: const Text('All branches'),
                onSelected: (_) =>
                    ref.read(reportBranchFilterProvider.notifier).state = null,
              ),
            ),
            ...branches.map((b) => Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(
                    selected: selected == b.id,
                    label: Text(b.name),
                    onSelected: (sel) => ref
                        .read(reportBranchFilterProvider.notifier)
                        .state = sel ? b.id : null,
                  ),
                )),
          ],
        ),
      ),
    );
  }

  // ── Report body ───────────────────────────────────────────────────────────
  Widget _reportBody(ReportResult report, bool isDark) {
    if (report.isEmpty) {
      return Container(
        padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 24),
        decoration: BoxDecoration(
          color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
              color: isDark ? AppColors.borderDark : AppColors.borderLight),
        ),
        child: Column(
          children: [
            Icon(report.type.icon,
                size: 48, color: AppColors.primary.withValues(alpha: 0.4)),
            const SizedBox(height: 14),
            Text('Is arse mein koi data nahi',
                style: AppTextStyles.titleMedium.copyWith(
                  color: isDark
                      ? AppColors.textPrimaryDark
                      : AppColors.textPrimaryLight,
                )),
            const SizedBox(height: 6),
            Text('Doosri tareekhein ya doosri report chun kar dekhein.',
                textAlign: TextAlign.center,
                style: AppTextStyles.bodySmall.copyWith(
                  color: isDark
                      ? AppColors.textSecondaryDark
                      : AppColors.textSecondaryLight,
                )),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (report.metrics.isNotEmpty) ...[
          _metrics(report, isDark),
          const SizedBox(height: 16),
        ],
        if (report.series.isNotEmpty) ...[
          ReportChart(
            points: report.series,
            label: report.seriesLabel ?? report.title,
            isDark: isDark,
          ),
          const SizedBox(height: 16),
        ],
        _table(report, isDark),
        if (report.note != null) ...[
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.info_outline_rounded,
                  size: 14,
                  color: isDark
                      ? AppColors.textTertiaryDark
                      : AppColors.textTertiaryLight),
              const SizedBox(width: 6),
              Expanded(
                child: Text(report.note!,
                    style: AppTextStyles.bodySmall.copyWith(
                      fontSize: 11,
                      color: isDark
                          ? AppColors.textSecondaryDark
                          : AppColors.textSecondaryLight,
                    )),
              ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _metrics(ReportResult report, bool isDark) {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: report.metrics.map((m) {
        return Container(
          width: 152,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
                color: isDark ? AppColors.borderDark : AppColors.borderLight),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(m.label.toUpperCase(),
                  style: AppTextStyles.bodySmall.copyWith(
                    fontSize: 10,
                    letterSpacing: 0.5,
                    color: isDark
                        ? AppColors.textTertiaryDark
                        : AppColors.textTertiaryLight,
                  )),
              const SizedBox(height: 6),
              Text(formatCell(m.value, m.kind),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.titleSmall
                      .copyWith(color: AppColors.primary)),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _table(ReportResult report, bool isDark) {
    final headerColor = isDark ? AppColors.surfaceDark2 : AppColors.surfaceLight2;

    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
            color: isDark ? AppColors.borderDark : AppColors.borderLight),
      ),
      clipBehavior: Clip.antiAlias,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          headingRowColor: WidgetStatePropertyAll(headerColor),
          headingRowHeight: 42,
          dataRowMinHeight: 40,
          dataRowMaxHeight: 48,
          columnSpacing: 22,
          horizontalMargin: 16,
          columns: report.columns
              .map((c) => DataColumn(
                    numeric: c.isNumeric,
                    label: Text(c.label,
                        style: AppTextStyles.labelSmall.copyWith(
                          color: isDark
                              ? AppColors.textSecondaryDark
                              : AppColors.textSecondaryLight,
                        )),
                  ))
              .toList(),
          rows: report.rows.map((row) {
            return DataRow(
              cells: List.generate(report.columns.length, (i) {
                final column = report.columns[i];
                final value = i < row.length ? row[i] : null;
                final text = formatCell(value, column.kind);

                // Inventory ka LOW badge — nazar mein aana chahiye.
                final isLowBadge = text == 'LOW';

                return DataCell(
                  isLowBadge
                      ? Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppColors.error.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text('LOW',
                              style: AppTextStyles.labelSmall
                                  .copyWith(color: AppColors.error)),
                        )
                      : Text(
                          text,
                          style: AppTextStyles.bodySmall.copyWith(
                            color: isDark
                                ? AppColors.textPrimaryDark
                                : AppColors.textPrimaryLight,
                            fontFeatures: column.isNumeric
                                ? const [FontFeature.tabularFigures()]
                                : null,
                          ),
                        ),
                );
              }),
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _errorBox(String message, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.error.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          const Icon(Icons.cloud_off_rounded,
              color: AppColors.error, size: 32),
          const SizedBox(height: 10),
          Text('Report nahi ban saki',
              style: AppTextStyles.titleSmall
                  .copyWith(color: AppColors.error)),
          const SizedBox(height: 4),
          Text(message,
              textAlign: TextAlign.center,
              style: AppTextStyles.bodySmall.copyWith(
                color: isDark
                    ? AppColors.textSecondaryDark
                    : AppColors.textSecondaryLight,
              )),
        ],
      ),
    );
  }

  // ── Export ────────────────────────────────────────────────────────────────
  Future<void> _export(
    BuildContext context,
    WidgetRef ref,
    String action,
    ReportResult? report,
  ) async {
    final messenger = ScaffoldMessenger.of(context);

    if (report == null || report.isEmpty) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Pehle koi data wali report kholein')),
      );
      return;
    }

    final business = ref.read(businessSettingsProvider);

    try {
      switch (action) {
        case 'print':
          await reportExportService.printReport(
              report: report, business: business);
          break;
        case 'pdf':
          await reportExportService.sharePdf(
              report: report, business: business);
          break;
        case 'csv':
          await reportExportService.shareCsv(report);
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
