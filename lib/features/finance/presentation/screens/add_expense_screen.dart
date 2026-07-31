import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/lp_button.dart';
import '../../../../shared/widgets/lp_text_field.dart';
import '../../domain/entities/expense_entity.dart';
import '../providers/finance_provider.dart';

class AddExpenseScreen extends ConsumerStatefulWidget {
  const AddExpenseScreen({super.key});

  @override
  ConsumerState<AddExpenseScreen> createState() => _AddExpenseScreenState();
}

class _AddExpenseScreenState extends ConsumerState<AddExpenseScreen> {
  final _amountController = TextEditingController();
  final _titleController = TextEditingController();
  final _descController = TextEditingController();

  String _selectedCategory = ExpenseEntity.categories.first;
  String _paymentMethod = 'Cash';
  DateTime _date = DateTime.now();
  bool _saving = false;

  static const _paymentMethods = [
    'Cash',
    'Card',
    'Bank Transfer',
    'JazzCash',
    'EasyPaisa',
  ];

  @override
  void dispose() {
    _amountController.dispose();
    _titleController.dispose();
    _descController.dispose();
    super.dispose();
  }

  Future<void> _saveExpense() async {
    final amount = double.tryParse(_amountController.text) ?? 0;

    if (amount <= 0) {
      _snack('Amount likhein', isError: true);
      return;
    }
    if (_titleController.text.trim().isEmpty) {
      _snack('Title likhein', isError: true);
      return;
    }

    setState(() => _saving = true);

    final error = await ref.read(financeRepositoryProvider).addExpense(
          title: _titleController.text,
          amount: amount,
          category: _selectedCategory,
          description: _descController.text.trim().isEmpty
              ? null
              : _descController.text.trim(),
          date: _date,
          paymentMethod: _paymentMethod,
        );

    if (!mounted) return;
    setState(() => _saving = false);

    if (error != null) {
      _snack(error, isError: true);
      return;
    }

    // Finance screen turant refresh ho.
    ref.invalidate(expenseListProvider);
    ref.invalidate(financeSummaryProvider);

    _snack('Expense record ho gaya');
    context.pop();
  }

  void _snack(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? AppColors.error : AppColors.success,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Add Expense')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _label('Expense Amount *'),
            LPTextField(
              controller: _amountController,
              hint: 'e.g., 5000',
              keyboardType: TextInputType.number,
              prefixIcon: Icons.currency_rupee_rounded,
            ),
            const SizedBox(height: 24),

            _label('Title *'),
            LPTextField(
              controller: _titleController,
              hint: 'e.g., Electricity bill',
              textCapitalization: TextCapitalization.sentences,
            ),
            const SizedBox(height: 24),

            _label('Category'),
            DropdownButtonFormField<String>(
              initialValue: _selectedCategory,
              decoration: const InputDecoration(
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.all(Radius.circular(12))),
              ),
              items: ExpenseEntity.categories
                  .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                  .toList(),
              onChanged: (val) {
                if (val != null) setState(() => _selectedCategory = val);
              },
            ),
            const SizedBox(height: 24),

            _label('Paid With'),
            DropdownButtonFormField<String>(
              initialValue: _paymentMethod,
              decoration: const InputDecoration(
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.all(Radius.circular(12))),
              ),
              items: _paymentMethods
                  .map((m) => DropdownMenuItem(value: m, child: Text(m)))
                  .toList(),
              onChanged: (val) {
                if (val != null) setState(() => _paymentMethod = val);
              },
            ),
            const SizedBox(height: 24),

            _label('Date'),
            InkWell(
              onTap: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: _date,
                  firstDate: DateTime.now().subtract(const Duration(days: 365)),
                  lastDate: DateTime.now(),
                );
                if (picked != null) setState(() => _date = picked);
              },
              child: InputDecorator(
                decoration: const InputDecoration(
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.all(Radius.circular(12))),
                  prefixIcon: Icon(Icons.calendar_today_rounded, size: 18),
                ),
                child: Text(DateFormat('d MMM yyyy').format(_date)),
              ),
            ),
            const SizedBox(height: 24),

            _label('Description'),
            LPTextField(
              controller: _descController,
              hint: 'e.g., Electricity bill for July',
              maxLines: 3,
            ),
            const SizedBox(height: 40),

            LPButton(
              label: _saving ? 'Saving...' : 'Save Expense',
              onPressed: _saving ? null : _saveExpense,
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _label(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(text, style: Theme.of(context).textTheme.titleSmall),
      );
}
