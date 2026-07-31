// lib/features/pos/presentation/screens/pos_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../shared/widgets/lp_button.dart';
import '../../../../shared/widgets/lp_order_status_badge.dart';
import '../../../orders/domain/entities/order_entity.dart';
import '../../../orders/presentation/providers/order_provider.dart';
import '../../../../shared/services/connectivity_provider.dart';
import '../../../../shared/widgets/offline_banner.dart';
import 'scanner_screen.dart';

class PosScreen extends ConsumerStatefulWidget {
  const PosScreen({super.key});

  @override
  ConsumerState<PosScreen> createState() => _PosScreenState();
}

class _PosScreenState extends ConsumerState<PosScreen> {
  final _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  /// Barcode/QR scan kar ke seedha us order ki detail kholta hai.
  Future<void> _scanAndOpenOrder() async {
    final code = await ScannerScreen.open(
      context,
      title: 'Scan Order',
      subtitle: 'Order tag ka barcode ya QR camera ke saamne rakhein',
    );

    if (code == null || !mounted) return;

    final order = await ref.read(orderListProvider.notifier).findByCode(code);

    if (!mounted) return;

    if (order == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Is code ka koi order nahi mila: $code'),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          margin: const EdgeInsets.all(16),
        ),
      );
      return;
    }

    context.push('/order/${order.id}');
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(orderListProvider);
    final isOnline = ref.watch(connectivityProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final orders = state.filtered;

    return Scaffold(
      body: Column(
        children: [
          if (!isOnline) const OfflineBanner(),
          Expanded(
            child: CustomScrollView(
              slivers: [
                // Header
          SliverAppBar(
            expandedHeight: 150,
            pinned: true,
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [AppColors.primary, AppColors.primaryDark],
                  ),
                ),
                child: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            GestureDetector(
                              onTap: () => context.pop(),
                              child: Container(
                                width: 36,
                                height: 36,
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.2),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Icon(Icons.arrow_back_ios_new_rounded,
                                    color: Colors.white, size: 16),
                              ),
                            ),
                            const Spacer(),
                            GestureDetector(
                              onTap: () => context.push('/orders/new'),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 14, vertical: 8),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(12),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(alpha: 0.1),
                                      blurRadius: 10,
                                      offset: const Offset(0, 4),
                                    ),
                                  ],
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(Icons.add_shopping_cart_rounded,
                                        color: AppColors.primary, size: 16),
                                    const SizedBox(width: 6),
                                    Text('New Order',
                                        style: AppTextStyles.labelMedium
                                            .copyWith(color: AppColors.primary)),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text('POS Terminal',
                            style: AppTextStyles.headlineMedium
                                .copyWith(color: Colors.white)),
                        Text('${state.orders.length} active orders today',
                            style: AppTextStyles.bodyMedium.copyWith(
                                color: Colors.white.withValues(alpha: 0.8))),
                      ],
                    ),
                  ),
                ),
              ),
              title: const Text('POS Terminal'),
              titlePadding: const EdgeInsets.all(16),
            ),
          ),

          // Search & Filter
          SliverPersistentHeader(
            pinned: true,
            delegate: _PosSearchDelegate(
              isDark: isDark,
              controller: _searchCtrl,
              onSearchChanged: (q) =>
                  ref.read(orderListProvider.notifier).setSearch(q),
              currentFilter: state.statusFilter,
              onFilterChanged: (f) =>
                  ref.read(orderListProvider.notifier).setStatusFilter(f),
            ),
          ),

          // Quick actions
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: Row(
                children: [
                  _QuickActionCard(
                    title: 'Add Customer',
                    icon: Icons.person_add_rounded,
                    color: AppColors.success,
                    isDark: isDark,
                    onTap: () => context.push('/customers/add'),
                  ),
                  const SizedBox(width: 12),
                  _QuickActionCard(
                    title: 'Scan QR/Barcode',
                    icon: Icons.qr_code_scanner_rounded,
                    color: AppColors.accent,
                    isDark: isDark,
                    onTap: _scanAndOpenOrder,
                  ),
                ],
              ),
            ),
          ),

          // Order list
          if (orders.isEmpty)
            SliverFillRemaining(
              child: _EmptyState(isDark: isDark),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, i) => _OrderTile(
                    order: orders[i],
                    index: i,
                    isDark: isDark,
                  ),
                  childCount: orders.length,
                ),
              ),
            ),
        ], // ends slivers
      ), // ends CustomScrollView
    ), // ends Expanded
    ], // ends Column children
    ), // ends Column
    ); // ends Scaffold
  }

}

class _PosSearchDelegate extends SliverPersistentHeaderDelegate {
  final bool isDark;
  final TextEditingController controller;
  final ValueChanged<String> onSearchChanged;
  final String? currentFilter;
  final ValueChanged<String?> onFilterChanged;

  const _PosSearchDelegate({
    required this.isDark,
    required this.controller,
    required this.onSearchChanged,
    required this.currentFilter,
    required this.onFilterChanged,
  });

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    return Container(
      color: isDark ? AppColors.bgDark : AppColors.bgLight,
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: controller,
              onChanged: onSearchChanged,
              style: AppTextStyles.bodyMedium.copyWith(
                color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
              ),
              decoration: InputDecoration(
                hintText: 'Search order #, customer...',
                hintStyle: AppTextStyles.bodyMedium.copyWith(
                  color: isDark ? AppColors.textTertiaryDark : AppColors.textTertiaryLight,
                ),
                prefixIcon: Icon(Icons.search_rounded,
                    color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                    size: 20),
                suffixIcon: controller.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear_rounded, size: 18),
                        onPressed: () {
                          controller.clear();
                          onSearchChanged('');
                        },
                      )
                    : null,
                filled: true,
                fillColor: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(
                    color: isDark ? AppColors.borderDark : AppColors.borderLight,
                  ),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
                ),
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 0),
              ),
            ),
          ),
          const SizedBox(width: 10),
          // Filter button
          GestureDetector(
            onTap: () => _showFilterSheet(context),
            child: Container(
              height: 48,
              width: 48,
              decoration: BoxDecoration(
                color: currentFilter != null
                    ? AppColors.primary
                    : (isDark ? AppColors.surfaceDark : AppColors.surfaceLight),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: currentFilter != null
                      ? AppColors.primary
                      : (isDark ? AppColors.borderDark : AppColors.borderLight),
                ),
              ),
              child: Icon(
                Icons.filter_list_rounded,
                color: currentFilter != null
                    ? Colors.white
                    : (isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight),
                size: 22,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showFilterSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Filter Orders by Status', style: AppTextStyles.titleLarge),
            const SizedBox(height: 20),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: OrderStatus.values.map((s) {
                final isSelected = currentFilter == s.key;
                return GestureDetector(
                  onTap: () {
                    onFilterChanged(s.key);
                    Navigator.pop(ctx);
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    decoration: BoxDecoration(
                      color: isSelected ? AppColors.primary : Colors.transparent,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: isSelected ? AppColors.primary : (isDark ? AppColors.borderDark : AppColors.borderLight),
                      ),
                    ),
                    child: Text(
                      s.label,
                      style: AppTextStyles.labelMedium.copyWith(
                        color: isSelected ? Colors.white : (isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 24),
            LPButton(
              label: 'Clear Filters',
              prefixIcon: Icons.clear_all_rounded,
              onPressed: () {
                onFilterChanged(null);
                Navigator.pop(ctx);
              },
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  @override
  double get maxExtent => 68;
  @override
  double get minExtent => 68;
  @override
  bool shouldRebuild(covariant _PosSearchDelegate old) =>
      old.isDark != isDark ||
      old.controller != controller ||
      old.currentFilter != currentFilter;
}

class _QuickActionCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color color;
  final bool isDark;
  final VoidCallback onTap;

  const _QuickActionCard({
    required this.title,
    required this.icon,
    required this.color,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: color.withValues(alpha: 0.3)),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: Colors.white, size: 18),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  style: AppTextStyles.labelMedium.copyWith(color: color),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OrderTile extends StatelessWidget {
  final OrderEntity order;
  final int index;
  final bool isDark;

  const _OrderTile({
    required this.order,
    required this.index,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => context.push('/orders/${order.id}'),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isDark ? AppColors.borderDark : AppColors.borderLight,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            order.orderNumber,
                            style: AppTextStyles.orderNumber.copyWith(
                              color: isDark
                                  ? AppColors.textPrimaryDark
                                  : AppColors.textPrimaryLight,
                            ),
                          ),
                          if (order.priority == OrderPriority.urgent) ...[
                            const SizedBox(width: 8),
                            const Icon(Icons.emergency_rounded,
                                color: AppColors.error, size: 14),
                          ] else if (order.priority == OrderPriority.express) ...[
                            const SizedBox(width: 8),
                            const Icon(Icons.flash_on_rounded,
                                color: AppColors.warning, size: 14),
                          ],
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${order.customerName ?? 'Guest'} • ${order.totalItems} items',
                        style: AppTextStyles.bodySmall.copyWith(
                          color: isDark
                              ? AppColors.textSecondaryDark
                              : AppColors.textSecondaryLight,
                        ),
                      ),
                    ],
                  ),
                ),
                LPOrderStatusBadge(status: order.status.key),
              ],
            ),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Divider(height: 1),
            ),
            Row(
              children: [
                Icon(Icons.calendar_today_rounded,
                    size: 14,
                    color: isDark
                        ? AppColors.textTertiaryDark
                        : AppColors.textTertiaryLight),
                const SizedBox(width: 6),
                Text(
                  order.deliveryDate == null
                      ? 'N/A'
                      : DateFormat('d MMM').format(order.deliveryDate!),
                  style: AppTextStyles.labelSmall.copyWith(
                    color: isDark
                        ? AppColors.textSecondaryDark
                        : AppColors.textSecondaryLight,
                  ),
                ),
                const Spacer(),
                Text(
                  'Rs. ${order.totalAmount.toStringAsFixed(0)}',
                  style: AppTextStyles.titleSmall.copyWith(
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ).animate().fadeIn(delay: Duration(milliseconds: 50 * index + 100)).slideX(begin: 0.08, end: 0);
  }
}

class _EmptyState extends StatelessWidget {
  final bool isDark;

  const _EmptyState({required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(24),
            ),
            child: const Icon(Icons.receipt_long_rounded,
                color: AppColors.primary, size: 40),
          )
              .animate(onPlay: (c) => c.repeat(reverse: true))
              .scale(duration: 1500.ms, begin: const Offset(1, 1), end: const Offset(1.05, 1.05)),
          const SizedBox(height: 20),
          Text('No orders found',
              style: AppTextStyles.headlineSmall.copyWith(
                color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
              )),
          const SizedBox(height: 8),
          Text('Try adjusting your search or filter',
              style: AppTextStyles.bodyMedium.copyWith(
                color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
              )),
          const SizedBox(height: 24),
          LPButton(
            label: 'New Order',
            prefixIcon: Icons.add_rounded,
            onPressed: () => context.push('/orders/new'),
          ),
        ],
      ),
    );
  }
}
