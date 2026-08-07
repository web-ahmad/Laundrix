import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../orders/domain/entities/order_entity.dart';
import '../providers/customer_portal_provider.dart';

/// Customer ke saare orders — chalte huye aur mukammal, alag tabs mein.
class MyOrdersScreen extends ConsumerStatefulWidget {
  const MyOrdersScreen({super.key});

  @override
  ConsumerState<MyOrdersScreen> createState() => _MyOrdersScreenState();
}

class _MyOrdersScreenState extends ConsumerState<MyOrdersScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(length: 2, vsync: this);

  static final _dateFmt = DateFormat('d MMM yyyy');

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final ordersAsync = ref.watch(myOrdersProvider);
    final active = ref.watch(myActiveOrdersProvider);
    final past = ref.watch(myPastOrdersProvider);

    return Scaffold(
      backgroundColor: isDark ? AppColors.bgDark : AppColors.bgLight,
      appBar: AppBar(
        title: const Text('Mere Orders'),
        bottom: TabBar(
          controller: _tabs,
          tabs: [
            Tab(text: 'Chal rahe (${active.length})'),
            Tab(text: 'Mukammal (${past.length})'),
          ],
        ),
      ),
      body: ordersAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Text('Orders load nahi huye\n$e',
                textAlign: TextAlign.center, style: AppTextStyles.bodySmall),
          ),
        ),
        data: (_) => TabBarView(
          controller: _tabs,
          children: [
            _list(active, isDark, empty: 'Abhi koi order nahi chal raha'),
            _list(past, isDark, empty: 'Abhi tak koi order mukammal nahi hua'),
          ],
        ),
      ),
    );
  }

  Widget _list(List<OrderEntity> orders, bool isDark,
      {required String empty}) {
    if (orders.isEmpty) {
      return RefreshIndicator(
        onRefresh: () => ref.read(myOrdersProvider.notifier).fetch(),
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 90),
          children: [
            Icon(Icons.receipt_long_outlined,
                size: 52, color: AppColors.primary.withValues(alpha: 0.4)),
            const SizedBox(height: 14),
            Text(empty,
                textAlign: TextAlign.center,
                style: AppTextStyles.titleSmall.copyWith(
                  color: isDark
                      ? AppColors.textPrimaryDark
                      : AppColors.textPrimaryLight,
                )),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => ref.read(myOrdersProvider.notifier).fetch(),
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        itemCount: orders.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (context, i) => _card(orders[i], isDark),
      ),
    );
  }

  Widget _card(OrderEntity order, bool isDark) {
    final cancelled = order.status == OrderStatus.cancelled;
    final delivered = order.status == OrderStatus.delivered;
    final color = cancelled
        ? AppColors.error
        : (delivered ? AppColors.success : AppColors.primary);

    return GestureDetector(
      onTap: () => context.push('/customer/track/${order.id}'),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
              color: isDark ? AppColors.borderDark : AppColors.borderLight),
        ),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(order.orderNumber,
                          style: AppTextStyles.cardTitle.copyWith(
                            color: isDark
                                ? AppColors.textPrimaryDark
                                : AppColors.textPrimaryLight,
                          )),
                      Text(
                        '${_dateFmt.format(order.createdAt)} · ${order.totalItems} items'
                        '${order.isOnlineOrder ? ' · Online' : ''}',
                        style: AppTextStyles.bodySmall.copyWith(
                          color: isDark
                              ? AppColors.textSecondaryDark
                              : AppColors.textSecondaryLight,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(order.status.label,
                      style:
                          AppTextStyles.labelSmall.copyWith(color: color)),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Text('Rs. ${order.totalAmount.toStringAsFixed(0)}',
                    style: AppTextStyles.labelMedium.copyWith(
                      color: isDark
                          ? AppColors.textPrimaryDark
                          : AppColors.textPrimaryLight,
                    )),
                if (order.outstandingAmount > 0) ...[
                  const SizedBox(width: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppColors.warning.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                        'Rs. ${order.outstandingAmount.toStringAsFixed(0)} due',
                        style: AppTextStyles.labelSmall
                            .copyWith(color: AppColors.warning)),
                  ),
                ],
                const Spacer(),
                if (order.customerRating != null)
                  Row(
                    children: [
                      const Icon(Icons.star_rounded,
                          size: 15, color: AppColors.memberGold),
                      const SizedBox(width: 3),
                      Text('${order.customerRating}',
                          style: AppTextStyles.labelSmall
                              .copyWith(color: AppColors.memberGold)),
                    ],
                  )
                else if (delivered)
                  TextButton(
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                    ),
                    onPressed: () => context.push('/order/${order.id}/rate'),
                    child: const Text('Rate'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
