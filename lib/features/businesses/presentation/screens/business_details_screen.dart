import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../domain/entities/business_entity.dart';
import '../providers/business_provider.dart';

class BusinessDetailsScreen extends ConsumerWidget {
  final String businessId;

  const BusinessDetailsScreen({super.key, required this.businessId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final businessesAsync = ref.watch(allBusinessesProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: Icon(Icons.arrow_back_rounded, color: isDark ? Colors.white : Colors.black),
          onPressed: () => context.pop(),
        ),
        title: Text('Business Details', style: AppTextStyles.headlineMedium.copyWith(color: isDark ? Colors.white : Colors.black)),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: businessesAsync.when(
        data: (businesses) {
          final business = businesses.firstWhere(
            (b) => b.id == businessId,
          );
          
          final isActive = business.isActive;

          return SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header Card
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: isDark ? AppColors.borderDark : AppColors.borderLight),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 80, height: 80,
                        decoration: BoxDecoration(
                          color: AppColors.roleSuperAdmin.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(16),
                          image: business.logoUrl != null ? DecorationImage(image: NetworkImage(business.logoUrl!), fit: BoxFit.cover) : null,
                        ),
                        child: business.logoUrl == null ? const Icon(Icons.business_rounded, color: AppColors.roleSuperAdmin, size: 40) : null,
                      ),
                      const SizedBox(width: 24),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(business.name, style: AppTextStyles.headlineMedium.copyWith(
                              color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                            )),
                            const SizedBox(height: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                              decoration: BoxDecoration(
                                color: isActive 
                                    ? AppColors.success.withValues(alpha: 0.12)
                                    : AppColors.error.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(isActive ? 'Active' : 'Suspended', style: AppTextStyles.badge.copyWith(
                                color: isActive ? AppColors.success : AppColors.error,
                              )),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                
                const SizedBox(height: 24),

                // Info Grid
                Text('Contact Information', style: AppTextStyles.titleMedium),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: isDark ? AppColors.borderDark : AppColors.borderLight),
                  ),
                  child: Column(
                    children: [
                      _buildInfoRow(context, Icons.email_rounded, 'Email', business.email ?? 'Not set'),
                      const Divider(height: 32),
                      _buildInfoRow(context, Icons.phone_rounded, 'Phone', business.phone ?? 'Not set'),
                      const Divider(height: 32),
                      _buildInfoRow(context, Icons.location_on_rounded, 'Address', business.address ?? 'Not set'),
                    ],
                  ),
                ),

                const SizedBox(height: 24),
                
                Text('Settings & Configuration', style: AppTextStyles.titleMedium),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: isDark ? AppColors.borderDark : AppColors.borderLight),
                  ),
                  child: Column(
                    children: [
                      _buildInfoRow(context, Icons.payments_rounded, 'Currency', business.currency),
                      const Divider(height: 32),
                      _buildInfoRow(context, Icons.percent_rounded, 'Tax Percent', '${business.taxPercent}%'),
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                Text('Account Status', style: AppTextStyles.titleMedium),
                const SizedBox(height: 12),
                _buildStatusCard(context, ref, business, isActive, isDark),
                const SizedBox(height: 32),
              ],
            ),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => Center(child: Text('Error loading business: $err')),
      ),
    );
  }

  /// Suspend / bahaal karne ka card.
  ///
  /// Suspend karne pe confirmation poochhta hai — ye poore business ka
  /// access rok deta hai, is liye ghalti se tap ho jana mehnga parta.
  Widget _buildStatusCard(
    BuildContext context,
    WidgetRef ref,
    BusinessEntity business,
    bool isActive,
    bool isDark,
  ) {
    final color = isActive ? AppColors.success : AppColors.error;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                isActive ? Icons.check_circle_rounded : Icons.block_rounded,
                color: color,
                size: 20,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  isActive ? 'Ye business chal raha hai' : 'Ye business suspended hai',
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: isDark ? Colors.white : Colors.black,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            isActive
                ? 'Suspend karne pe is business ke saare users login nahi kar sakenge.'
                : 'Bahaal karne pe users dobara login kar sakenge.',
            style: AppTextStyles.bodySmall.copyWith(
              color: isDark
                  ? AppColors.textSecondaryDark
                  : AppColors.textSecondaryLight,
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: color,
                side: BorderSide(color: color.withValues(alpha: 0.5)),
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              icon: Icon(
                isActive ? Icons.pause_circle_outline_rounded : Icons.play_circle_outline_rounded,
                size: 18,
              ),
              label: Text(isActive ? 'Suspend Business' : 'Reactivate Business'),
              onPressed: () async {
                if (isActive) {
                  final confirmed = await showDialog<bool>(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      title: const Text('Suspend business?'),
                      content: Text(
                        '${business.name} ke saare users login nahi kar sakenge. '
                        'Aap isay kabhi bhi bahaal kar sakte hain.',
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(ctx, false),
                          child: const Text('Cancel'),
                        ),
                        FilledButton(
                          style: FilledButton.styleFrom(
                              backgroundColor: AppColors.error),
                          onPressed: () => Navigator.pop(ctx, true),
                          child: const Text('Suspend'),
                        ),
                      ],
                    ),
                  );
                  if (confirmed != true) return;
                }

                final toggle = ref.read(toggleBusinessActiveProvider);
                final error = await toggle(business.id, !isActive);

                if (!context.mounted) return;

                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(error ??
                        (isActive
                            ? '${business.name} suspend ho gaya'
                            : '${business.name} bahaal ho gaya')),
                    backgroundColor:
                        error != null ? AppColors.error : AppColors.success,
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(BuildContext context, IconData icon, String label, String value) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: isDark ? AppColors.surfaceDark2 : AppColors.surfaceLight2,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 20, color: AppColors.primary),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: AppTextStyles.labelSmall.copyWith(
                color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
              )),
              Text(value, style: AppTextStyles.bodyLarge.copyWith(
                color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
              )),
            ],
          ),
        ),
      ],
    );
  }
}
