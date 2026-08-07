import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../domain/entities/report_models.dart';

/// Report ka bar chart.
///
/// Bar chart is liye ke reports ki zyadatar series categories hoti hain
/// (branch, service, method) — line chart un ke darmiyan jhoota tasalsul
/// dikha deta hai.
class ReportChart extends StatelessWidget {
  const ReportChart({
    super.key,
    required this.points,
    required this.label,
    required this.isDark,
  });

  final List<ReportPoint> points;
  final String label;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    if (points.isEmpty) return const SizedBox.shrink();

    // 12 se zyada bars par labels padhne layak nahi rehte.
    final shown = points.length > 12 ? points.sublist(0, 12) : points;

    final maxValue = shown.fold<double>(
        0, (max, p) => p.value > max ? p.value : max);

    // Ceiling thora upar rakhte hain taake sab se lambi bar chhat na chhu le.
    final ceiling = maxValue <= 0 ? 1.0 : maxValue * 1.18;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
            color: isDark ? AppColors.borderDark : AppColors.borderLight),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: AppTextStyles.cardTitle.copyWith(
                color: isDark
                    ? AppColors.textPrimaryDark
                    : AppColors.textPrimaryLight,
              )),
          const SizedBox(height: 18),
          SizedBox(
            height: 200,
            child: BarChart(
              BarChartData(
                maxY: ceiling,
                alignment: BarChartAlignment.spaceAround,
                barTouchData: BarTouchData(
                  touchTooltipData: BarTouchTooltipData(
                    getTooltipColor: (_) => isDark
                        ? AppColors.surfaceDark2
                        : AppColors.textPrimaryLight,
                    getTooltipItem: (group, groupIndex, rod, rodIndex) {
                      final point = shown[group.x];
                      return BarTooltipItem(
                        '${point.label}\n',
                        AppTextStyles.labelSmall.copyWith(color: Colors.white),
                        children: [
                          TextSpan(
                            text: _compact(point.value, full: true),
                            style: AppTextStyles.labelMedium
                                .copyWith(color: Colors.white),
                          ),
                        ],
                      );
                    },
                  ),
                ),
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: ceiling / 4,
                  getDrawingHorizontalLine: (_) => FlLine(
                    color: (isDark
                            ? AppColors.borderDark
                            : AppColors.borderLight)
                        .withValues(alpha: 0.6),
                    strokeWidth: 1,
                  ),
                ),
                borderData: FlBorderData(show: false),
                titlesData: FlTitlesData(
                  topTitles:
                      const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  rightTitles:
                      const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 44,
                      interval: ceiling / 4,
                      getTitlesWidget: (value, meta) => Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: Text(
                          _compact(value),
                          textAlign: TextAlign.right,
                          style: AppTextStyles.bodySmall.copyWith(
                            fontSize: 10,
                            color: isDark
                                ? AppColors.textSecondaryDark
                                : AppColors.textSecondaryLight,
                          ),
                        ),
                      ),
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 38,
                      getTitlesWidget: (value, meta) {
                        final i = value.toInt();
                        if (i < 0 || i >= shown.length) {
                          return const SizedBox.shrink();
                        }
                        return Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(
                            _shorten(shown[i].label),
                            textAlign: TextAlign.center,
                            style: AppTextStyles.bodySmall.copyWith(
                              fontSize: 9,
                              color: isDark
                                  ? AppColors.textSecondaryDark
                                  : AppColors.textSecondaryLight,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                barGroups: List.generate(shown.length, (i) {
                  return BarChartGroupData(
                    x: i,
                    barRods: [
                      BarChartRodData(
                        toY: shown[i].value,
                        width: shown.length > 8 ? 12 : 18,
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(4),
                        ),
                        gradient: const LinearGradient(
                          begin: Alignment.bottomCenter,
                          end: Alignment.topCenter,
                          colors: [AppColors.primaryDark, AppColors.primary],
                        ),
                      ),
                    ],
                  );
                }),
              ),
            ),
          ),
          if (points.length > shown.length)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                'Top ${shown.length} dikhaye gaye — poori list neeche table mein hai.',
                style: AppTextStyles.bodySmall.copyWith(
                  fontSize: 11,
                  color: isDark
                      ? AppColors.textSecondaryDark
                      : AppColors.textSecondaryLight,
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// Axis pe 1,25,000 ki jagah 125k — warna labels aapas mein takra jate hain.
  String _compact(double value, {bool full = false}) {
    if (full) return NumberFormat('#,##0').format(value);
    if (value.abs() >= 1000000) {
      return '${(value / 1000000).toStringAsFixed(1)}M';
    }
    if (value.abs() >= 1000) {
      return '${(value / 1000).toStringAsFixed(value.abs() >= 10000 ? 0 : 1)}k';
    }
    return value.toStringAsFixed(0);
  }

  String _shorten(String label) =>
      label.length > 10 ? '${label.substring(0, 9)}…' : label;
}
