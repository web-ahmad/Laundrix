import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../widgets/dashboard_app_bar.dart';
import 'super_admin_tabs/super_admin_dashboard_tab.dart';
import 'super_admin_tabs/super_admin_businesses_tab.dart';
import 'super_admin_tabs/super_admin_plans_tab.dart';
import 'super_admin_tabs/super_admin_settings_tab.dart';

class SuperAdminDashboardScreen extends ConsumerStatefulWidget {
  const SuperAdminDashboardScreen({super.key});

  @override
  ConsumerState<SuperAdminDashboardScreen> createState() =>
      _SuperAdminDashboardScreenState();
}

class _SuperAdminDashboardScreenState
    extends ConsumerState<SuperAdminDashboardScreen> {
  int _tab = 0;

  final List<Widget> _tabs = const [
    SuperAdminDashboardTab(),
    SuperAdminBusinessesTab(),
    SuperAdminPlansTab(),
    SuperAdminSettingsTab(),
  ];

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
              child: IndexedStack(
                index: _tab,
                children: _tabs,
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: _buildNavBar(isDark),
      floatingActionButton: _tab == 0 || _tab == 1 
          ? FloatingActionButton.extended(
              onPressed: () {
                context.push(AppRoutes.addBusiness);
              },
              backgroundColor: AppColors.roleSuperAdmin,
              icon: const Icon(Icons.add_business_rounded, color: Colors.white),
              label: Text('New Business', style: AppTextStyles.labelLarge.copyWith(color: Colors.white)),
            )
          : null,
    );
  }

  Widget _buildNavBar(bool isDark) {
    final items = [
      {'label': 'Dashboard', 'icon': Icons.dashboard_rounded},
      {'label': 'Businesses', 'icon': Icons.business_rounded},
      {'label': 'Plans', 'icon': Icons.card_membership_rounded},
      {'label': 'App Settings', 'icon': Icons.settings_rounded},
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


