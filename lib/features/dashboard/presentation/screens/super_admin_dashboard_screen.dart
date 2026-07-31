// lib/features/dashboard/presentation/screens/super_admin_dashboard_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../shared/widgets/lp_stat_card.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../widgets/dashboard_app_bar.dart';

class SuperAdminDashboardScreen extends ConsumerStatefulWidget {
  const SuperAdminDashboardScreen({super.key});

  @override
  ConsumerState<SuperAdminDashboardScreen> createState() =>
      _SuperAdminDashboardScreenState();
}

class _SuperAdminDashboardScreenState
    extends ConsumerState<SuperAdminDashboardScreen> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            DashboardAppBar(
              name: user?.name ?? 'Super Admin',
              role: 'Super Admin',
              roleColor: AppColors.roleSuperAdmin,
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Stats
                    GridView.count(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisCount: 2,
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      childAspectRatio: 1.15,
                      children: [
                        LPStatCard(
                          title: 'Total Businesses',
                          value: '47',
                          icon: Icons.business_rounded,
                          color: AppColors.roleSuperAdmin,
                          trend: 18.3,
                        ),
                        LPStatCard(
                          title: 'Monthly Revenue',
                          value: 'Rs. 2.4M',
                          icon: Icons.payments_rounded,
                          color: AppColors.success,
                          trend: 22.1,
                        ),
                        LPStatCard(
                          title: 'Active Users',
                          value: '1,842',
                          icon: Icons.people_rounded,
                          color: AppColors.primary,
                          trend: 9.4,
                        ),
                        LPStatCard(
                          title: 'Total Orders',
                          value: '12,405',
                          icon: Icons.receipt_long_rounded,
                          color: AppColors.warning,
                          trend: 15.6,
                        ),
                      ].asMap().entries.map((e) =>
                        e.value.animate().fadeIn(delay: Duration(milliseconds: e.key * 80 + 200)).slideY(begin: 0.3, end: 0)
                      ).toList(),
                    ),

                    const SizedBox(height: 24),

                    // Subscription breakdown
                    _buildSubscriptionCard(isDark)
                        .animate()
                        .fadeIn(delay: 500.ms),

                    const SizedBox(height: 24),

                    // Recent businesses
                    _buildRecentBusinesses(isDark)
                        .animate()
                        .fadeIn(delay: 600.ms),

                    const SizedBox(height: 24),

                    // System health
                    _buildSystemHealth(isDark)
                        .animate()
                        .fadeIn(delay: 700.ms),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: _buildNavBar(isDark),
    );
  }

  Widget _buildSubscriptionCard(bool isDark) {
    final plans = [
      {'name': 'Starter', 'count': 18, 'color': AppColors.textSecondaryLight},
      {'name': 'Pro', 'count': 21, 'color': AppColors.primary},
      {'name': 'Enterprise', 'count': 8, 'color': AppColors.memberGold},
    ];

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: isDark ? AppColors.borderDark : AppColors.borderLight),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Subscription Plans', style: AppTextStyles.cardTitle.copyWith(
            color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
          )),
          const SizedBox(height: 16),
          Row(
            children: plans.map((p) {
              final color = p['color'] as Color;
              final count = p['count'] as int;
              return Expanded(
                child: Container(
                  margin: const EdgeInsets.only(right: 8),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: color.withValues(alpha: 0.25)),
                  ),
                  child: Column(
                    children: [
                      Text('$count', style: AppTextStyles.headlineSmall.copyWith(color: color)),
                      Text(p['name'] as String, style: AppTextStyles.bodySmall.copyWith(
                        color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                      )),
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

  Widget _buildRecentBusinesses(bool isDark) {
    final businesses = [
      {'name': 'CleanKing Laundry', 'branches': '3 branches', 'plan': 'Pro', 'status': 'Active'},
      {'name': 'PureCare DryClean', 'branches': '1 branch', 'plan': 'Starter', 'status': 'Active'},
      {'name': 'StarWash Enterprise', 'branches': '7 branches', 'plan': 'Enterprise', 'status': 'Active'},
    ];

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: isDark ? AppColors.borderDark : AppColors.borderLight),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Recent Businesses', style: AppTextStyles.cardTitle.copyWith(
            color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
          )),
          const SizedBox(height: 12),
          ...businesses.map((b) => ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Container(
              width: 40, height: 40,
              decoration: BoxDecoration(
                color: AppColors.roleSuperAdmin.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.business_rounded, color: AppColors.roleSuperAdmin, size: 20),
            ),
            title: Text(b['name'] as String, style: AppTextStyles.titleSmall.copyWith(
              color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
            )),
            subtitle: Text(b['branches'] as String, style: AppTextStyles.bodySmall.copyWith(
              color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
            )),
            trailing: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.success.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(b['plan'] as String, style: AppTextStyles.badge.copyWith(
                color: AppColors.success,
              )),
            ),
          )),
        ],
      ),
    );
  }

  Widget _buildSystemHealth(bool isDark) {
    final metrics = [
      {'label': 'Server Uptime', 'value': '99.9%', 'color': AppColors.success},
      {'label': 'API Response', 'value': '124ms', 'color': AppColors.primary},
      {'label': 'DB Health', 'value': 'Healthy', 'color': AppColors.success},
      {'label': 'Storage Used', 'value': '68%', 'color': AppColors.warning},
    ];

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.roleSuperAdmin.withValues(alpha: 0.08),
            AppColors.primary.withValues(alpha: 0.05),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.roleSuperAdmin.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.monitor_heart_rounded, color: AppColors.roleSuperAdmin, size: 18),
              const SizedBox(width: 8),
              Text('System Health', style: AppTextStyles.cardTitle.copyWith(
                color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
              )),
              const Spacer(),
              Container(
                width: 8, height: 8,
                decoration: const BoxDecoration(color: AppColors.success, shape: BoxShape.circle),
              ),
              const SizedBox(width: 4),
              Text('All Systems Operational', style: AppTextStyles.bodySmall.copyWith(color: AppColors.success)),
            ],
          ),
          const SizedBox(height: 16),
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 2,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 2.5,
            children: metrics.map((m) {
              final color = m['color'] as Color;
              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: isDark ? AppColors.surfaceDark2 : AppColors.surfaceLight,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    Container(width: 6, height: 6, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(m['value'] as String, style: AppTextStyles.titleSmall.copyWith(color: color)),
                          Text(m['label'] as String, style: AppTextStyles.bodySmall.copyWith(
                            color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                            fontSize: 10,
                          )),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildNavBar(bool isDark) {
    final items = [
      {'label': 'Dashboard', 'icon': Icons.dashboard_rounded},
      {'label': 'Businesses', 'icon': Icons.business_rounded},
      {'label': 'Users', 'icon': Icons.people_rounded},
      {'label': 'Reports', 'icon': Icons.analytics_rounded},
      {'label': 'Settings', 'icon': Icons.settings_rounded},
    ];

    return Container(
      height: 72 + MediaQuery.of(context).padding.bottom,
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
        border: Border(top: BorderSide(color: isDark ? AppColors.borderDark : AppColors.borderLight)),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: items.asMap().entries.map((e) {
            final isActive = _tab == e.key;
            return Expanded(
              child: GestureDetector(
                onTap: () => setState(() => _tab = e.key),
                behavior: HitTestBehavior.opaque,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(e.value['icon'] as IconData,
                      color: isActive ? AppColors.roleSuperAdmin : (isDark ? AppColors.textTertiaryDark : AppColors.textTertiaryLight),
                      size: 24),
                    const SizedBox(height: 4),
                    Text(e.value['label'] as String,
                      style: AppTextStyles.labelSmall.copyWith(
                        color: isActive ? AppColors.roleSuperAdmin : (isDark ? AppColors.textTertiaryDark : AppColors.textTertiaryLight),
                        fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                      )),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }
}
