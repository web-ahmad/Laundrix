import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../shared/widgets/lp_order_list_card.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../orders/domain/entities/order_entity.dart';
import '../../../orders/presentation/providers/order_provider.dart';
import '../../../pos/presentation/screens/scanner_screen.dart';
import '../widgets/dashboard_app_bar.dart';

class ManagerDashboardScreen extends ConsumerWidget {
  const ManagerDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final orderState = ref.watch(orderListProvider);
    
    // Managers can generally see all active orders for their branch.
    // For now we filter by assignedStaffId if they have specific assignments,
    // or all active orders if they are not explicitly assigned.
    // OrderStatus enum ko String se compare kiya ja raha tha — ye hamesha
    // true hota tha, is liye delivered/cancelled orders bhi list mein aate thay.
    final branchOrders = orderState.orders
        .where((o) =>
            o.branchId == user?.branchId &&
            o.status != OrderStatus.delivered &&
            o.status != OrderStatus.cancelled)
        .toList();

    return Scaffold(
      backgroundColor: isDark ? AppColors.bgDark : AppColors.bgLight,
      body: SafeArea(
        child: Column(
          children: [
            DashboardAppBar(
              name: user?.name ?? 'Branch Manager',
              role: 'Branch Manager',
              roleColor: AppColors.roleManager,
            ),
            Expanded(
              child: CustomScrollView(
                slivers: [
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: _buildRoleCard(context, isDark, branchOrders.length),
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                      child: Text('Active Branch Orders', style: AppTextStyles.cardTitle.copyWith(
                        color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                      )),
                    ),
                  ),
                  if (orderState.isLoading && branchOrders.isEmpty)
                    const SliverFillRemaining(
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (branchOrders.isEmpty)
                    SliverFillRemaining(
                      child: Center(
                        child: Text(
                          'No active branch orders.',
                          style: AppTextStyles.bodyLarge.copyWith(
                            color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                          ),
                        ),
                      ),
                    )
                  else
                    SliverPadding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      sliver: SliverList(
                        delegate: SliverChildBuilderDelegate(
                          (context, index) {
                            final order = branchOrders[index];
                            return LPOrderListCard(
                              order: order,
                              onTap: () => context.push('/order/${order.id}'),
                            ).animate().fadeIn(delay: Duration(milliseconds: 100 + (index * 50))).slideY(begin: 0.1, end: 0);
                          },
                          childCount: branchOrders.length,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          FloatingActionButton.small(
            heroTag: 'scan_qr_fab_manager',
            onPressed: () => _scanReceipt(context, ref),
            backgroundColor: AppColors.secondary,
            foregroundColor: Colors.white,
            tooltip: 'Scan Receipt',
            child: const Icon(Icons.qr_code_scanner_rounded),
          ),
          const SizedBox(height: 12),
          FloatingActionButton.extended(
            heroTag: 'new_order_fab_manager',
            onPressed: () => context.push('/pos'),
            icon: const Icon(Icons.add_rounded),
            label: const Text('New Order'),
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
          ),
        ],
      ),
    );
  }

  Future<void> _scanReceipt(BuildContext context, WidgetRef ref) async {
    final code = await ScannerScreen.open(context, title: 'Scan Receipt');
    if (code == null || code.isEmpty) return;
    
    if (context.mounted) {
      final order = await ref.read(orderListProvider.notifier).findByCode(code);
      if (!context.mounted) return;
      if (order != null) {
        context.push('/order/${order.id}');
      } else {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Order not found for code: $code')),
          );
        }
      }
    }
  }

  Widget _buildRoleCard(BuildContext context, bool isDark, int assignedCount) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.roleManager.withValues(alpha: 255 * 0.9), AppColors.roleManager],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppColors.roleManager.withValues(alpha: 255 * 0.3),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.check_circle_rounded, color: Colors.white, size: 20),
              const SizedBox(width: 8),
              Text(
                'You are logged in as Branch Manager',
                style: AppTextStyles.labelMedium.copyWith(color: Colors.white),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            'Ready for Duty',
            style: AppTextStyles.headlineSmall.copyWith(color: Colors.white),
          ),
          const SizedBox(height: 6),
          Text(
            'Oversee branch operations and orders.',
            style: AppTextStyles.bodyMedium.copyWith(color: Colors.white.withValues(alpha: 255 * 0.8)),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              _statPill('Active Orders', assignedCount.toString()),
            ],
          ),
        ],
      ),
    ).animate().fadeIn(delay: 200.ms).slideY(begin: 0.2, end: 0);
  }

  Widget _statPill(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 255 * 0.2),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        children: [
          Text(value, style: AppTextStyles.titleLarge.copyWith(color: Colors.white, fontWeight: FontWeight.w800)),
          Text(label, style: AppTextStyles.bodySmall.copyWith(color: Colors.white.withValues(alpha: 255 * 0.9))),
        ],
      ),
    );
  }
}
