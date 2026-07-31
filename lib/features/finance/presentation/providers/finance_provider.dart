import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../inventory/presentation/providers/supplier_provider.dart';
import '../../domain/entities/expense_entity.dart';

/// Report ka arsa.
enum FinancePeriod { today, week, month, year, custom }

extension FinancePeriodExt on FinancePeriod {
  String get label {
    switch (this) {
      case FinancePeriod.today:
        return 'Today';
      case FinancePeriod.week:
        return 'This Week';
      case FinancePeriod.month:
        return 'This Month';
      case FinancePeriod.year:
        return 'This Year';
      case FinancePeriod.custom:
        return 'Custom';
    }
  }

  /// Arse ki shuruaat aur ikhtitam.
  (DateTime, DateTime) range([DateTime? now]) {
    final at = now ?? DateTime.now();
    final endOfToday = DateTime(at.year, at.month, at.day, 23, 59, 59);

    switch (this) {
      case FinancePeriod.today:
        return (DateTime(at.year, at.month, at.day), endOfToday);
      case FinancePeriod.week:
        // Hafta pichle 7 din (aaj samet).
        return (
          DateTime(at.year, at.month, at.day).subtract(const Duration(days: 6)),
          endOfToday
        );
      case FinancePeriod.month:
        return (DateTime(at.year, at.month, 1), endOfToday);
      case FinancePeriod.year:
        return (DateTime(at.year, 1, 1), endOfToday);
      case FinancePeriod.custom:
        return (DateTime(at.year, at.month, 1), endOfToday);
    }
  }
}

/// Kis arse ki report dikhani hai.
final financePeriodProvider =
    StateProvider<FinancePeriod>((ref) => FinancePeriod.month);

/// Custom range (sirf tab use hoti hai jab period == custom).
final financeCustomRangeProvider =
    StateProvider<(DateTime, DateTime)?>((ref) => null);

class FinanceRepository {
  FinanceRepository(this._ref);

  final Ref _ref;

  SupabaseClient get _client => Supabase.instance.client;
  String get _businessId => _ref.read(currentBusinessIdProvider);

  // ── Expenses ──────────────────────────────────────────────────────────────

  Future<List<ExpenseEntity>> listExpenses(DateTime from, DateTime to) async {
    var query = _client
        .from('expenses')
        .select()
        .eq('business_id', _businessId)
        .gte('expense_date', from.toIso8601String())
        .lte('expense_date', to.toIso8601String());

    final branch = _ref.read(scopedBranchIdProvider);
    if (branch != null) {
      query = query.eq('branch_id', branch);
    }

    final data = await query.order('expense_date', ascending: false);
    return (data as List).map((e) => ExpenseEntity.fromMap(e)).toList();
  }

  Future<String?> addExpense({
    required String title,
    required double amount,
    required String category,
    String? description,
    DateTime? date,
    String paymentMethod = 'Cash',
    String? supplierId,
  }) async {
    if (amount <= 0) return 'Amount 0 se zyada honi chahiye';
    if (title.trim().isEmpty) return 'Title likhein';

    try {
      await _client.from('expenses').insert({
        'business_id': _businessId,
        'branch_id': _ref.read(currentBranchIdProvider),
        'title': title.trim(),
        'description': description,
        'category': category,
        'amount': amount,
        'expense_date': (date ?? DateTime.now()).toIso8601String(),
        'payment_method': paymentMethod,
        'supplier_id': supplierId,
        'created_by': _ref.read(currentUserProvider)?.id,
      });
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  Future<String?> deleteExpense(String id) async {
    try {
      await _client.from('expenses').delete().eq('id', id);
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  // ── Summary ───────────────────────────────────────────────────────────────

  /// Poora financial khulasa.
  ///
  /// Aamdani `order_payments` se aati hai, orders ke total se nahi — warna
  /// udhaar pe diya gaya order bhi aamdani ban jata, jo ghalat hai.
  Future<FinanceSummary> summary(DateTime from, DateTime to) async {
    final branch = _ref.read(scopedBranchIdProvider);

    // ── Payments (aamdani) ──
    var paymentsQuery = _client
        .from('order_payments')
        .select('amount, method, paid_at, order_id')
        .eq('business_id', _businessId)
        .gte('paid_at', from.toIso8601String())
        .lte('paid_at', to.toIso8601String());

    if (branch != null) paymentsQuery = paymentsQuery.eq('branch_id', branch);

    final payments = await paymentsQuery;

    // ── Orders (tax + count + customer dues) ──
    var ordersQuery = _client
        .from('orders')
        .select('id, tax, outstanding_amount, created_at')
        .eq('business_id', _businessId)
        .gte('created_at', from.toIso8601String())
        .lte('created_at', to.toIso8601String());

    if (branch != null) ordersQuery = ordersQuery.eq('branch_id', branch);

    final orders = await ordersQuery;

    // Customer dues arse se azad hain — jo bhi baqi hai, sab.
    var duesQuery = _client
        .from('orders')
        .select('outstanding_amount')
        .eq('business_id', _businessId)
        .gt('outstanding_amount', 0);

    if (branch != null) duesQuery = duesQuery.eq('branch_id', branch);

    final dues = await duesQuery;

    final expenses = await listExpenses(from, to);

    // ── Jama ──
    double revenue = 0;
    final revenueByMethod = <String, double>{};
    final dailyRevenue = <DateTime, double>{};

    for (final p in payments as List) {
      final amount = (p['amount'] as num?)?.toDouble() ?? 0;
      revenue += amount;

      final method = (p['method'] as String?) ?? 'Other';
      revenueByMethod[method] = (revenueByMethod[method] ?? 0) + amount;

      final day = _dayOf(DateTime.parse(p['paid_at']));
      dailyRevenue[day] = (dailyRevenue[day] ?? 0) + amount;
    }

    double taxCollected = 0;
    for (final o in orders as List) {
      taxCollected += (o['tax'] as num?)?.toDouble() ?? 0;
    }

    double customerDues = 0;
    for (final d in dues as List) {
      customerDues += (d['outstanding_amount'] as num?)?.toDouble() ?? 0;
    }

    double totalExpenses = 0;
    final expensesByCategory = <String, double>{};
    final dailyExpenses = <DateTime, double>{};

    for (final e in expenses) {
      totalExpenses += e.amount;
      expensesByCategory[e.category] =
          (expensesByCategory[e.category] ?? 0) + e.amount;

      final day = _dayOf(e.expenseDate);
      dailyExpenses[day] = (dailyExpenses[day] ?? 0) + e.amount;
    }

    // Chart ke liye har din ka point (khali din bhi 0 ke saath).
    final days = <DateTime>{...dailyRevenue.keys, ...dailyExpenses.keys}.toList()
      ..sort();

    final daily = days
        .map((d) => DailyPoint(
              day: d,
              revenue: dailyRevenue[d] ?? 0,
              expenses: dailyExpenses[d] ?? 0,
            ))
        .toList();

    return FinanceSummary(
      from: from,
      to: to,
      revenue: revenue,
      expenses: totalExpenses,
      customerDues: customerDues,
      vendorDues: _ref.read(vendorDuesProvider),
      taxCollected: taxCollected,
      ordersCount: (orders).length,
      expensesByCategory: expensesByCategory,
      revenueByMethod: revenueByMethod,
      daily: daily,
    );
  }

  DateTime _dayOf(DateTime d) => DateTime(d.year, d.month, d.day);
}

final financeRepositoryProvider =
    Provider<FinanceRepository>(FinanceRepository.new);

/// Mojooda arse ki range.
final financeRangeProvider = Provider<(DateTime, DateTime)>((ref) {
  final period = ref.watch(financePeriodProvider);
  if (period == FinancePeriod.custom) {
    return ref.watch(financeCustomRangeProvider) ?? period.range();
  }
  return period.range();
});

final financeSummaryProvider = FutureProvider<FinanceSummary>((ref) {
  final (from, to) = ref.watch(financeRangeProvider);
  return ref.watch(financeRepositoryProvider).summary(from, to);
});

final expenseListProvider = FutureProvider<List<ExpenseEntity>>((ref) {
  final (from, to) = ref.watch(financeRangeProvider);
  return ref.watch(financeRepositoryProvider).listExpenses(from, to);
});
