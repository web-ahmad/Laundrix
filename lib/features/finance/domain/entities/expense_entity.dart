import 'package:equatable/equatable.dart';

class ExpenseEntity extends Equatable {
  final String id;
  final String businessId;
  final String? branchId;
  final String title;
  final String? description;
  final String category;
  final double amount;
  final DateTime expenseDate;
  final String paymentMethod;
  final String? supplierId;
  final String? receiptUrl;
  final DateTime createdAt;

  const ExpenseEntity({
    required this.id,
    required this.businessId,
    this.branchId,
    required this.title,
    this.description,
    this.category = 'Other',
    this.amount = 0,
    required this.expenseDate,
    this.paymentMethod = 'Cash',
    this.supplierId,
    this.receiptUrl,
    required this.createdAt,
  });

  static const List<String> categories = [
    'Utilities',
    'Rent',
    'Inventory Restock',
    'Salary',
    'Maintenance',
    'Transport',
    'Marketing',
    'Vendor Payment',
    'Tax',
    'Other',
  ];

  factory ExpenseEntity.fromMap(Map<String, dynamic> data) {
    return ExpenseEntity(
      id: data['id'].toString(),
      businessId: data['business_id']?.toString() ?? '',
      branchId: data['branch_id']?.toString(),
      title: data['title'] ?? '',
      description: data['description'],
      category: data['category'] ?? 'Other',
      amount: (data['amount'] as num?)?.toDouble() ?? 0,
      expenseDate: data['expense_date'] != null
          ? DateTime.parse(data['expense_date'])
          : DateTime.now(),
      paymentMethod: data['payment_method'] ?? 'Cash',
      supplierId: data['supplier_id']?.toString(),
      receiptUrl: data['receipt_url'],
      createdAt: data['created_at'] != null
          ? DateTime.parse(data['created_at'])
          : DateTime.now(),
    );
  }

  @override
  List<Object?> get props => [id, title, amount, expenseDate, category];
}

/// Ek arse ka poora financial khulasa.
class FinanceSummary extends Equatable {
  final DateTime from;
  final DateTime to;

  /// Jo paise waqai wasool huye (order_payments).
  final double revenue;

  /// Kul kharcha.
  final double expenses;

  /// Customers ke zimme baqi raqam.
  final double customerDues;

  /// Vendors ko dene wali raqam.
  final double vendorDues;

  /// Wasool kiya gaya tax (GST/VAT reporting ke liye).
  final double taxCollected;

  /// Kitne orders bane.
  final int ordersCount;

  /// Category ke hisab se kharcha.
  final Map<String, double> expensesByCategory;

  /// Payment method ke hisab se aamdani.
  final Map<String, double> revenueByMethod;

  /// Rozana ka chart data.
  final List<DailyPoint> daily;

  const FinanceSummary({
    required this.from,
    required this.to,
    this.revenue = 0,
    this.expenses = 0,
    this.customerDues = 0,
    this.vendorDues = 0,
    this.taxCollected = 0,
    this.ordersCount = 0,
    this.expensesByCategory = const {},
    this.revenueByMethod = const {},
    this.daily = const [],
  });

  double get netProfit => revenue - expenses;

  double get profitMargin => revenue == 0 ? 0 : (netProfit / revenue) * 100;

  /// Haath mein maujood cash ka andaza — sirf cash payments minus cash kharch.
  double get cashInHand => (revenueByMethod['Cash'] ?? 0);

  double get averageOrderValue =>
      ordersCount == 0 ? 0 : revenue / ordersCount;

  @override
  List<Object?> get props => [from, to, revenue, expenses, customerDues];
}

class DailyPoint extends Equatable {
  final DateTime day;
  final double revenue;
  final double expenses;

  const DailyPoint({
    required this.day,
    this.revenue = 0,
    this.expenses = 0,
  });

  double get profit => revenue - expenses;

  @override
  List<Object?> get props => [day, revenue, expenses];
}
