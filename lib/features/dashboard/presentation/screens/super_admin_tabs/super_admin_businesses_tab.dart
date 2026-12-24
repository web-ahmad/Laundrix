import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_text_styles.dart';
import '../../../../businesses/presentation/providers/business_provider.dart';
import '../../../../businesses/domain/entities/business_entity.dart';

class SuperAdminBusinessesTab extends ConsumerWidget {
  const SuperAdminBusinessesTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final businessesAsync = ref.watch(allBusinessesProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return businessesAsync.when(
      data: (businesses) {
        if (businesses.isEmpty) {
          return const Center(child: Text('No businesses found.'));
        }

        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: businesses.length,
          separatorBuilder: (context, index) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            final b = businesses[index];
            final isActive = b.isActive;

            return Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: isDark ? AppColors.borderDark : AppColors.borderLight),
              ),
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Container(
                  width: 48, height: 48,
                  decoration: BoxDecoration(
                    color: AppColors.roleSuperAdmin.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.business_rounded, color: AppColors.roleSuperAdmin),
                ),
                title: Text(b.name, style: AppTextStyles.titleMedium.copyWith(
                  color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                )),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 4),
                    Text(b.email ?? 'No email', style: AppTextStyles.bodySmall.copyWith(
                      color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                    )),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(Icons.phone_rounded, size: 14, color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight),
                        const SizedBox(width: 4),
                        Text(b.phone ?? 'No phone', style: AppTextStyles.bodySmall.copyWith(
                          color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                        )),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: isActive 
                            ? AppColors.success.withValues(alpha: 0.12)
                            : AppColors.error.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(isActive ? 'Active' : 'Suspended', style: AppTextStyles.badge.copyWith(
                        color: isActive ? AppColors.success : AppColors.error,
                      )),
                    ),
                  ],
                ),
                trailing: _buildActionMenu(context, ref, b),
                onTap: () {
                  // View action
                },
              ),
            );
          },
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, stack) => Center(child: Text('Error: $err')),
    );
  }

  Widget _buildActionMenu(BuildContext context, WidgetRef ref, BusinessEntity business) {
    return PopupMenuButton<String>(
      icon: const Icon(Icons.more_vert_rounded),
      onSelected: (value) async {
        switch (value) {
          case 'view':
            context.push('/businesses/${business.id}');
            break;
          case 'edit':
            // Can be implemented later if there's an edit business screen.
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Edit business coming soon')),
            );
            break;
          case 'suspend':
            try {
              await Supabase.instance.client
                  .from('businesses')
                  .update({'is_active': false})
                  .eq('id', business.id);
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Business suspended')),
              );
              // ignore: unused_result
              ref.refresh(allBusinessesProvider);
            } catch (e) {
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Error suspending: $e')),
              );
            }
            break;
          case 'delete':
            try {
              await Supabase.instance.client
                  .from('businesses')
                  .delete()
                  .eq('id', business.id);
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Business deleted')),
              );
              // ignore: unused_result
              ref.refresh(allBusinessesProvider);
            } catch (e) {
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Error deleting: $e')),
              );
            }
            break;
        }
      },
      itemBuilder: (context) => [
        const PopupMenuItem(
          value: 'view',
          child: Row(
            children: [
              Icon(Icons.visibility_rounded, size: 20),
              SizedBox(width: 8),
              Text('View Details'),
            ],
          ),
        ),
        const PopupMenuItem(
          value: 'edit',
          child: Row(
            children: [
              Icon(Icons.edit_rounded, size: 20),
              SizedBox(width: 8),
              Text('Edit'),
            ],
          ),
        ),
        const PopupMenuItem(
          value: 'suspend',
          child: Row(
            children: [
              Icon(Icons.block_rounded, size: 20, color: AppColors.warning),
              SizedBox(width: 8),
              Text('Suspend', style: TextStyle(color: AppColors.warning)),
            ],
          ),
        ),
        const PopupMenuItem(
          value: 'delete',
          child: Row(
            children: [
              Icon(Icons.delete_rounded, size: 20, color: AppColors.error),
              SizedBox(width: 8),
              Text('Delete', style: TextStyle(color: AppColors.error)),
            ],
          ),
        ),
      ],
    );
  }
}

