import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_text_styles.dart';
import '../../../../businesses/presentation/providers/business_provider.dart';
import '../../../../reports/domain/entities/report_models.dart';
import '../../../../reports/domain/services/report_export_service.dart';
import '../../../../reports/presentation/widgets/report_chart.dart';

/// Platform ka arsa — sab businesses ka moazna isi range pe hota hai.
final platformReportRangeProvider = StateProvider<(DateTime, DateTime)>((ref) {
  final now = DateTime.now();
  return (
    DateTime(now.year, now.month, 1),
    DateTime(now.year, now.month, now.day, 23, 59, 59),
  );
});

/// Har business ki karkardagi — `get_platform_report()` RPC se.
///
/// RPC is liye ke RLS Super Admin ko dusre business ke orders nahi parhne
/// deti; function sirf jama shuda numbers deta hai.
final platformReportProvider = FutureProvider<ReportResult>((ref) async {
  final (from, to) = ref.watch(platformReportRangeProvider);

  final data = await Supabase.instance.client.rpc(
    'get_platform_report',
    params: {
      'p_from': from.toIso8601String(),
      'p_to': to.toIso8601String(),
    },
  );

  double num_(dynamic v) => (v as num?)?.toDouble() ?? 0;

  final rows = <List<Object?>>[];
  double gross = 0, collected = 0, outstanding = 0;
  int activeCount = 0;
  final series = <ReportPoint>[];

  for (final r in (data as List? ?? [])) {
    final map = r as Map<String, dynamic>;
    final name = map['business_name'] as String? ?? '—';
    final g = num_(map['gross_sales']);

    gross += g;
    collected += num_(map['collected']);
    outstanding += num_(map['outstanding']);
    if (map['is_active'] == true) activeCount++;

    rows.add([
      name,
      map['is_active'] == true ? 'Active' : 'Suspended',
      num_(map['users_count']),
      num_(map['orders_count']),
      g,
      num_(map['collected']),
      num_(map['outstanding']),
    ]);

    if (g > 0) series.add(ReportPoint(name, g));
  }

  return ReportResult(
    type: ReportType.branch,
    title: 'Platform Report',
    from: from,
    to: to,
    columns: const [
      ReportColumn('Business'),
      ReportColumn('Status'),
      ReportColumn('Users', kind: CellKind.number),
      ReportColumn('Orders', kind: CellKind.number),
      ReportColumn('Gross', kind: CellKind.money),
      ReportColumn('Collected', kind: CellKind.money),
      ReportColumn('Outstanding', kind: CellKind.money),
    ],
    rows: rows,
    metrics: [
      ReportMetric('Businesses', rows.length.toDouble(), kind: CellKind.number),
      ReportMetric('Active', activeCount.toDouble(), kind: CellKind.number),
      ReportMetric('Gross sales', gross),
      ReportMetric('Collected', collected),
      ReportMetric('Outstanding', outstanding),
    ],
    series: series.take(10).toList(),
    seriesLabel: 'Gross sales by business',
    note: 'Order banne ki tareekh ke hisab se, sab businesses ka jama.',
  );
});

class SuperAdminReportsTab extends ConsumerWidget {
  const SuperAdminReportsTab({super.key});

  static final _dateFmt = DateFormat('d MMM yyyy');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final reportAsync = ref.watch(platformReportProvider);

    return RefreshIndicator(
      onRefresh: () async => ref.invalidate(platformReportProvider),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: [
          _rangeBar(context, ref, isDark),
          const SizedBox(height: 16),
          reportAsync.when(
            loading: () => const Padding(
              padding: EdgeInsets.symmetric(vertical: 60),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (e, _) => _error('$e', isDark),
            data: (report) => _body(context, ref, report, isDark),
          ),
        ],
      ),
    );
  }

  Widget _rangeBar(BuildContext context, WidgetRef ref, bool isDark) {
    final (from, to) = ref.watch(platformReportRangeProvider);
    final now = DateTime.now();
    final endOfToday = DateTime(now.year, now.month, now.day, 23, 59, 59);

    return Row(
      children: [
        Expanded(
          child: InkWell(
            onTap: () async {
              final picked = await showDateRangePicker(
                context: context,
                initialDateRange: DateTimeRange(start: from, end: to),
                firstDate: DateTime(now.year - 3),
                lastDate: endOfToday,
              );
              if (picked != null) {
                ref.read(platformReportRangeProvider.notifier).state = (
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
                    color:
                        isDark ? AppColors.borderDark : AppColors.borderLight),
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
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        PopupMenuButton<String>(
          icon: const Icon(Icons.ios_share_rounded),
          tooltip: 'Export',
          onSelected: (action) async {
            final report = ref.read(platformReportProvider).valueOrNull;
            if (report == null || report.isEmpty) return;

            final business = ref.read(businessSettingsProvider);
            if (action == 'pdf') {
              await reportExportService.sharePdf(
                  report: report, business: business);
            } else {
              await reportExportService.shareCsv(report);
            }
          },
          itemBuilder: (context) => const [
            PopupMenuItem(value: 'pdf', child: Text('Share PDF')),
            PopupMenuItem(value: 'csv', child: Text('Export CSV')),
          ],
        ),
      ],
    );
  }

  Widget _body(BuildContext context, WidgetRef ref, ReportResult report,
      bool isDark) {
    if (report.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 60),
        child: Column(
          children: [
            Icon(Icons.analytics_rounded,
                size: 56, color: AppColors.primary.withValues(alpha: 0.35)),
            const SizedBox(height: 14),
            Text('Koi business nahi',
                style: AppTextStyles.titleMedium.copyWith(
                  color: isDark
                      ? AppColors.textPrimaryDark
                      : AppColors.textPrimaryLight,
                )),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: report.metrics
              .map((m) => Container(
                    width: 150,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: isDark
                          ? AppColors.surfaceDark
                          : AppColors.surfaceLight,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                          color: isDark
                              ? AppColors.borderDark
                              : AppColors.borderLight),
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
                  ))
              .toList(),
        ),
        const SizedBox(height: 16),
        if (report.series.isNotEmpty) ...[
          ReportChart(
            points: report.series,
            label: report.seriesLabel ?? '',
            isDark: isDark,
          ),
          const SizedBox(height: 16),
        ],
        Container(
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
              headingRowColor: WidgetStatePropertyAll(
                  isDark ? AppColors.surfaceDark2 : AppColors.surfaceLight2),
              headingRowHeight: 42,
              dataRowMinHeight: 40,
              dataRowMaxHeight: 48,
              columnSpacing: 20,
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
                    final text = formatCell(
                        i < row.length ? row[i] : null, column.kind);
                    final suspended = text == 'Suspended';

                    return DataCell(Text(
                      text,
                      style: AppTextStyles.bodySmall.copyWith(
                        color: suspended
                            ? AppColors.error
                            : (isDark
                                ? AppColors.textPrimaryDark
                                : AppColors.textPrimaryLight),
                        fontFeatures: column.isNumeric
                            ? const [FontFeature.tabularFigures()]
                            : null,
                      ),
                    ));
                  }),
                );
              }).toList(),
            ),
          ),
        ),
        if (report.note != null) ...[
          const SizedBox(height: 10),
          Text(report.note!,
              style: AppTextStyles.bodySmall.copyWith(
                fontSize: 11,
                color: isDark
                    ? AppColors.textSecondaryDark
                    : AppColors.textSecondaryLight,
              )),
        ],
      ],
    );
  }

  Widget _error(String message, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.error.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          const Icon(Icons.cloud_off_rounded, color: AppColors.error, size: 32),
          const SizedBox(height: 10),
          Text('Platform report nahi bani',
              style: AppTextStyles.titleSmall.copyWith(color: AppColors.error)),
          const SizedBox(height: 4),
          Text(
            message.contains('get_platform_report')
                ? 'Lagta hai migration 0013 abhi nahi chali.'
                : message,
            textAlign: TextAlign.center,
            style: AppTextStyles.bodySmall.copyWith(
              color: isDark
                  ? AppColors.textSecondaryDark
                  : AppColors.textSecondaryLight,
            ),
          ),
        ],
      ),
    );
  }
}
