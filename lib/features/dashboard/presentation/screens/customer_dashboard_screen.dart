import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../customers/presentation/providers/customer_provider.dart';
import '../../../orders/presentation/providers/order_provider.dart';
import '../../../customers/domain/entities/customer_entity.dart';
import '../../../orders/domain/entities/order_entity.dart';
import '../widgets/dashboard_app_bar.dart';

class CustomerDashboardScreen extends ConsumerWidget {
  const CustomerDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    // Fetch real customer data
    final customerState = ref.watch(customerProvider);
    CustomerEntity? currentCustomer;
    try {
      currentCustomer = customerState.customers.firstWhere(
        (c) => (user?.phone != null && user!.phone!.isNotEmpty && c.phone == user.phone) || 
               (user?.email != null && user!.email!.isNotEmpty && c.email == user.email),
      );
    } catch (_) {
      // Fallback if not found
    }

    final points = currentCustomer?.loyaltyPoints ?? 0;
    final tier = currentCustomer?.membershipTier ?? MembershipTier.silver;
    
    // Fetch real orders
    final orderState = ref.watch(orderListProvider);
    final customerOrders = orderState.orders.where((o) => 
      (user?.phone != null && o.customerPhone == user?.phone) || 
      (currentCustomer != null && o.customerId == currentCustomer.id)
    ).toList();
    
    final activeOrders = customerOrders.where((o) => 
      o.status != OrderStatus.delivered && o.status != OrderStatus.cancelled
    ).toList();
    
    final activeOrder = activeOrders.isNotEmpty ? activeOrders.first : null;

    return Scaffold(
      backgroundColor: isDark ? AppColors.bgDark : AppColors.bgLight,
      body: SafeArea(
        child: Column(
          children: [
            DashboardAppBar(
              name: user?.name ?? currentCustomer?.name ?? 'Customer',
              role: '${tier.label} Member',
              roleColor: _getTierColor(tier),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildLoyaltyCard(context, isDark, points, tier).animate().fadeIn(delay: 100.ms).slideY(begin: 0.1, end: 0),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: ElevatedButton.icon(
                        onPressed: () => context.push('/nearby-branches'),
                        icon: const Icon(Icons.add_circle_outline_rounded, color: Colors.white, size: 28),
                        label: Text(
                          'Create New Order',
                          style: AppTextStyles.titleMedium.copyWith(color: Colors.white, fontWeight: FontWeight.bold),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          elevation: 4,
                          shadowColor: AppColors.primary.withValues(alpha: 255 * 0.4),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        ),
                      ),
                    ).animate().fadeIn(delay: 150.ms).slideY(begin: 0.1, end: 0),
                    const SizedBox(height: 24),
                    
                    if (activeOrder != null)
                      _buildActiveOrderCard(context, isDark, activeOrder).animate().fadeIn(delay: 200.ms).slideY(begin: 0.1, end: 0)
                    else
                      _buildNoActiveOrder(context, isDark).animate().fadeIn(delay: 200.ms).slideY(begin: 0.1, end: 0),
                      
                    const SizedBox(height: 24),
                    Text(
                      'Quick Actions',
                      style: AppTextStyles.titleLarge.copyWith(
                        color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                      ),
                    ).animate().fadeIn(delay: 300.ms),
                    const SizedBox(height: 12),
                    _buildQuickActions(context, isDark).animate().fadeIn(delay: 400.ms).slideY(begin: 0.1, end: 0),
                    const SizedBox(height: 32),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Color _getTierColor(MembershipTier tier) {
    switch (tier) {
      case MembershipTier.gold: return AppColors.memberGold;
      case MembershipTier.platinum: return AppColors.memberPlatinum;
      default: return AppColors.memberSilver;
    }
  }

  Widget _buildLoyaltyCard(BuildContext context, bool isDark, int points, MembershipTier tier) {
    final bool isGold = tier == MembershipTier.gold || tier == MembershipTier.platinum;
    final int target = tier == MembershipTier.silver ? 25000 : 100000; 
    // Just a sample logic for progress
    final double progress = (points % 1000) / 1000.0;
    
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: isGold ? AppColors.goldGradient : const LinearGradient(colors: [Color(0xFF94A3B8), Color(0xFF64748B)]),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: (isGold ? AppColors.memberGold : AppColors.memberSilver).withOpacity(0.3),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(Icons.star_rounded, color: Colors.white, size: 24),
                  const SizedBox(width: 8),
                  Text(
                    '${tier.label} Tier',
                    style: AppTextStyles.titleMedium.copyWith(color: Colors.white),
                  ),
                ],
              ),
              Text(
                '$points pts',
                style: AppTextStyles.titleMedium.copyWith(color: Colors.white),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: progress > 0 ? progress : 0.05,
              backgroundColor: Colors.white.withOpacity(0.3),
              valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
              minHeight: 8,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Keep ordering to earn more points!',
            style: AppTextStyles.bodySmall.copyWith(color: Colors.white.withOpacity(0.9)),
          ),
        ],
      ),
    );
  }

  Widget _buildActiveOrderCard(BuildContext context, bool isDark, OrderEntity order) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDark ? AppColors.borderDark : AppColors.borderLight,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Active Order',
                style: AppTextStyles.titleMedium.copyWith(
                  color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.primary.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  order.status.label,
                  style: AppTextStyles.labelMedium.copyWith(color: AppColors.primary),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.primary.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.local_laundry_service_rounded, color: AppColors.primary),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Order #${order.orderNumber}',
                      style: AppTextStyles.titleSmall.copyWith(
                        color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${order.garments.length} Items • Expected ${order.deliveryDate != null ? DateFormat('MMM d, y').format(order.deliveryDate!) : "Soon"}',
                      style: AppTextStyles.bodySmall.copyWith(
                        color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: () {
                context.push('/order/${order.id}');
              },
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: AppColors.primary),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: const Text('Track Order'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNoActiveOrder(BuildContext context, bool isDark) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDark ? AppColors.borderDark : AppColors.borderLight,
        ),
      ),
      child: Column(
        children: [
          Icon(Icons.check_circle_outline_rounded, size: 48, color: AppColors.success.withOpacity(0.8)),
          const SizedBox(height: 16),
          Text(
            'No Active Orders',
            style: AppTextStyles.titleMedium.copyWith(
              color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'All your laundry is clean! Ready for a new order?',
            textAlign: TextAlign.center,
            style: AppTextStyles.bodyMedium.copyWith(
              color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton.icon(
              onPressed: () => context.push('/nearby-branches'),
              icon: const Icon(Icons.location_on_rounded, color: Colors.white),
              label: const Text('Find Nearby Branch'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActions(BuildContext context, bool isDark) {
    final actions = [
      {'label': 'Nearby Branches', 'icon': Icons.map_rounded, 'color': AppColors.primary, 'route': '/nearby-branches'},
      {'label': 'Request Pickup', 'icon': Icons.local_shipping_rounded, 'color': AppColors.statusPending, 'route': '/customer/pickup'},
      {'label': 'Order History', 'icon': Icons.history_rounded, 'color': AppColors.statusDelivered, 'route': '/customer/history'},
      {'label': 'Chat Support', 'icon': Icons.support_agent_rounded, 'color': AppColors.info, 'route': '/customer/chat'},
    ];

    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 2,
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      childAspectRatio: 1.5,
      children: actions.map((a) {
        final color = a['color'] as Color;
        return GestureDetector(
          onTap: () {
            if (a['route'] != null) {
              context.push(a['route'] as String);
            }
          },
          child: Container(
            decoration: BoxDecoration(
              color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isDark ? AppColors.borderDark : AppColors.borderLight,
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(a['icon'] as IconData, color: color, size: 28),
                const SizedBox(height: 8),
                Text(
                  a['label'] as String,
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }
}

