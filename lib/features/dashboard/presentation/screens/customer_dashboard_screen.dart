import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../customers/domain/entities/customer_entity.dart';
import '../../../customers/presentation/providers/customer_portal_provider.dart';
import '../../../orders/domain/entities/order_entity.dart';

/// Customer ka home — jo cheez sab se zyada dekhi jati hai wo sab se upar:
/// chalta hua order aur us ka status.
class CustomerDashboardScreen extends ConsumerWidget {
  const CustomerDashboardScreen({super.key});

  static final _dateFmt = DateFormat('d MMM');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final user = ref.watch(currentUserProvider);
    final profileAsync = ref.watch(myCustomerProfileProvider);
    final ordersAsync = ref.watch(myOrdersProvider);
    final active = ref.watch(myActiveOrdersProvider);
    final past = ref.watch(myPastOrdersProvider);

    return Scaffold(
      backgroundColor: isDark ? AppColors.bgDark : AppColors.bgLight,
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(myCustomerProfileProvider);
          await ref.read(myOrdersProvider.notifier).fetch();
        },
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: _header(context, ref, user?.name ?? 'Customer',
                  profileAsync.valueOrNull, isDark),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  if (ordersAsync.isLoading && active.isEmpty && past.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 40),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else ...[
                    if (active.isNotEmpty) ...[
                      _sectionTitle('Chal raha hai', isDark),
                      const SizedBox(height: 10),
                      ...active.take(3).map((o) =>
                          _activeOrderCard(context, o, isDark)),
                      const SizedBox(height: 24),
                    ] else ...[
                      _noActiveOrder(context, isDark),
                      const SizedBox(height: 24),
                    ],

                    _quickActions(context, isDark),
                    const SizedBox(height: 24),

                    if (profileAsync.valueOrNull != null &&
                        profileAsync.value!.outstandingBalance > 0) ...[
                      _duesCard(profileAsync.value!, isDark),
                      const SizedBox(height: 24),
                    ],

                    if (past.isNotEmpty) ...[
                      Row(
                        children: [
                          Expanded(child: _sectionTitle('Pichhle orders', isDark)),
                          TextButton(
                            onPressed: () => context.push('/customer/orders'),
                            child: const Text('Sab dekhein'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      ...past.take(4).map((o) =>
                          _pastOrderTile(context, o, isDark)),
                    ],

                    if (ordersAsync.hasError)
                      _errorBox('${ordersAsync.error}', isDark),
                  ],
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Header ────────────────────────────────────────────────────────────────
  Widget _header(BuildContext context, WidgetRef ref, String name,
      CustomerEntity? profile, bool isDark) {
    final tier = profile?.membershipTier ?? MembershipTier.silver;
    final tierColor = switch (tier) {
      MembershipTier.platinum => AppColors.memberPlatinum,
      MembershipTier.gold => AppColors.memberGold,
      MembershipTier.silver => AppColors.textSecondaryLight,
    };

    return Container(
      padding: EdgeInsets.fromLTRB(
          20, MediaQuery.of(context).padding.top + 20, 20, 26),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.primary, AppColors.primaryDark],
        ),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Assalam-o-Alaikum',
                        style: AppTextStyles.bodySmall.copyWith(
                            color: Colors.white.withValues(alpha: 0.8))),
                    Text(name,
                        style: AppTextStyles.headlineSmall
                            .copyWith(color: Colors.white)),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.notifications_rounded,
                    color: Colors.white),
                onPressed: () => context.push('/notifications'),
              ),
              IconButton(
                icon: const Icon(Icons.person_rounded, color: Colors.white),
                onPressed: () => context.push('/profile'),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                Icon(Icons.workspace_premium_rounded,
                    color: tierColor == AppColors.textSecondaryLight
                        ? Colors.white
                        : tierColor,
                    size: 22),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${tier.label} member',
                          style: AppTextStyles.labelMedium
                              .copyWith(color: Colors.white)),
                      Text('${profile?.totalOrders ?? 0} orders so far',
                          style: AppTextStyles.bodySmall.copyWith(
                              color: Colors.white.withValues(alpha: 0.8))),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text('${profile?.loyaltyPoints ?? 0}',
                        style: AppTextStyles.titleMedium
                            .copyWith(color: Colors.white)),
                    Text('points',
                        style: AppTextStyles.bodySmall.copyWith(
                            color: Colors.white.withValues(alpha: 0.8))),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(String text, bool isDark) => Text(
        text,
        style: AppTextStyles.titleMedium.copyWith(
          color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
        ),
      );

  // ── Active order ──────────────────────────────────────────────────────────
  Widget _activeOrderCard(
      BuildContext context, OrderEntity order, bool isDark) {
    final progress = _progressFor(order.status);

    return GestureDetector(
      onTap: () => context.push('/customer/track/${order.id}'),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.primary.withValues(alpha: 0.35)),
        ),
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(11),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.local_laundry_service_rounded,
                      color: AppColors.primary, size: 20),
                ),
                const SizedBox(width: 14),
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
                        '${order.totalItems} items'
                        '${order.deliveryDate != null ? ' · ${_dateFmt.format(order.deliveryDate!)} tak' : ''}',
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
                    color: AppColors.primary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(order.status.label,
                      style: AppTextStyles.labelSmall
                          .copyWith(color: AppColors.primary)),
                ),
              ],
            ),
            const SizedBox(height: 14),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 6,
                backgroundColor: AppColors.primary.withValues(alpha: 0.12),
                valueColor:
                    const AlwaysStoppedAnimation(AppColors.primary),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Icon(Icons.touch_app_rounded,
                    size: 13,
                    color: isDark
                        ? AppColors.textTertiaryDark
                        : AppColors.textTertiaryLight),
                const SizedBox(width: 6),
                Text('Live tracking dekhne ke liye tap karein',
                    style: AppTextStyles.bodySmall.copyWith(
                      fontSize: 11,
                      color: isDark
                          ? AppColors.textTertiaryDark
                          : AppColors.textTertiaryLight,
                    )),
                const Spacer(),
                Text('Rs. ${order.totalAmount.toStringAsFixed(0)}',
                    style: AppTextStyles.labelMedium.copyWith(
                      color: isDark
                          ? AppColors.textPrimaryDark
                          : AppColors.textPrimaryLight,
                    )),
              ],
            ),
          ],
        ),
      ),
    ).animate().fadeIn(duration: 250.ms).slideY(begin: 0.05, end: 0);
  }

  double _progressFor(OrderStatus status) {
    const flow = [
      OrderStatus.pending,
      OrderStatus.washing,
      OrderStatus.drying,
      OrderStatus.ironing,
      OrderStatus.packing,
      OrderStatus.ready,
      OrderStatus.outForDelivery,
      OrderStatus.delivered,
    ];
    final i = flow.indexOf(status);
    if (i < 0) return 0;
    return (i + 1) / flow.length;
  }

  Widget _noActiveOrder(BuildContext context, bool isDark) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 30, horizontal: 20),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
            color: isDark ? AppColors.borderDark : AppColors.borderLight),
      ),
      child: Column(
        children: [
          Icon(Icons.local_laundry_service_outlined,
              size: 44, color: AppColors.primary.withValues(alpha: 0.4)),
          const SizedBox(height: 12),
          Text('Abhi koi order nahi chal raha',
              style: AppTextStyles.titleSmall.copyWith(
                color: isDark
                    ? AppColors.textPrimaryDark
                    : AppColors.textPrimaryLight,
              )),
          const SizedBox(height: 6),
          Text('Nayi laundry bhejne ke liye neeche se order karein.',
              textAlign: TextAlign.center,
              style: AppTextStyles.bodySmall.copyWith(
                color: isDark
                    ? AppColors.textSecondaryDark
                    : AppColors.textSecondaryLight,
              )),
        ],
      ),
    );
  }

  // ── Quick actions ─────────────────────────────────────────────────────────
  Widget _quickActions(BuildContext context, bool isDark) {
    final actions = [
      (
        'Naya Order',
        Icons.add_shopping_cart_rounded,
        AppColors.primary,
        '/nearby-branches',
      ),
      (
        'Pickup Book',
        Icons.local_shipping_rounded,
        AppColors.accent,
        '/customer/pickup',
      ),
      (
        'Mere Orders',
        Icons.receipt_long_rounded,
        AppColors.success,
        '/customer/orders',
      ),
      (
        'Payments',
        Icons.payments_rounded,
        AppColors.memberGold,
        '/customer/payments',
      ),
    ];

    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 2,
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      childAspectRatio: 2.1,
      children: actions.map((a) {
        return GestureDetector(
          onTap: () => context.push(a.$4),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                  color: isDark ? AppColors.borderDark : AppColors.borderLight),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(
                    color: a.$3.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(a.$2, color: a.$3, size: 18),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(a.$1,
                      style: AppTextStyles.labelMedium.copyWith(
                        color: isDark
                            ? AppColors.textPrimaryDark
                            : AppColors.textPrimaryLight,
                      )),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  // ── Dues ──────────────────────────────────────────────────────────────────
  Widget _duesCard(CustomerEntity profile, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.warning.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.warning.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          const Icon(Icons.account_balance_wallet_rounded,
              color: AppColors.warning),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Baqi raqam',
                    style: AppTextStyles.labelMedium
                        .copyWith(color: AppColors.warning)),
                Text('Pichhle orders ka hisab',
                    style: AppTextStyles.bodySmall.copyWith(
                      color: isDark
                          ? AppColors.textSecondaryDark
                          : AppColors.textSecondaryLight,
                    )),
              ],
            ),
          ),
          Text('Rs. ${profile.outstandingBalance.toStringAsFixed(0)}',
              style: AppTextStyles.titleSmall
                  .copyWith(color: AppColors.warning)),
        ],
      ),
    );
  }

  // ── Past orders ───────────────────────────────────────────────────────────
  Widget _pastOrderTile(BuildContext context, OrderEntity order, bool isDark) {
    final cancelled = order.status == OrderStatus.cancelled;
    final color = cancelled ? AppColors.error : AppColors.success;

    return GestureDetector(
      onTap: () => context.push('/customer/track/${order.id}'),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
              color: isDark ? AppColors.borderDark : AppColors.borderLight),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                  cancelled
                      ? Icons.cancel_outlined
                      : Icons.check_circle_outline_rounded,
                  color: color,
                  size: 18),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(order.orderNumber,
                      style: AppTextStyles.labelMedium.copyWith(
                        color: isDark
                            ? AppColors.textPrimaryDark
                            : AppColors.textPrimaryLight,
                      )),
                  Text(
                    '${_dateFmt.format(order.createdAt)} · ${order.totalItems} items'
                    '${order.customerRating != null ? ' · ${order.customerRating}★' : ''}',
                    style: AppTextStyles.bodySmall.copyWith(
                      color: isDark
                          ? AppColors.textSecondaryDark
                          : AppColors.textSecondaryLight,
                    ),
                  ),
                ],
              ),
            ),
            Text('Rs. ${order.totalAmount.toStringAsFixed(0)}',
                style: AppTextStyles.labelMedium.copyWith(
                  color: isDark
                      ? AppColors.textPrimaryDark
                      : AppColors.textPrimaryLight,
                )),
          ],
        ),
      ),
    );
  }

  Widget _errorBox(String message, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.error.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          const Icon(Icons.cloud_off_rounded, color: AppColors.error, size: 28),
          const SizedBox(height: 8),
          Text('Orders load nahi huye',
              style: AppTextStyles.titleSmall.copyWith(color: AppColors.error)),
          const SizedBox(height: 4),
          Text(message,
              textAlign: TextAlign.center,
              style: AppTextStyles.bodySmall.copyWith(
                color: isDark
                    ? AppColors.textSecondaryDark
                    : AppColors.textSecondaryLight,
              )),
        ],
      ),
    );
  }
}
