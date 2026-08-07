import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Kaunsi report.
enum ReportType {
  sales,
  branch,
  employee,
  customer,
  service,
  payment,
  tax,
  inventory,
}

extension ReportTypeExt on ReportType {
  String get label {
    switch (this) {
      case ReportType.sales:
        return 'Sales Summary';
      case ReportType.branch:
        return 'Branch-wise';
      case ReportType.employee:
        return 'Employee-wise';
      case ReportType.customer:
        return 'Customer-wise';
      case ReportType.service:
        return 'Service-wise';
      case ReportType.payment:
        return 'Payment-wise';
      case ReportType.tax:
        return 'Tax Report';
      case ReportType.inventory:
        return 'Inventory';
    }
  }

  String get description {
    switch (this) {
      case ReportType.sales:
        return 'Arse ke hisab se orders, aamdani aur baqaya';
      case ReportType.branch:
        return 'Har branch ki karkardagi ka moazna';
      case ReportType.employee:
        return 'Kis ne kitna kaam kiya aur kitna kamaya';
      case ReportType.customer:
        return 'Top customers, kharch aur baqaya';
      case ReportType.service:
        return 'Kaunsi service sab se zyada chalti hai';
      case ReportType.payment:
        return 'Cash, card, wallet — kis se kitna aaya';
      case ReportType.tax:
        return 'GST / VAT wasooli ka hisab';
      case ReportType.inventory:
        return 'Stock ki maliyat aur kam hone wali cheezein';
    }
  }

  IconData get icon {
    switch (this) {
      case ReportType.sales:
        return Icons.trending_up_rounded;
      case ReportType.branch:
        return Icons.store_rounded;
      case ReportType.employee:
        return Icons.badge_rounded;
      case ReportType.customer:
        return Icons.people_rounded;
      case ReportType.service:
        return Icons.local_laundry_service_rounded;
      case ReportType.payment:
        return Icons.payments_rounded;
      case ReportType.tax:
        return Icons.receipt_long_rounded;
      case ReportType.inventory:
        return Icons.inventory_2_rounded;
    }
  }

  /// Ye report waqt ke hisab se groups banati hai (chart bhi dikhta hai).
  bool get supportsGrouping =>
      this == ReportType.sales || this == ReportType.tax;

  /// Inventory ka arse se koi taalluq nahi — stock aaj ka hota hai.
  bool get usesDateRange => this != ReportType.inventory;
}

/// Waqt ke hisab se grouping.
enum ReportGrouping { day, week, month, year }

extension ReportGroupingExt on ReportGrouping {
  String get label {
    switch (this) {
      case ReportGrouping.day:
        return 'Daily';
      case ReportGrouping.week:
        return 'Weekly';
      case ReportGrouping.month:
        return 'Monthly';
      case ReportGrouping.year:
        return 'Yearly';
    }
  }

  /// Date ko us ke group ki shuruaat pe le aata hai.
  DateTime bucket(DateTime date) {
    switch (this) {
      case ReportGrouping.day:
        return DateTime(date.year, date.month, date.day);
      case ReportGrouping.week:
        // Hafta Monday se shuru hota hai.
        final monday = date.subtract(Duration(days: date.weekday - 1));
        return DateTime(monday.year, monday.month, monday.day);
      case ReportGrouping.month:
        return DateTime(date.year, date.month);
      case ReportGrouping.year:
        return DateTime(date.year);
    }
  }

  String format(DateTime bucket) {
    switch (this) {
      case ReportGrouping.day:
        return DateFormat('d MMM').format(bucket);
      case ReportGrouping.week:
        return 'Week of ${DateFormat('d MMM').format(bucket)}';
      case ReportGrouping.month:
        return DateFormat('MMM yyyy').format(bucket);
      case ReportGrouping.year:
        return DateFormat('yyyy').format(bucket);
    }
  }
}

/// Column ki qism — formatting aur alignment isi se tay hoti hai.
enum CellKind { text, number, money, percent }

class ReportColumn {
  const ReportColumn(this.label, {this.kind = CellKind.text});

  final String label;
  final CellKind kind;

  bool get isNumeric => kind != CellKind.text;
}

/// KPI tile — report ke upar dikhne wale bare numbers.
class ReportMetric {
  const ReportMetric(this.label, this.value, {this.kind = CellKind.money});

  final String label;
  final double value;
  final CellKind kind;
}

/// Chart ka ek point.
class ReportPoint {
  const ReportPoint(this.label, this.value);

  final String label;
  final double value;
}

/// Ek mukammal report — table, KPIs, aur chart.
///
/// UI aur export dono isi shape pe kaam karte hain, is liye nayi report
/// add karne ke liye sirf ek builder likhna parta hai.
class ReportResult {
  const ReportResult({
    required this.type,
    required this.title,
    required this.columns,
    required this.rows,
    this.metrics = const [],
    this.series = const [],
    this.seriesLabel,
    this.from,
    this.to,
    this.note,
  });

  final ReportType type;
  final String title;
  final List<ReportColumn> columns;
  final List<List<Object?>> rows;
  final List<ReportMetric> metrics;
  final List<ReportPoint> series;
  final String? seriesLabel;
  final DateTime? from;
  final DateTime? to;

  /// Report ke neeche chhoti wazahat — jaise "aamdani wasooli ki tareekh se".
  final String? note;

  bool get isEmpty => rows.isEmpty;

  String get periodLabel {
    if (from == null || to == null) return 'As of today';
    final fmt = DateFormat('d MMM yyyy');
    return '${fmt.format(from!)} — ${fmt.format(to!)}';
  }

  static const ReportResult empty = ReportResult(
    type: ReportType.sales,
    title: '',
    columns: [],
    rows: [],
  );
}

/// Cell ko dikhane layak text mein badalta hai.
String formatCell(Object? value, CellKind kind) {
  if (value == null) return '—';

  switch (kind) {
    case CellKind.text:
      return value.toString();
    case CellKind.number:
      final n = value is num ? value.toDouble() : 0.0;
      return n == n.truncateToDouble()
          ? NumberFormat('#,##0').format(n)
          : NumberFormat('#,##0.##').format(n);
    case CellKind.money:
      final n = value is num ? value.toDouble() : 0.0;
      return 'Rs. ${NumberFormat('#,##0').format(n)}';
    case CellKind.percent:
      final n = value is num ? value.toDouble() : 0.0;
      return '${n.toStringAsFixed(1)}%';
  }
}
