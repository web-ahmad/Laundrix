// lib/features/dashboard/presentation/screens/delivery_dashboard_screen.dart

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../shared/widgets/lp_order_list_card.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../orders/domain/entities/order_entity.dart';
import '../../../orders/presentation/providers/order_provider.dart';
import '../widgets/dashboard_app_bar.dart';

class DeliveryDashboardScreen extends ConsumerStatefulWidget {
  const DeliveryDashboardScreen({super.key});

  @override
  ConsumerState<DeliveryDashboardScreen> createState() => _DeliveryDashboardScreenState();
}

class _DeliveryDashboardScreenState extends ConsumerState<DeliveryDashboardScreen> with SingleTickerProviderStateMixin {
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

  Future<void> _notifyCustomerDelivered(OrderEntity order) async {
    if (order.customerPhone == null || order.customerPhone!.isEmpty) return;
    
    // Format phone
    String phone = order.customerPhone!.replaceAll(RegExp(r'[^\d+]'), '');
    if (phone.startsWith('0')) {
      phone = '+92${phone.substring(1)}';
    }

    final message = 'Hello ${order.customerName},\nYour laundry order ${order.orderNumber} has been successfully delivered! Thank you for choosing LaundryPro. We hope you love the service!';
    final url = Uri.parse('whatsapp://send?phone=$phone&text=${Uri.encodeComponent(message)}');
    
    if (await canLaunchUrl(url)) {
      await launchUrl(url);
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('WhatsApp not installed or could not be opened.')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    final orderState = ref.watch(orderListProvider);
    final allOrders = orderState.orders;
    
    // Delivery queues
    final openQueue = allOrders.where((o) => 
        o.status == OrderStatus.ready && 
        o.assignedStaffId == null).toList();
        
    final myTasks = allOrders.where((o) => 
        (o.status == OrderStatus.ready || o.status == OrderStatus.delivered) && 
        o.assignedStaffId == user?.id).toList();

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            DashboardAppBar(
              name: user?.name ?? 'Delivery Rider',
              role: 'Delivery',
              roleColor: AppColors.roleDelivery,
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: _buildRoleCard(context, isDark, openQueue.length, myTasks.length),
            ),
            TabBar(
              controller: _tabController,
              indicatorColor: AppColors.roleDelivery,
              labelColor: AppColors.roleDelivery,
              unselectedLabelColor: isDark ? AppColors.textTertiaryDark : AppColors.textTertiaryLight,
              tabs: const [
                Tab(text: 'Open Queue'),
                Tab(text: 'My Deliveries'),
              ],
            ),
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  _buildOrderList(openQueue, 'Accept Delivery', (order) {
                    ref.read(orderListProvider.notifier).assignOrder(order.id, user?.id, user?.name);
                  }),
                  _buildOrderList(myTasks, 'Complete Delivery (Notify)', (order) async {
                    if (order.status == OrderStatus.delivered) {
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Already delivered!')));
                      return;
                    }
                    final success = await ref.read(orderListProvider.notifier).updateStatus(order.id, OrderStatus.delivered, changedBy: user?.name);
                    if (success) {
                      _notifyCustomerDelivered(order);
                    }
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
        final isDelivered = order.status == OrderStatus.delivered;
        return LPOrderListCard(
          order: order,
          onTap: () => context.push('/order/${order.id}'),
          actionLabel: isDelivered ? 'Delivered' : actionLabel,
          onAction: isDelivered ? () {} : () => onAction(order),
        ).animate().fadeIn(delay: Duration(milliseconds: 100 + (index * 50))).slideY(begin: 0.1, end: 0);
      },
    );
  }

  Widget _buildRoleCard(BuildContext context, bool isDark, int waiting, int inProgress) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.roleDelivery.withValues(alpha: 0.9), AppColors.roleDelivery],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppColors.roleDelivery.withValues(alpha: 0.3),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Delivery Dashboard',
            style: AppTextStyles.headlineSmall.copyWith(color: Colors.white),
          ),
          const SizedBox(height: 6),
          Text(
            'Manage and track your assigned deliveries.',
            style: AppTextStyles.bodyMedium.copyWith(color: Colors.white.withValues(alpha: 0.8)),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              _statPill('Open', waiting.toString()),
              const SizedBox(width: 12),
              _statPill('My Deliveries', inProgress.toString()),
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
        color: Colors.white.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        children: [
          Text(value, style: AppTextStyles.titleLarge.copyWith(color: Colors.white, fontWeight: FontWeight.w800)),
          Text(label, style: AppTextStyles.bodySmall.copyWith(color: Colors.white.withValues(alpha: 0.9))),
        ],
      ),
    );
  }
}
