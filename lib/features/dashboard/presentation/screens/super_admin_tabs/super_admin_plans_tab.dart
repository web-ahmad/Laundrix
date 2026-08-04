import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_text_styles.dart';
import '../../../../businesses/domain/entities/subscription_plan_entity.dart';
import '../../../../businesses/presentation/providers/subscription_provider.dart';

class SuperAdminPlansTab extends ConsumerStatefulWidget {
  const SuperAdminPlansTab({super.key});

  @override
  ConsumerState<SuperAdminPlansTab> createState() => _SuperAdminPlansTabState();
}

class _SuperAdminPlansTabState extends ConsumerState<SuperAdminPlansTab> {
  void _showPlanDialog({SubscriptionPlanEntity? existingPlan}) {
    final nameCtrl = TextEditingController(text: existingPlan?.name);
    final priceCtrl = TextEditingController(text: existingPlan?.price.toString());
    final cycleCtrl = TextEditingController(text: existingPlan?.billingCycle ?? 'monthly');
    final featuresCtrl = TextEditingController(text: existingPlan?.features.join('\n'));
    bool isActive = existingPlan?.isActive ?? true;

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            final isDark = Theme.of(context).brightness == Brightness.dark;
            return AlertDialog(
              backgroundColor: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
              title: Text(existingPlan == null ? 'New Plan' : 'Edit Plan', style: AppTextStyles.headlineSmall.copyWith(
                color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
              )),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: nameCtrl,
                      decoration: const InputDecoration(labelText: 'Plan Name'),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: priceCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Price'),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: cycleCtrl,
                      decoration: const InputDecoration(labelText: 'Billing Cycle (monthly/yearly)'),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: featuresCtrl,
                      maxLines: 4,
                      decoration: const InputDecoration(
                        labelText: 'Features (one per line)',
                        alignLabelWithHint: true,
                      ),
                    ),
                    const SizedBox(height: 16),
                    SwitchListTile(
                      title: const Text('Is Active'),
                      value: isActive,
                      onChanged: (val) => setState(() => isActive = val),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: AppColors.roleSuperAdmin, foregroundColor: Colors.white),
                  onPressed: () async {
                    final features = featuresCtrl.text.split('\n').where((s) => s.trim().isNotEmpty).toList();
                    final newPlan = SubscriptionPlanEntity(
                      id: existingPlan?.id ?? const Uuid().v4(),
                      name: nameCtrl.text,
                      price: double.tryParse(priceCtrl.text) ?? 0,
                      billingCycle: cycleCtrl.text,
                      features: features,
                      isActive: isActive,
                    );
                    
                    if (existingPlan == null) {
                      await ref.read(subscriptionPlansNotifierProvider.notifier).addPlan(newPlan);
                    } else {
                      await ref.read(subscriptionPlansNotifierProvider.notifier).updatePlan(newPlan);
                    }
                    
                    // ignore: unused_result
                    ref.refresh(subscriptionPlansProvider);
                    if (context.mounted) {
                      Navigator.pop(context);
                    }
                  },
                  child: const Text('Save'),
                ),
              ],
            );
          }
        );
      }
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final plansAsync = ref.watch(subscriptionPlansProvider);

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: plansAsync.when(
        data: (plans) {
          if (plans.isEmpty) {
            return const Center(child: Text('No plans created yet.'));
          }

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: plans.length,
            separatorBuilder: (context, index) => const SizedBox(height: 16),
            itemBuilder: (context, index) {
              final plan = plans[index];
              final priceFormat = NumberFormat.currency(symbol: 'Rs. ', decimalDigits: 0);

              return Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: plan.isActive ? AppColors.roleSuperAdmin : (isDark ? AppColors.borderDark : AppColors.borderLight),
                    width: plan.isActive ? 2 : 1,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          plan.name,
                          style: AppTextStyles.titleLarge.copyWith(
                            color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: plan.isActive 
                                ? AppColors.success.withValues(alpha: 0.12)
                                : AppColors.error.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            plan.isActive ? 'Active' : 'Disabled', 
                            style: AppTextStyles.badge.copyWith(
                              color: plan.isActive ? AppColors.success : AppColors.error,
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
                          priceFormat.format(plan.price),
                          style: AppTextStyles.headlineSmall.copyWith(
                            color: AppColors.roleSuperAdmin,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          ' / ${plan.billingCycle}',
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
                    ...plan.features.map((feature) => Padding(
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
                          onPressed: () => _showPlanDialog(existingPlan: plan),
                          icon: const Icon(Icons.edit_rounded, size: 20),
                          label: const Text('Edit Plan'),
                        ),
                      ],
                    )
                  ],
                ),
              );
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => Center(child: Text('Error: $err')),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showPlanDialog(),
        backgroundColor: AppColors.roleSuperAdmin,
        icon: const Icon(Icons.add_rounded, color: Colors.white),
        label: Text('New Plan', style: AppTextStyles.labelLarge.copyWith(color: Colors.white)),
      ),
    );
  }
}
