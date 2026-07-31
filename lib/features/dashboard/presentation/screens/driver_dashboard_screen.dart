import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../shared/widgets/lp_order_list_card.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../orders/domain/entities/order_entity.dart';
import '../../../orders/presentation/providers/order_provider.dart';
import '../widgets/dashboard_app_bar.dart';

class DriverDashboardScreen extends ConsumerStatefulWidget {
  const DriverDashboardScreen({super.key});

  @override
  ConsumerState<DriverDashboardScreen> createState() => _DriverDashboardScreenState();
}

class _DriverDashboardScreenState extends ConsumerState<DriverDashboardScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    final orderState = ref.watch(orderListProvider);
    final allOrders = orderState.orders;
    
    // Driver queues
    final readyOrders = allOrders.where((o) => o.status == OrderStatus.ready).toList();
    final outForDeliveryOrders = allOrders.where((o) => o.status == OrderStatus.outForDelivery).toList();

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            DashboardAppBar(
              name: user?.name ?? 'Delivery Driver',
              role: 'Driver',
              roleColor: AppColors.roleDelivery,
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: _buildRoleCard(context, isDark, readyOrders.length, outForDeliveryOrders.length),
            ),
            TabBar(
              controller: _tabController,
              indicatorColor: AppColors.roleDelivery,
              labelColor: AppColors.roleDelivery,
              unselectedLabelColor: isDark ? AppColors.textTertiaryDark : AppColors.textTertiaryLight,
              tabs: const [
                Tab(text: 'Ready for Pickup'),
                Tab(text: 'Out For Delivery'),
              ],
            ),
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  _buildOrderList(readyOrders, 'Start Delivery', (order) {
                    ref.read(orderListProvider.notifier).updateStatus(order.id, OrderStatus.outForDelivery);
                  }),
                  _buildOrderList(outForDeliveryOrders, 'Mark as Delivered', (order) {
                    ref.read(orderListProvider.notifier).updateStatus(order.id, OrderStatus.delivered);
                  }),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOrderList(List<OrderEntity> orders, String actionLabel, Function(OrderEntity) onAction) {
    if (orders.isEmpty) {
      return const Center(child: Text('No orders in this queue.'));
    }
    
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: orders.length,
      itemBuilder: (context, index) {
        final order = orders[index];
        return LPOrderListCard(
          order: order,
          onTap: () => context.push('/order/${order.id}'),
          actionLabel: actionLabel,
          onAction: () => onAction(order),
        ).animate().fadeIn(delay: Duration(milliseconds: 100 + (index * 50))).slideY(begin: 0.1, end: 0);
      },
    );
  }

  Widget _buildRoleCard(BuildContext context, bool isDark, int ready, int inProgress) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.roleDelivery.withOpacity(0.9), AppColors.roleDelivery],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppColors.roleDelivery.withOpacity(0.3),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Driver Dashboard',
            style: AppTextStyles.headlineSmall.copyWith(color: Colors.white),
          ),
          const SizedBox(height: 6),
          Text(
            'Manage your daily delivery routes.',
            style: AppTextStyles.bodyMedium.copyWith(color: Colors.white.withOpacity(0.8)),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              _statPill('Ready', ready.toString()),
              const SizedBox(width: 12),
              _statPill('Out for Delivery', inProgress.toString()),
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
        color: Colors.white.withOpacity(0.2),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        children: [
          Text(value, style: AppTextStyles.titleLarge.copyWith(color: Colors.white, fontWeight: FontWeight.w800)),
          Text(label, style: AppTextStyles.bodySmall.copyWith(color: Colors.white.withOpacity(0.9))),
        ],
      ),
    );
  }
}
