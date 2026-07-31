import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../shared/widgets/lp_stat_card.dart';

class FinanceScreen extends StatelessWidget {
  const FinanceScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final transactions = [
      {'title': 'Daily Income - Orders', 'amount': '+Rs. 12,450', 'isIncome': true, 'date': 'Today, 6:00 PM'},
      {'title': 'Detergent Restock', 'amount': '-Rs. 4,200', 'isIncome': false, 'date': 'Today, 2:30 PM'},
      {'title': 'Utility Bill', 'amount': '-Rs. 8,500', 'isIncome': false, 'date': 'Yesterday, 10:00 AM'},
      {'title': 'Daily Income - Orders', 'amount': '+Rs. 18,900', 'isIncome': true, 'date': 'Yesterday, 6:00 PM'},
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Finance & Reports'),
        actions: [
          IconButton(
            icon: const Icon(Icons.picture_as_pdf_rounded),
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Generating PDF Report...')),
              );
            },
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
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: LPStatCard(
                    title: 'Total Income',
                    value: 'Rs. 450,200',
                    icon: Icons.trending_up_rounded,
                    color: AppColors.success,
                    trend: 12.5,
                  ).animate().fadeIn(delay: 100.ms).slideY(begin: 0.1, end: 0),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: LPStatCard(
                    title: 'Total Expenses',
                    value: 'Rs. 120,400',
                    icon: Icons.trending_down_rounded,
                    color: AppColors.error,
                    trend: -5.2,
                  ).animate().fadeIn(delay: 200.ms).slideY(begin: 0.1, end: 0),
                ),
              ],
            ),
            const SizedBox(height: 12),
            LPStatCard(
              title: 'Net Profit (This Month)',
              value: 'Rs. 329,800',
              icon: Icons.account_balance_wallet_rounded,
              color: AppColors.memberPlatinum,
              trend: 18.4,
            ).animate().fadeIn(delay: 300.ms).slideY(begin: 0.1, end: 0),
            
            const SizedBox(height: 32),
            Text(
              'Recent Transactions',
              style: AppTextStyles.titleLarge.copyWith(
                color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
              ),
            ).animate().fadeIn(delay: 400.ms),
            const SizedBox(height: 16),
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: transactions.length,
              separatorBuilder: (context, index) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final t = transactions[index];
                final isIncome = t['isIncome'] as bool;
                final color = isIncome ? AppColors.success : AppColors.error;

                return Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: isDark ? AppColors.borderDark : AppColors.borderLight),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: 0.12),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          isIncome ? Icons.arrow_downward_rounded : Icons.arrow_upward_rounded,
                          color: color,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              t['title'] as String,
                              style: AppTextStyles.titleSmall.copyWith(
                                color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              t['date'] as String,
                              style: AppTextStyles.bodySmall.copyWith(
                                color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        t['amount'] as String,
                        style: AppTextStyles.titleMedium.copyWith(
                          color: color,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ).animate().fadeIn(delay: Duration(milliseconds: 500 + (index * 100))).slideX(begin: 0.1, end: 0);
              },
            ),
          ],
        ),
      ),
    );
  }
}
