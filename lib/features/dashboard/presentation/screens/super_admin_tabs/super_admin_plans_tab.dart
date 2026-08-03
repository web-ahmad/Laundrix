import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_text_styles.dart';

class SuperAdminPlansTab extends ConsumerWidget {
  const SuperAdminPlansTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    // Mocked plans list for the UI. Normally this would be fetched from a provider.
    final plans = [
      {
        'id': '1',
        'name': 'Basic Plan',
        'price': 3000,
        'billing_cycle': 'month',
        'features': ['Up to 1000 orders/month', '1 Branch', 'Basic Support'],
        'is_active': true,
      },
      {
        'id': '2',
        'name': 'Pro Plan',
        'price': 7000,
        'billing_cycle': 'month',
        'features': ['Unlimited Orders', 'Up to 5 Branches', 'Priority Support', 'Advanced Analytics'],
        'is_active': true,
      }
    ];

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: plans.length,
        separatorBuilder: (context, index) => const SizedBox(height: 16),
        itemBuilder: (context, index) {
          final plan = plans[index];
          final priceFormat = NumberFormat.currency(symbol: 'Rs. ', decimalDigits: 0);
          final bool isActive = plan['is_active'] as bool;

          return Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: isActive ? AppColors.roleSuperAdmin : (isDark ? AppColors.borderDark : AppColors.borderLight),
                width: isActive ? 2 : 1,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      plan['name'] as String,
                      style: AppTextStyles.titleLarge.copyWith(
                        color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: isActive 
                            ? AppColors.success.withValues(alpha: 0.12)
                            : AppColors.error.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        isActive ? 'Active' : 'Disabled', 
                        style: AppTextStyles.badge.copyWith(
                          color: isActive ? AppColors.success : AppColors.error,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      priceFormat.format(plan['price']),
                      style: AppTextStyles.headlineSmall.copyWith(
                        color: AppColors.roleSuperAdmin,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      ' / ${plan['billing_cycle']}',
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                const Divider(),
                const SizedBox(height: 16),
                Text('Features included:', style: AppTextStyles.titleSmall.copyWith(
                  color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                )),
                const SizedBox(height: 8),
                ...(plan['features'] as List<String>).map((feature) => Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    children: [
                      const Icon(Icons.check_circle_rounded, size: 18, color: AppColors.success),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          feature,
                          style: AppTextStyles.bodyMedium.copyWith(
                            color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                          ),
                        ),
                      ),
                    ],
                  ),
                )),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton.icon(
                      onPressed: () {},
                      icon: const Icon(Icons.edit_rounded, size: 20),
                      label: const Text('Edit Plan'),
                    ),
                  ],
                )
              ],
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          // Open create plan dialog / screen
        },
        backgroundColor: AppColors.roleSuperAdmin,
        icon: const Icon(Icons.add_rounded, color: Colors.white),
        label: Text('New Plan', style: AppTextStyles.labelLarge.copyWith(color: Colors.white)),
      ),
    );
  }
}
