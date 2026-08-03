import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_text_styles.dart';
import '../../../../../shared/widgets/lp_stat_card.dart';
import '../../../../businesses/presentation/providers/business_provider.dart';
import '../../../../orders/presentation/providers/order_provider.dart';

class SuperAdminDashboardTab extends ConsumerWidget {
  const SuperAdminDashboardTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statsAsync = ref.watch(superAdminStatsProvider);
    final businessesAsync = ref.watch(allBusinessesProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          statsAsync.when(
            data: (stats) {
              final revenue = NumberFormat.compactCurrency(symbol: 'Rs. ').format(stats['monthly_revenue']);
              
              return GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: 2,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 1.15,
                children: [
                  LPStatCard(
                    title: 'Total Businesses',
                    value: '${stats['total_businesses']}',
                    icon: Icons.business_rounded,
                    color: AppColors.roleSuperAdmin,
                    trend: 0,
                  ),
                  LPStatCard(
                    title: 'Monthly Revenue',
                    value: revenue,
                    icon: Icons.payments_rounded,
                    color: AppColors.success,
                    trend: 0,
                  ),
                  LPStatCard(
                    title: 'Active Users',
                    value: '${stats['total_users']}',
                    icon: Icons.people_rounded,
                    color: AppColors.primary,
                    trend: 0,
                  ),
                  LPStatCard(
                    title: 'Total Orders',
                    value: '${stats['total_orders']}',
                    icon: Icons.receipt_long_rounded,
                    color: AppColors.warning,
                    trend: 0,
                  ),
                ].asMap().entries.map((e) =>
                  e.value.animate().fadeIn(delay: Duration(milliseconds: e.key * 80 + 200)).slideY(begin: 0.3, end: 0)
                ).toList(),
              );
            },
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (err, stack) => Text('Error loading stats: $err'),
          ),

          const SizedBox(height: 24),

          businessesAsync.when(
            data: (businesses) {
              if (businesses.isEmpty) {
                return _buildEmptyState(isDark);
              }

              final recent = businesses.take(5).toList();

              return Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: isDark ? AppColors.borderDark : AppColors.borderLight),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Recent Businesses', style: AppTextStyles.cardTitle.copyWith(
                      color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                    )),
                    const SizedBox(height: 12),
                    ...recent.map((b) => ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Container(
                        width: 40, height: 40,
                        decoration: BoxDecoration(
                          color: AppColors.roleSuperAdmin.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(Icons.business_rounded, color: AppColors.roleSuperAdmin, size: 20),
                      ),
                      title: Text(b.name, style: AppTextStyles.titleSmall.copyWith(
                        color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                      )),
                      subtitle: Text(b.address ?? 'No address set', style: AppTextStyles.bodySmall.copyWith(
                        color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                      )),
                      trailing: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.success.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text('Active', style: AppTextStyles.badge.copyWith(
                          color: AppColors.success,
                        )),
                      ),
                    )),
                  ],
                ),
              ).animate().fadeIn(delay: 600.ms);
            },
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (err, stack) => Text('Error loading businesses: $err'),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(bool isDark) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: isDark ? AppColors.borderDark : AppColors.borderLight),
      ),
      child: Column(
        children: [
          Icon(Icons.business_rounded, size: 48, color: AppColors.roleSuperAdmin.withValues(alpha: 0.5)),
          const SizedBox(height: 16),
          Text('No Businesses Yet', style: AppTextStyles.titleMedium),
          const SizedBox(height: 8),
          Text(
            'Create your first business by tapping the + button below.',
            textAlign: TextAlign.center,
            style: AppTextStyles.bodyMedium.copyWith(
              color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
            ),
          ),
        ],
      ),
    );
  }
}
