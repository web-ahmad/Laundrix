import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../auth/presentation/providers/auth_provider.dart';
import '../../domain/entities/report_models.dart';

// ─── Report ke controls ─────────────────────────────────────────────────────

final reportTypeProvider = StateProvider<ReportType>((ref) => ReportType.sales);

final reportGroupingProvider =
    StateProvider<ReportGrouping>((ref) => ReportGrouping.day);

/// Default: mojooda mahina.
final reportRangeProvider = StateProvider<(DateTime, DateTime)>((ref) {
  final now = DateTime.now();
  return (
    DateTime(now.year, now.month, 1),
    DateTime(now.year, now.month, now.day, 23, 59, 59),
  );
});

/// Kisi khaas branch ki report — null matlab saare branches.
final reportBranchFilterProvider = StateProvider<String?>((ref) => null);

// ─── Engine ─────────────────────────────────────────────────────────────────

/// Saari reports ek hi jagah se banti hain.
///
/// Har report ek [ReportResult] deti hai, is liye screen aur export dono
/// generic reh jate hain — nayi report add karne ke liye sirf ek builder
/// likhna parta hai.
class ReportRepository {
  ReportRepository(this._ref);

  final Ref _ref;

  SupabaseClient get _client => Supabase.instance.client;
  String get _businessId => _ref.read(currentBusinessIdProvider);

  /// Owner ko saare branches, staff ko sirf apna. Screen ka filter is ke
  /// upar aur tang kar sakta hai, dheela nahi.
  String? get _branchScope {
    final scoped = _ref.read(scopedBranchIdProvider);
    if (scoped != null) return scoped;
    return _ref.read(reportBranchFilterProvider);
  }

  Future<ReportResult> build({
    required ReportType type,
    required DateTime from,
    required DateTime to,
    required ReportGrouping grouping,
  }) {
    switch (type) {
      case ReportType.sales:
        return _sales(from, to, grouping);
      case ReportType.branch:
        return _branch(from, to);
      case ReportType.employee:
        return _employee(from, to);
      case ReportType.customer:
        return _customer(from, to);
      case ReportType.service:
        return _service(from, to);
      case ReportType.payment:
        return _payment(from, to);
      case ReportType.tax:
        return _tax(from, to, grouping);
      case ReportType.inventory:
        return _inventory();
    }
  }

  // ── Shared query helpers ────────────────────────────────────────────────

  /// Orders ka base query — hamesha tenant aur branch se scoped.
  Future<List<Map<String, dynamic>>> _orders(
    DateTime from,
    DateTime to, {
    String select = '*',
  }) async {
    var query = _client
        .from('orders')
        .select(select)
        .eq('business_id', _businessId)
        .gte('created_at', from.toIso8601String())
        .lte('created_at', to.toIso8601String());

    final branch = _branchScope;
    if (branch != null) query = query.eq('branch_id', branch);

    final data = await query.limit(5000);
    return (data as List).cast<Map<String, dynamic>>();
  }

  double _num(dynamic v) => (v as num?)?.toDouble() ?? 0;

  // ── Sales ───────────────────────────────────────────────────────────────

  Future<ReportResult> _sales(
      DateTime from, DateTime to, ReportGrouping grouping) async {
    final orders = await _orders(from, to,
        select:
            'created_at, total_amount, discount, tax, paid_amount, outstanding_amount');

    // Har bucket ke totals jama karte hain.
    final buckets = <DateTime, List<double>>{}; // [orders, gross, discount, tax, paid, due]

    for (final o in orders) {
      final at = DateTime.parse(o['created_at']);
      final key = grouping.bucket(at);
      final row = buckets.putIfAbsent(key, () => [0, 0, 0, 0, 0, 0]);
      row[0] += 1;
      row[1] += _num(o['total_amount']);
      row[2] += _num(o['discount']);
      row[3] += _num(o['tax']);
      row[4] += _num(o['paid_amount']);
      row[5] += _num(o['outstanding_amount']);
    }

    final keys = buckets.keys.toList()..sort();

    final rows = keys
        .map((k) => <Object?>[
              grouping.format(k),
              buckets[k]![0],
              buckets[k]![1],
              buckets[k]![2],
              buckets[k]![4],
              buckets[k]![5],
            ])
        .toList();

    double total(int i) =>
        buckets.values.fold(0.0, (sum, r) => sum + r[i]);

    final orderCount = total(0);
    final gross = total(1);

    return ReportResult(
      type: ReportType.sales,
      title: 'Sales Summary',
      from: from,
      to: to,
      columns: const [
        ReportColumn('Period'),
        ReportColumn('Orders', kind: CellKind.number),
        ReportColumn('Gross', kind: CellKind.money),
        ReportColumn('Discount', kind: CellKind.money),
        ReportColumn('Collected', kind: CellKind.money),
        ReportColumn('Outstanding', kind: CellKind.money),
      ],
      rows: rows,
      metrics: [
        ReportMetric('Orders', orderCount, kind: CellKind.number),
        ReportMetric('Gross sales', gross),
        ReportMetric('Collected', total(4)),
        ReportMetric('Outstanding', total(5)),
        ReportMetric(
          'Avg order',
          orderCount == 0 ? 0 : gross / orderCount,
        ),
      ],
      series: keys
          .map((k) => ReportPoint(grouping.format(k), buckets[k]![1]))
          .toList(),
      seriesLabel: 'Gross sales',
      note:
          'Order banne ki tareekh ke hisab se. Cash-basis aamdani ke liye Finance screen dekhein.',
    );
  }

  // ── Branch-wise ─────────────────────────────────────────────────────────

  Future<ReportResult> _branch(DateTime from, DateTime to) async {
    final orders = await _orders(from, to,
        select: 'branch_id, total_amount, paid_amount, outstanding_amount');

    final branchRows = await _client
        .from('branches')
        .select('id, name')
        .eq('business_id', _businessId);

    final names = {
      for (final b in branchRows as List) b['id'].toString(): b['name'] as String?
    };

    final agg = <String, List<double>>{};
    for (final o in orders) {
      final key = o['branch_id']?.toString() ?? '—';
      final row = agg.putIfAbsent(key, () => [0, 0, 0, 0]);
      row[0] += 1;
      row[1] += _num(o['total_amount']);
      row[2] += _num(o['paid_amount']);
      row[3] += _num(o['outstanding_amount']);
    }

    final entries = agg.entries.toList()
      ..sort((a, b) => b.value[1].compareTo(a.value[1]));

    return ReportResult(
      type: ReportType.branch,
      title: 'Branch-wise Performance',
      from: from,
      to: to,
      columns: const [
        ReportColumn('Branch'),
        ReportColumn('Orders', kind: CellKind.number),
        ReportColumn('Sales', kind: CellKind.money),
        ReportColumn('Collected', kind: CellKind.money),
        ReportColumn('Outstanding', kind: CellKind.money),
      ],
      rows: entries
          .map((e) => <Object?>[
                names[e.key] ?? 'Unassigned',
                e.value[0],
                e.value[1],
                e.value[2],
                e.value[3],
              ])
          .toList(),
      metrics: [
        ReportMetric('Branches', entries.length.toDouble(),
            kind: CellKind.number),
        ReportMetric('Total sales',
            entries.fold(0.0, (s, e) => s + e.value[1])),
      ],
      series: entries
          .take(8)
          .map((e) => ReportPoint(names[e.key] ?? 'Unassigned', e.value[1]))
          .toList(),
      seriesLabel: 'Sales by branch',
    );
  }

  // ── Employee-wise ───────────────────────────────────────────────────────

  Future<ReportResult> _employee(DateTime from, DateTime to) async {
    var query = _client
        .from('work_assignments')
        .select('employee_id, quantity, rejected_quantity, earning, status, '
            'damage_reported, completed_at, expected_completion, users(name)')
        .eq('business_id', _businessId)
        .gte('created_at', from.toIso8601String())
        .lte('created_at', to.toIso8601String())
        .not('employee_id', 'is', null);

    final branch = _branchScope;
    if (branch != null) query = query.eq('branch_id', branch);

    final data = await query.limit(5000);

    // [assignments, garments, rejected, earning, delayed, damage]
    final agg = <String, List<double>>{};
    final names = <String, String>{};

    for (final row in data as List) {
      final id = row['employee_id'].toString();
      names[id] = row['users'] is Map
          ? ((row['users'] as Map)['name'] as String? ?? 'Unknown')
          : 'Unknown';

      final a = agg.putIfAbsent(id, () => [0, 0, 0, 0, 0, 0]);
      a[0] += 1;
      a[1] += _num(row['quantity']);
      a[2] += _num(row['rejected_quantity']);
      a[3] += _num(row['earning']);

      final expected = row['expected_completion'];
      final completed = row['completed_at'];
      if (expected != null &&
          completed != null &&
          DateTime.parse(completed).isAfter(DateTime.parse(expected))) {
        a[4] += 1;
      }
      if (row['damage_reported'] == true) a[5] += 1;
    }

    final entries = agg.entries.toList()
      ..sort((a, b) => b.value[3].compareTo(a.value[3]));

    return ReportResult(
      type: ReportType.employee,
      title: 'Employee Performance',
      from: from,
      to: to,
      columns: const [
        ReportColumn('Employee'),
        ReportColumn('Jobs', kind: CellKind.number),
        ReportColumn('Garments', kind: CellKind.number),
        ReportColumn('Rejected', kind: CellKind.number),
        ReportColumn('Delayed', kind: CellKind.number),
        ReportColumn('Earned', kind: CellKind.money),
      ],
      rows: entries
          .map((e) => <Object?>[
                names[e.key],
                e.value[0],
                e.value[1],
                e.value[2],
                e.value[4],
                e.value[3],
              ])
          .toList(),
      metrics: [
        ReportMetric('Workers', entries.length.toDouble(),
            kind: CellKind.number),
        ReportMetric('Garments',
            entries.fold(0.0, (s, e) => s + e.value[1]),
            kind: CellKind.number),
        ReportMetric('Piece-rate cost',
            entries.fold(0.0, (s, e) => s + e.value[3])),
      ],
      series: entries
          .take(8)
          .map((e) => ReportPoint(names[e.key] ?? '', e.value[1]))
          .toList(),
      seriesLabel: 'Garments completed',
      note: 'Sirf assign kiya gaya kaam. Salary staff ka hisab Payroll mein hai.',
    );
  }

  // ── Customer-wise ───────────────────────────────────────────────────────

  Future<ReportResult> _customer(DateTime from, DateTime to) async {
    final orders = await _orders(from, to,
        select:
            'customer_id, customer_name, total_amount, outstanding_amount, created_at');

    final agg = <String, List<double>>{}; // [orders, spend, due]
    final names = <String, String>{};
    final lastOrder = <String, DateTime>{};

    for (final o in orders) {
      final id = o['customer_id']?.toString() ?? 'walkin';
      names[id] = o['customer_name'] ?? 'Walk-in';

      final a = agg.putIfAbsent(id, () => [0, 0, 0]);
      a[0] += 1;
      a[1] += _num(o['total_amount']);
      a[2] += _num(o['outstanding_amount']);

      final at = DateTime.parse(o['created_at']);
      if (lastOrder[id] == null || at.isAfter(lastOrder[id]!)) {
        lastOrder[id] = at;
      }
    }

    final entries = agg.entries.toList()
      ..sort((a, b) => b.value[1].compareTo(a.value[1]));

    return ReportResult(
      type: ReportType.customer,
      title: 'Customer-wise',
      from: from,
      to: to,
      columns: const [
        ReportColumn('Customer'),
        ReportColumn('Orders', kind: CellKind.number),
        ReportColumn('Spend', kind: CellKind.money),
        ReportColumn('Outstanding', kind: CellKind.money),
        ReportColumn('Avg order', kind: CellKind.money),
      ],
      rows: entries
          .map((e) => <Object?>[
                names[e.key],
                e.value[0],
                e.value[1],
                e.value[2],
                e.value[0] == 0 ? 0 : e.value[1] / e.value[0],
              ])
          .toList(),
      metrics: [
        ReportMetric('Customers', entries.length.toDouble(),
            kind: CellKind.number),
        ReportMetric('Total spend',
            entries.fold(0.0, (s, e) => s + e.value[1])),
        ReportMetric('Total dues',
            entries.fold(0.0, (s, e) => s + e.value[2])),
      ],
      series: entries
          .take(8)
          .map((e) => ReportPoint(names[e.key] ?? '', e.value[1]))
          .toList(),
      seriesLabel: 'Top customers by spend',
    );
  }

  // ── Service-wise ────────────────────────────────────────────────────────

  Future<ReportResult> _service(DateTime from, DateTime to) async {
    // Garments apne parent order ke through scope hote hain.
    final orders = await _orders(from, to, select: 'id');
    final orderIds = orders.map((o) => o['id'].toString()).toList();

    if (orderIds.isEmpty) {
      return ReportResult(
        type: ReportType.service,
        title: 'Service-wise',
        from: from,
        to: to,
        columns: const [ReportColumn('Service')],
        rows: const [],
      );
    }

    final data = await _client
        .from('order_garments')
        .select('service_type, category, quantity, total_price')
        .inFilter('order_id', orderIds)
        .limit(10000);

    final agg = <String, List<double>>{}; // [qty, revenue, lines]
    for (final g in data as List) {
      final key = (g['service_type'] as String?)?.trim().isNotEmpty == true
          ? g['service_type'] as String
          : 'Other';
      final a = agg.putIfAbsent(key, () => [0, 0, 0]);
      a[0] += _num(g['quantity']);
      a[1] += _num(g['total_price']);
      a[2] += 1;
    }

    final entries = agg.entries.toList()
      ..sort((a, b) => b.value[1].compareTo(a.value[1]));

    final totalRevenue = entries.fold(0.0, (s, e) => s + e.value[1]);

    return ReportResult(
      type: ReportType.service,
      title: 'Service-wise',
      from: from,
      to: to,
      columns: const [
        ReportColumn('Service'),
        ReportColumn('Pieces', kind: CellKind.number),
        ReportColumn('Revenue', kind: CellKind.money),
        ReportColumn('Share', kind: CellKind.percent),
      ],
      rows: entries
          .map((e) => <Object?>[
                e.key,
                e.value[0],
                e.value[1],
                totalRevenue == 0 ? 0 : (e.value[1] / totalRevenue) * 100,
              ])
          .toList(),
      metrics: [
        ReportMetric('Services', entries.length.toDouble(),
            kind: CellKind.number),
        ReportMetric('Pieces', entries.fold(0.0, (s, e) => s + e.value[0]),
            kind: CellKind.number),
        ReportMetric('Revenue', totalRevenue),
      ],
      series: entries
          .take(8)
          .map((e) => ReportPoint(e.key, e.value[1]))
          .toList(),
      seriesLabel: 'Revenue by service',
    );
  }

  // ── Payment-wise ────────────────────────────────────────────────────────

  Future<ReportResult> _payment(DateTime from, DateTime to) async {
    var query = _client
        .from('order_payments')
        .select('method, amount, paid_at')
        .eq('business_id', _businessId)
        .gte('paid_at', from.toIso8601String())
        .lte('paid_at', to.toIso8601String());

    final branch = _branchScope;
    if (branch != null) query = query.eq('branch_id', branch);

    final data = await query.limit(10000);

    final agg = <String, List<double>>{}; // [count, amount]
    for (final p in data as List) {
      final key = (p['method'] as String?) ?? 'Other';
      final a = agg.putIfAbsent(key, () => [0, 0]);
      a[0] += 1;
      a[1] += _num(p['amount']);
    }

    final entries = agg.entries.toList()
      ..sort((a, b) => b.value[1].compareTo(a.value[1]));

    final total = entries.fold(0.0, (s, e) => s + e.value[1]);

    return ReportResult(
      type: ReportType.payment,
      title: 'Payment-wise',
      from: from,
      to: to,
      columns: const [
        ReportColumn('Method'),
        ReportColumn('Payments', kind: CellKind.number),
        ReportColumn('Amount', kind: CellKind.money),
        ReportColumn('Share', kind: CellKind.percent),
      ],
      rows: entries
          .map((e) => <Object?>[
                e.key,
                e.value[0],
                e.value[1],
                total == 0 ? 0 : (e.value[1] / total) * 100,
              ])
          .toList(),
      metrics: [
        ReportMetric('Collected', total),
        ReportMetric('Cash', agg['Cash']?[1] ?? 0),
        ReportMetric('Payments',
            entries.fold(0.0, (s, e) => s + e.value[0]),
            kind: CellKind.number),
      ],
      series:
          entries.map((e) => ReportPoint(e.key, e.value[1])).toList(),
      seriesLabel: 'Collected by method',
      note: 'Paise wasool hone ki tareekh ke hisab se.',
    );
  }

  // ── Tax ─────────────────────────────────────────────────────────────────

  Future<ReportResult> _tax(
      DateTime from, DateTime to, ReportGrouping grouping) async {
    final orders = await _orders(from, to,
        select: 'created_at, subtotal, discount, tax, total_amount');

    final buckets = <DateTime, List<double>>{}; // [orders, taxable, tax, total]

    for (final o in orders) {
      final at = DateTime.parse(o['created_at']);
      final key = grouping.bucket(at);
      final row = buckets.putIfAbsent(key, () => [0, 0, 0, 0]);

      final taxable = _num(o['subtotal']) - _num(o['discount']);
      row[0] += 1;
      row[1] += taxable < 0 ? 0 : taxable;
      row[2] += _num(o['tax']);
      row[3] += _num(o['total_amount']);
    }

    final keys = buckets.keys.toList()..sort();

    double total(int i) => buckets.values.fold(0.0, (s, r) => s + r[i]);

    return ReportResult(
      type: ReportType.tax,
      title: 'Tax Report',
      from: from,
      to: to,
      columns: const [
        ReportColumn('Period'),
        ReportColumn('Orders', kind: CellKind.number),
        ReportColumn('Taxable', kind: CellKind.money),
        ReportColumn('Tax', kind: CellKind.money),
        ReportColumn('Total', kind: CellKind.money),
      ],
      rows: keys
          .map((k) => <Object?>[
                grouping.format(k),
                buckets[k]![0],
                buckets[k]![1],
                buckets[k]![2],
                buckets[k]![3],
              ])
          .toList(),
      metrics: [
        ReportMetric('Taxable amount', total(1)),
        ReportMetric('Tax collected', total(2)),
        ReportMetric('Gross', total(3)),
      ],
      series: keys
          .map((k) => ReportPoint(grouping.format(k), buckets[k]![2]))
          .toList(),
      seriesLabel: 'Tax collected',
      note: 'Tax wo hai jo order pe lagaya gaya — order ki tareekh ke hisab se.',
    );
  }

  // ── Inventory ───────────────────────────────────────────────────────────

  Future<ReportResult> _inventory() async {
    var query = _client
        .from('inventory')
        .select('name, category, unit, stock, low_stock_threshold, unit_cost')
        .eq('business_id', _businessId)
        .eq('is_active', true);

    final branch = _branchScope;
    if (branch != null) {
      query = query.or('branch_id.eq.$branch,branch_id.is.null');
    }

    final data = await query.order('name').limit(2000);

    final rows = <List<Object?>>[];
    double totalValue = 0;
    int lowCount = 0;

    for (final i in data as List) {
      final stock = _num(i['stock']);
      final threshold = _num(i['low_stock_threshold']);
      final cost = _num(i['unit_cost']);
      final value = stock * cost;

      totalValue += value;
      if (stock <= threshold) lowCount++;

      rows.add([
        i['name'] ?? '',
        i['category'] ?? '',
        stock,
        i['unit'] ?? '',
        cost,
        value,
        stock <= threshold ? 'LOW' : 'OK',
      ]);
    }

    return ReportResult(
      type: ReportType.inventory,
      title: 'Inventory Valuation',
      columns: const [
        ReportColumn('Item'),
        ReportColumn('Category'),
        ReportColumn('Stock', kind: CellKind.number),
        ReportColumn('Unit'),
        ReportColumn('Cost', kind: CellKind.money),
        ReportColumn('Value', kind: CellKind.money),
        ReportColumn('Status'),
      ],
      rows: rows,
      metrics: [
        ReportMetric('Items', rows.length.toDouble(), kind: CellKind.number),
        ReportMetric('Stock value', totalValue),
        ReportMetric('Low stock', lowCount.toDouble(), kind: CellKind.number),
      ],
      note: 'Aaj ka stock — arse se koi taalluq nahi.',
    );
  }
}

final reportRepositoryProvider =
    Provider<ReportRepository>(ReportRepository.new);

/// Mojooda selection ke mutabiq report.
final reportResultProvider = FutureProvider<ReportResult>((ref) {
  final type = ref.watch(reportTypeProvider);
  final grouping = ref.watch(reportGroupingProvider);
  final (from, to) = ref.watch(reportRangeProvider);
  ref.watch(reportBranchFilterProvider);

  return ref.watch(reportRepositoryProvider).build(
        type: type,
        from: from,
        to: to,
        grouping: grouping,
      );
});
