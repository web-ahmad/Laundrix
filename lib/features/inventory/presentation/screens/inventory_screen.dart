import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';

class InventoryScreen extends StatelessWidget {
  const InventoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final inventoryItems = [
      {'name': 'Premium Detergent', 'stock': 12, 'unit': 'Liters', 'lowStockThreshold': 15, 'category': 'Chemicals'},
      {'name': 'Fabric Softener', 'stock': 28, 'unit': 'Liters', 'lowStockThreshold': 10, 'category': 'Chemicals'},
      {'name': 'Stain Remover', 'stock': 5, 'unit': 'Bottles', 'lowStockThreshold': 8, 'category': 'Chemicals'},
      {'name': 'Wire Hangers', 'stock': 450, 'unit': 'Pcs', 'lowStockThreshold': 100, 'category': 'Supplies'},
      {'name': 'Plastic Bags', 'stock': 50, 'unit': 'Rolls', 'lowStockThreshold': 20, 'category': 'Supplies'},
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('Inventory')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/inventory/add'),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add Item'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
      ),
      body: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: inventoryItems.length,
        separatorBuilder: (context, index) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final item = inventoryItems[index];
          final stock = item['stock'] as int;
          final threshold = item['lowStockThreshold'] as int;
          final isLowStock = stock <= threshold;

          return Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isLowStock 
                    ? AppColors.error 
                    : (isDark ? AppColors.borderDark : AppColors.borderLight),
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: (isLowStock ? AppColors.error : AppColors.primary).withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    isLowStock ? Icons.warning_rounded : Icons.inventory_2_rounded,
                    color: isLowStock ? AppColors.error : AppColors.primary,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item['name'] as String,
                        style: AppTextStyles.titleMedium.copyWith(
                          color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        item['category'] as String,
                        style: AppTextStyles.bodySmall.copyWith(
                          color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                        ),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '$stock ${item['unit']}',
                      style: AppTextStyles.titleMedium.copyWith(
                        color: isLowStock 
                            ? AppColors.error 
                            : (isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (isLowStock) ...[
                      const SizedBox(height: 4),
                      Text(
                        'Low Stock',
                        style: AppTextStyles.labelMedium.copyWith(color: AppColors.error),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ).animate().fadeIn(delay: Duration(milliseconds: index * 100)).slideX(begin: 0.1, end: 0);
        },
      ),
    );
  }
}
