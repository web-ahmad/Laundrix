// lib/features/customers/presentation/screens/customer_list_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../shared/widgets/lp_button.dart';
import '../../domain/entities/customer_entity.dart';
import '../providers/customer_provider.dart';

class CustomerListScreen extends ConsumerStatefulWidget {
  const CustomerListScreen({super.key});

  @override
  ConsumerState<CustomerListScreen> createState() => _CustomerListScreenState();
}

class _CustomerListScreenState extends ConsumerState<CustomerListScreen> {
  final _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(customerProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final customers = state.filtered;

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          // App bar
          SliverAppBar(
            expandedHeight: 140,
            pinned: true,
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [AppColors.success, Color(0xFF059669)],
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
                              onTap: () => context.push('/customers/add'),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 14, vertical: 8),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.2),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(Icons.person_add_rounded,
                                        color: Colors.white, size: 16),
                                    const SizedBox(width: 6),
                                    Text('Add',
                                        style: AppTextStyles.labelMedium
                                            .copyWith(color: Colors.white)),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text('Customers',
                            style: AppTextStyles.headlineMedium
                                .copyWith(color: Colors.white)),
                        Text('${state.customers.length} registered customers',
                            style: AppTextStyles.bodyMedium.copyWith(
                                color: Colors.white.withValues(alpha: 0.8))),
                      ],
                    ),
                  ),
                ),
              ),
              title: const Text('Customers'),
              titlePadding: const EdgeInsets.all(16),
            ),
          ),

          // Search bar
          SliverPersistentHeader(
            pinned: true,
            delegate: _SearchBarDelegate(
              isDark: isDark,
              controller: _searchCtrl,
              onChanged: (q) => ref.read(customerProvider.notifier).setSearch(q),
            ),
          ),

          // Stats row
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: _CustomerStats(customers: state.customers),
            ),
          ),

          // Customer list
          if (customers.isEmpty)
            SliverFillRemaining(
              child: _EmptyState(isDark: isDark),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, i) => _CustomerTile(
                    customer: customers[i],
                    index: i,
                    isDark: isDark,
                  ),
                  childCount: customers.length,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _SearchBarDelegate extends SliverPersistentHeaderDelegate {
  final bool isDark;
  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  const _SearchBarDelegate({
    required this.isDark,
    required this.controller,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    return Container(
      color: isDark ? AppColors.bgDark : AppColors.bgLight,
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
      child: TextField(
        controller: controller,
        onChanged: onChanged,
        style: AppTextStyles.bodyMedium.copyWith(
          color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
        ),
        decoration: InputDecoration(
          hintText: 'Search by name, phone or email...',
          hintStyle: AppTextStyles.bodyMedium.copyWith(
            color: isDark ? AppColors.textTertiaryDark : AppColors.textTertiaryLight,
          ),
          prefixIcon: Icon(Icons.search_rounded,
              color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight),
          suffixIcon: controller.text.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.clear_rounded, size: 18),
                  onPressed: () {
                    controller.clear();
                    onChanged('');
                  },
                )
              : null,
          filled: true,
          fillColor: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(
              color: isDark ? AppColors.borderDark : AppColors.borderLight,
            ),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: AppColors.success, width: 1.5),
          ),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        ),
      ),
    );
  }

  @override
  double get maxExtent => 62;
  @override
  double get minExtent => 62;
  @override
  bool shouldRebuild(covariant _SearchBarDelegate old) =>
      old.isDark != isDark || old.controller != controller;
}

class _CustomerStats extends StatelessWidget {
  final List<CustomerEntity> customers;

  const _CustomerStats({required this.customers});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final silver = customers.where((c) => c.membershipTier == MembershipTier.silver).length;
    final gold = customers.where((c) => c.membershipTier == MembershipTier.gold).length;
    final platinum = customers.where((c) => c.membershipTier == MembershipTier.platinum).length;

    return Row(
      children: [
        _statChip('Silver', '$silver', AppColors.memberSilver, isDark),
        const SizedBox(width: 8),
        _statChip('Gold', '$gold', AppColors.memberGold, isDark),
        const SizedBox(width: 8),
        _statChip('Platinum', '$platinum', AppColors.memberPlatinum, isDark),
      ],
    ).animate().fadeIn(delay: 200.ms);
  }

  Widget _statChip(String label, String count, Color color, bool isDark) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: color.withValues(alpha: 0.3)),
        ),
        child: Column(
          children: [
            Text(count, style: AppTextStyles.titleLarge.copyWith(color: color)),
            Text(label, style: AppTextStyles.bodySmall.copyWith(
              color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
            )),
          ],
        ),
      ),
    );
  }
}

class _CustomerTile extends ConsumerWidget {
  final CustomerEntity customer;
  final int index;
  final bool isDark;

  const _CustomerTile({
    required this.customer,
    required this.index,
    required this.isDark,
  });

  Color get _tierColor {
    switch (customer.membershipTier) {
      case MembershipTier.gold:
        return AppColors.memberGold;
      case MembershipTier.platinum:
        return AppColors.memberPlatinum;
      default:
        return AppColors.memberSilver;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Slidable(
        endActionPane: ActionPane(
          motion: const DrawerMotion(),
          children: [
            SlidableAction(
              onPressed: (_) => context.push('/customers/${customer.id}'),
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              icon: Icons.visibility_rounded,
              label: 'View',
              borderRadius:
                  const BorderRadius.horizontal(left: Radius.circular(14)),
            ),
            SlidableAction(
              onPressed: (_) async {
                final confirm = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('Delete Customer'),
                    content: Text(
                        'Delete "${customer.name}"? This cannot be undone.'),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(ctx, false),
                        child: const Text('Cancel'),
                      ),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.error),
                        onPressed: () => Navigator.pop(ctx, true),
                        child: const Text('Delete',
                            style: TextStyle(color: Colors.white)),
                      ),
                    ],
                  ),
                );
                if (confirm == true) {
                  ref.read(customerProvider.notifier).deleteCustomer(customer.id);
                }
              },
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
              icon: Icons.delete_outline_rounded,
              label: 'Delete',
              borderRadius:
                  const BorderRadius.horizontal(right: Radius.circular(14)),
            ),
          ],
        ),
        child: GestureDetector(
          onTap: () => context.push('/customers/${customer.id}'),
          child: Container(
            padding: const EdgeInsets.all(14),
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
            child: Row(
              children: [
                // Avatar
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [_tierColor, _tierColor.withValues(alpha: 0.7)],
                    ),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Center(
                    child: Text(
                      customer.name[0].toUpperCase(),
                      style: AppTextStyles.titleLarge.copyWith(
                          color: Colors.white, fontWeight: FontWeight.w800),
                    ),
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
                              customer.name,
                              style: AppTextStyles.titleSmall.copyWith(
                                color: isDark
                                    ? AppColors.textPrimaryDark
                                    : AppColors.textPrimaryLight,
                              ),
                            ),
                          ),
                          // Membership badge
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: _tierColor.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(6),
                              border:
                                  Border.all(color: _tierColor.withValues(alpha: 0.3)),
                            ),
                            child: Text(
                              customer.membershipTier.label,
                              style: AppTextStyles.badge.copyWith(
                                  color: _tierColor),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(Icons.phone_outlined,
                              size: 12,
                              color: isDark
                                  ? AppColors.textTertiaryDark
                                  : AppColors.textTertiaryLight),
                          const SizedBox(width: 4),
                          Text(
                            customer.phone ?? '—',
                            style: AppTextStyles.bodySmall.copyWith(
                              color: isDark
                                  ? AppColors.textSecondaryDark
                                  : AppColors.textSecondaryLight,
                            ),
                          ),
                          const Spacer(),
                          Icon(Icons.stars_rounded,
                              size: 12, color: AppColors.memberGold),
                          const SizedBox(width: 3),
                          Text(
                            '${customer.loyaltyPoints} pts',
                            style: AppTextStyles.badge.copyWith(
                                color: AppColors.memberGold),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(Icons.receipt_long_rounded,
                              size: 12,
                              color: isDark
                                  ? AppColors.textTertiaryDark
                                  : AppColors.textTertiaryLight),
                          const SizedBox(width: 4),
                          Text(
                            '${customer.totalOrders} orders',
                            style: AppTextStyles.bodySmall.copyWith(
                              color: isDark
                                  ? AppColors.textSecondaryDark
                                  : AppColors.textSecondaryLight,
                            ),
                          ),
                          const Spacer(),
                          if (customer.outstandingBalance > 0)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: AppColors.error.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                'Owes Rs. ${customer.outstandingBalance.toStringAsFixed(0)}',
                                style: AppTextStyles.badge
                                    .copyWith(color: AppColors.error),
                              ),
                            )
                          else
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: AppColors.success.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                'Cleared',
                                style: AppTextStyles.badge
                                    .copyWith(color: AppColors.success),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(width: 8),
                Icon(
                  Icons.chevron_right_rounded,
                  color: isDark
                      ? AppColors.textTertiaryDark
                      : AppColors.textTertiaryLight,
                  size: 20,
                ),
              ],
            ),
          ),
        ),
      ).animate().fadeIn(delay: Duration(milliseconds: 50 * index + 100)).slideX(begin: 0.08, end: 0),
    );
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
              color: AppColors.success.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(24),
            ),
            child: const Icon(Icons.people_outline_rounded,
                color: AppColors.success, size: 40),
          )
              .animate(onPlay: (c) => c.repeat(reverse: true))
              .scale(duration: 1500.ms, begin: const Offset(1, 1), end: const Offset(1.05, 1.05)),
          const SizedBox(height: 20),
          Text('No customers found',
              style: AppTextStyles.headlineSmall.copyWith(
                color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
              )),
          const SizedBox(height: 8),
          Text('Add your first customer to get started',
              style: AppTextStyles.bodyMedium.copyWith(
                color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
              )),
          const SizedBox(height: 24),
          LPButton(
            label: 'Add Customer',
            prefixIcon: Icons.person_add_rounded,
            gradient: const LinearGradient(
              colors: [AppColors.success, Color(0xFF059669)],
            ),
            onPressed: () => context.push('/customers/add'),
          ),
        ],
      ),
    );
  }
}
