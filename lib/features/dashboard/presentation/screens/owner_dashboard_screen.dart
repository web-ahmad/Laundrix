// lib/features/dashboard/presentation/screens/owner_dashboard_screen.dart

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../shared/widgets/lp_order_status_badge.dart';
import '../../../../shared/widgets/lp_stat_card.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../customers/presentation/providers/customer_provider.dart';
import '../../../customers/presentation/screens/customer_list_screen.dart';
import '../../../finance/presentation/screens/finance_screen.dart';
import '../../../orders/domain/entities/order_entity.dart';
import '../../../orders/presentation/providers/order_provider.dart';
import '../../../orders/presentation/screens/order_list_screen.dart';
import '../../../pos/presentation/screens/scanner_screen.dart';
import '../../../settings/presentation/screens/settings_screen.dart';
import '../widgets/dashboard_app_bar.dart';
import '../widgets/owner_nav_bar.dart';

class OwnerDashboardScreen extends ConsumerStatefulWidget {
  const OwnerDashboardScreen({super.key});

  @override
  ConsumerState<OwnerDashboardScreen> createState() =>
      _OwnerDashboardScreenState();
}

class _OwnerDashboardScreenState
    extends ConsumerState<OwnerDashboardScreen> {
  int _currentTab = 0;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor:
          isDark ? AppColors.bgDark : AppColors.bgLight,
      body: IndexedStack(
        index: _currentTab,
        children: [
          _OwnerHomeTab(onSeeAllOrders: () => setState(() => _currentTab = 1)),
          const OrderListScreen(),
          CustomerListScreen(),
          FinanceScreen(),
          SettingsScreen(),
        ],
      ),
      floatingActionButton: _currentTab == 0 || _currentTab == 1
          ? Column(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                FloatingActionButton.small(
                  heroTag: 'scan_qr_fab_owner',
                  onPressed: () => _scanReceipt(context, ref),
                  backgroundColor: AppColors.secondary,
                  foregroundColor: Colors.white,
                  tooltip: 'Scan Receipt',
                  child: const Icon(Icons.qr_code_scanner_rounded),
                ),
                const SizedBox(height: 12),
                FloatingActionButton.extended(
                  heroTag: 'new_order_fab_owner',
                  onPressed: () => context.push('/pos'),
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('New Order'),
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                ),
              ],
            )
          : null,
      bottomNavigationBar: OwnerNavBar(
        currentIndex: _currentTab,
        onTap: (i) => setState(() => _currentTab = i),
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
}

// ─── Home Tab ─────────────────────────────────────────────────────────────────
class _OwnerHomeTab extends ConsumerWidget {
  final VoidCallback onSeeAllOrders;
  const _OwnerHomeTab({required this.onSeeAllOrders});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);

    final orderState = ref.watch(orderListProvider);
    final customerState = ref.watch(customerProvider);

    final now = DateTime.now();
    double todayRevenue = 0.0;
    int activeOrdersCount = 0;

    for (final order in orderState.orders) {
      if (order.status != OrderStatus.delivered && order.status != OrderStatus.cancelled) {
        activeOrdersCount++;
      }
      
      for (final payment in order.payments) {
        if (payment.paidAt.year == now.year &&
            payment.paidAt.month == now.month &&
            payment.paidAt.day == now.day) {
          todayRevenue += payment.amount;
        }
      }
    }

    final totalOrdersCount = orderState.orders.length;
    final totalCustomersCount = customerState.customers.length;

    // Formatting revenue with commas
    final formatter = RegExp(r'\B(?=(\d{3})+(?!\d))');
    final formattedRevenue = 'Rs. ${todayRevenue.toStringAsFixed(0).replaceAll(formatter, ',')}';

    final stats = [
      {'title': "Today's Revenue", 'value': formattedRevenue, 'icon': Icons.payments_rounded, 'color': AppColors.primary, 'trend': 0.0}, // Real trend requires previous day calculation, keeping 0.0 for now
      {'title': 'Total Orders', 'value': '$totalOrdersCount', 'icon': Icons.receipt_long_rounded, 'color': AppColors.success, 'trend': 0.0},
      {'title': 'Active Orders', 'value': '$activeOrdersCount', 'icon': Icons.local_laundry_service_rounded, 'color': AppColors.warning, 'trend': 0.0},
      {'title': 'Customers', 'value': '$totalCustomersCount', 'icon': Icons.people_rounded, 'color': AppColors.memberPlatinum, 'trend': 0.0},
    ];

    return SafeArea(
      child: CustomScrollView(
        slivers: [
          // Header
          SliverToBoxAdapter(
            child: DashboardAppBar(
              name: user?.name ?? 'Business Owner',
              role: 'Business Owner',
              roleColor: AppColors.roleOwner,
            ),
          ),

          // Stats grid
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
            sliver: SliverGrid(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 0.95,
              ),
              delegate: SliverChildBuilderDelegate(
                (context, i) {
                  final s = stats[i];
                  return LPStatCard(
                    title: s['title'] as String,
                    value: s['value'] as String,
                    icon: s['icon'] as IconData,
                    color: s['color'] as Color,
                    trend: s['trend'] as double,
                  ).animate().fadeIn(delay: Duration(milliseconds: i * 80 + 100)).slideY(begin: 0.3, end: 0);
                },
                childCount: stats.length,
              ),
            ),
          ),

          // Revenue chart
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 24, 16, 0),
              child: _RevenueChart().animate().fadeIn(delay: 400.ms),
            ),
          ),

          // Order pipeline
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 24, 16, 0),
              child: _OrderPipeline(
                orders: orderState.orders,
                onFilterStatus: (status) {
                  ref.read(orderListProvider.notifier).setStatusFilter(status);
                  onSeeAllOrders();
                },
              ).animate().fadeIn(delay: 500.ms),
            ),
          ),

          // Quick actions
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 24, 16, 0),
              child: _QuickActions().animate().fadeIn(delay: 600.ms),
            ),
          ),

          // Recent orders
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 24, 16, 0),
              child: _RecentOrders(
                orders: orderState.orders,
                onSeeAllOrders: onSeeAllOrders
              ).animate().fadeIn(delay: 700.ms),
            ),
          ),

          const SliverToBoxAdapter(child: SizedBox(height: 32)),
        ],
      ),
    );
  }
}

// Revenue Chart
class _RevenueChart extends StatelessWidget {
  const _RevenueChart();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final spots = [
      const FlSpot(0, 8200),
      const FlSpot(1, 12400),
      const FlSpot(2, 9800),
      const FlSpot(3, 15600),
      const FlSpot(4, 11200),
      const FlSpot(5, 18900),
      const FlSpot(6, 24560),
    ];

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDark ? AppColors.borderDark : AppColors.borderLight,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.05),
            blurRadius: 20,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Revenue Analytics',
                    style: AppTextStyles.cardTitle.copyWith(
                      color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Last 7 days',
                    style: AppTextStyles.bodySmall.copyWith(
                      color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.success.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.trending_up, color: AppColors.success, size: 14),
                    const SizedBox(width: 4),
                    Text(
                      '+24.8%',
                      style: AppTextStyles.labelSmall.copyWith(color: AppColors.success),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          SizedBox(
            height: 160,
            child: LineChart(
              LineChartData(
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: 5000,
                  getDrawingHorizontalLine: (_) => FlLine(
                    color: (isDark ? AppColors.borderDark : AppColors.borderLight),
                    strokeWidth: 1,
                  ),
                ),
                titlesData: FlTitlesData(
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (value, meta) {
                        const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
                        return Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(
                            days[value.toInt()],
                            style: AppTextStyles.bodySmall.copyWith(
                              color: isDark ? AppColors.textTertiaryDark : AppColors.textTertiaryLight,
                            ),
                          ),
                        );
                      },
                      reservedSize: 28,
                    ),
                  ),
                  leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                ),
                borderData: FlBorderData(show: false),
                lineBarsData: [
                  LineChartBarData(
                    spots: spots,
                    isCurved: true,
                    curveSmoothness: 0.4,
                    color: AppColors.primary,
                    barWidth: 3,
                    isStrokeCapRound: true,
                    dotData: const FlDotData(show: false),
                    belowBarData: BarAreaData(
                      show: true,
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          AppColors.primary.withValues(alpha: 0.25),
                          AppColors.primary.withValues(alpha: 0.0),
                        ],
                      ),
                    ),
                  ),
                ],
                minX: 0,
                maxX: 6,
                minY: 0,
                maxY: 30000,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// Order Pipeline
class _OrderPipeline extends StatelessWidget {
  final List<OrderEntity> orders;
  final Function(String) onFilterStatus;
  const _OrderPipeline({required this.orders, required this.onFilterStatus});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    int pending = 0, washing = 0, ironing = 0, packing = 0, ready = 0;
    for (var o in orders) {
      if (o.status == OrderStatus.pending) {
        pending++;
      } else if (o.status == OrderStatus.washing) {
        washing++;
      } else if (o.status == OrderStatus.ironing) {
        ironing++;
      } else if (o.status == OrderStatus.packing) {
        packing++;
      } else if (o.status == OrderStatus.ready) {
        ready++;
      }
    }

    final statuses = [
      {'label': 'Pending', 'count': pending.toString(), 'color': AppColors.statusPending, 'key': 'pending'},
      {'label': 'Washing', 'count': washing.toString(), 'color': AppColors.statusWashing, 'key': 'washing'},
      {'label': 'Ironing', 'count': ironing.toString(), 'color': AppColors.statusIroning, 'key': 'ironing'},
      {'label': 'Packing', 'count': packing.toString(), 'color': AppColors.statusPacking, 'key': 'packing'},
      {'label': 'Ready', 'count': ready.toString(), 'color': AppColors.statusReady, 'key': 'ready'},
    ];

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
          Text(
            'Order Pipeline',
            style: AppTextStyles.cardTitle.copyWith(
              color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: statuses.map((s) {
              final color = s['color'] as Color;
              return Expanded(
                child: GestureDetector(
                  onTap: () => onFilterStatus(s['key'] as String),
                  behavior: HitTestBehavior.opaque,
                  child: Column(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: color.withValues(alpha: 0.3)),
                        ),
                        child: Center(
                          child: Text(
                            s['count'] as String,
                            style: AppTextStyles.titleMedium.copyWith(color: color),
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        s['label'] as String,
                        style: AppTextStyles.bodySmall.copyWith(
                          color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

// Quick Actions
class _QuickActions extends StatelessWidget {
  const _QuickActions();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final actions = [
      {'label': 'New Order', 'icon': Icons.add_circle_rounded, 'color': AppColors.primary, 'route': '/orders/new'},
      {'label': 'Employees', 'icon': Icons.badge_rounded, 'color': AppColors.roleManager, 'route': '/employees'},
      {'label': 'Branches', 'icon': Icons.storefront_rounded, 'color': AppColors.roleOwner, 'route': '/branches'},
      {'label': 'POS Billing', 'icon': Icons.point_of_sale_rounded, 'color': AppColors.accent, 'route': '/pos'},
      {'label': 'Reports', 'icon': Icons.analytics_rounded, 'color': AppColors.memberPlatinum, 'route': '/finance'},
      {'label': 'Inventory', 'icon': Icons.inventory_rounded, 'color': AppColors.error, 'route': '/inventory'},
      {'label': 'AI Insights', 'icon': Icons.auto_awesome_rounded, 'color': AppColors.memberGold, 'route': '/ai-insights'},
      {'label': 'Settings', 'icon': Icons.settings_rounded, 'color': AppColors.success, 'route': '/settings'},
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Quick Actions',
          style: AppTextStyles.cardTitle.copyWith(
            color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
          ),
        ),
        const SizedBox(height: 12),
        GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: 3,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 1.1,
          children: actions.map((a) {
            final color = a['color'] as Color;
            return GestureDetector(
              onTap: () => context.push(a['route'] as String),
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
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(a['icon'] as IconData, color: color, size: 22),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      a['label'] as String,
                      style: AppTextStyles.bodySmall.copyWith(
                        color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                        fontWeight: FontWeight.w600,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }
}

// Recent Orders
class _RecentOrders extends ConsumerWidget {
  final List<OrderEntity> orders;
  final VoidCallback onSeeAllOrders;
  const _RecentOrders({required this.orders, required this.onSeeAllOrders});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final customerState = ref.watch(customerProvider);
    
    // Sort by latest and take top 5
    final recentOrders = List<OrderEntity>.from(orders)
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final displayOrders = recentOrders.take(5).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Recent Orders',
              style: AppTextStyles.cardTitle.copyWith(
                color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
              ),
            ),
            TextButton(
              onPressed: onSeeAllOrders,
              child: const Text('See All'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (displayOrders.isEmpty)
          Center(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Text(
                'No orders found',
                style: AppTextStyles.bodyMedium.copyWith(
                  color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                ),
              ),
            ),
          )
        else
          ...displayOrders.asMap().entries.map((entry) {
            final o = entry.value;
            final customerMatches = customerState.customers.where((c) => c.id == o.customerId).toList();
            final customer = customerMatches.isNotEmpty ? customerMatches.first : null;
            return Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: isDark ? AppColors.borderDark : AppColors.borderLight,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.local_laundry_service_rounded,
                    color: AppColors.primary,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              customer?.name ?? 'Unknown Customer',
                              style: AppTextStyles.titleSmall.copyWith(
                                color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                              ),
                            ),
                          ),
                          Text(
                            'Rs. ${o.totalAmount.toStringAsFixed(0)}',
                            style: AppTextStyles.titleSmall.copyWith(
                              color: AppColors.primary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Text(
                            o.orderNumber,
                            style: AppTextStyles.orderNumber.copyWith(
                              color: isDark ? AppColors.textTertiaryDark : AppColors.textTertiaryLight,
                            ),
                          ),
                          const Spacer(),
                          LPOrderStatusBadge(status: o.status.name),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ).animate().fadeIn(delay: Duration(milliseconds: entry.key * 80)).slideX(begin: 0.1, end: 0);
        }),
      ],
    );
  }
}
