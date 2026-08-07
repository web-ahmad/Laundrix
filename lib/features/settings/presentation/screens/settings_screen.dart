// lib/features/settings/presentation/screens/settings_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/theme/theme_provider.dart';
import '../../../auth/presentation/providers/auth_provider.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    final themeMode = ref.watch(themeProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Profile card
            _buildProfileCard(context, user, isDark)
                .animate()
                .fadeIn(delay: 100.ms)
                .slideY(begin: 0.2),

            const SizedBox(height: 24),

            // Appearance
            _buildSectionTitle('Appearance', isDark),
            const SizedBox(height: 8),
            _buildSettingsCard(
              isDark: isDark,
              children: [
                _buildThemeTile(context, ref, themeMode, isDark),
                _buildDivider(isDark),
                _buildSwitchTile(
                  icon: Icons.text_fields_rounded,
                  color: AppColors.primary,
                  title: 'Large Text',
                  subtitle: 'Increase font size for readability',
                  value: false,
                  onChanged: (_) {},
                  isDark: isDark,
                ),
              ],
            ).animate().fadeIn(delay: 200.ms),

            const SizedBox(height: 24),

            // Account
            _buildSectionTitle('Account', isDark),
            const SizedBox(height: 8),
            _buildSettingsCard(
              isDark: isDark,
              children: [
                _buildNavTile(
                  icon: Icons.person_outline_rounded,
                  color: AppColors.success,
                  title: 'Edit Profile',
                  subtitle: 'Update your name, photo & contact',
                  onTap: () => context.push('/profile'),
                  isDark: isDark,
                ),
                _buildDivider(isDark),
                _buildNavTile(
                  icon: Icons.lock_outline_rounded,
                  color: AppColors.warning,
                  title: 'Change Password',
                  subtitle: 'Update your account password',
                  onTap: () => context.push('/settings/security/password'),
                  isDark: isDark,
                ),
                _buildDivider(isDark),
                _buildNavTile(
                  icon: Icons.receipt_long_rounded,
                  color: AppColors.memberPlatinum,
                  title: 'Receipt Settings',
                  subtitle: 'Header, footer & logo setup',
                  onTap: () => context.push('/settings/receipt'),
                  isDark: isDark,
                ),
              ],
            ).animate().fadeIn(delay: 300.ms),

            const SizedBox(height: 24),

            // Notifications
            _buildSectionTitle('Notifications', isDark),
            const SizedBox(height: 8),
            _buildSettingsCard(
              isDark: isDark,
              children: [
                _buildNavTile(
                  icon: Icons.notifications_active_rounded,
                  color: AppColors.primary,
                  title: 'Notification Preferences',
                  subtitle: 'Configure Push, SMS & WhatsApp',
                  onTap: () => context.push('/settings/notifications'),
                  isDark: isDark,
                ),
              ],
            ).animate().fadeIn(delay: 400.ms),

            const SizedBox(height: 24),

            // Business
            _buildSectionTitle('Business', isDark),
            const SizedBox(height: 8),
            _buildSettingsCard(
              isDark: isDark,
              children: [
                _buildNavTile(
                  icon: Icons.business_rounded,
                  color: AppColors.roleOwner,
                  title: 'Business Profile',
                  subtitle: 'Name, logo, address & branding',
                  onTap: () => context.push('/settings/business-profile'),
                  isDark: isDark,
                ),
                _buildDivider(isDark),
                _buildNavTile(
                  icon: Icons.store_mall_directory_rounded,
                  color: AppColors.roleManager,
                  title: 'Branch Management',
                  subtitle: 'Add or manage branches',
                  onTap: () => context.push('/settings/branches'),
                  isDark: isDark,
                ),
                _buildDivider(isDark),
                _buildNavTile(
                  icon: Icons.local_offer_rounded,
                  color: AppColors.success,
                  title: 'Services & Pricing',
                  subtitle: 'Manage categories and custom pricing',
                  onTap: () => context.push('/settings/services'),
                  isDark: isDark,
                ),
                _buildDivider(isDark),
                _buildNavTile(
                  icon: Icons.analytics_rounded,
                  color: AppColors.primary,
                  title: 'Reports & Analytics',
                  subtitle: 'Sales, branch, staff, tax, inventory',
                  onTap: () => context.push('/reports'),
                  isDark: isDark,
                ),
                _buildDivider(isDark),
                _buildNavTile(
                  icon: Icons.payments_rounded,
                  color: AppColors.memberGold,
                  title: 'Payroll & Attendance',
                  subtitle: 'Salary, piece rates, hazri, payslips',
                  onTap: () => context.push('/payroll'),
                  isDark: isDark,
                ),
                _buildDivider(isDark),
                _buildNavTile(
                  icon: Icons.assignment_ind_rounded,
                  color: AppColors.accent,
                  title: 'Work Assignments',
                  subtitle: 'Kaam kis ke paas hai',
                  onTap: () => context.push('/work-assignments'),
                  isDark: isDark,
                ),
                _buildDivider(isDark),
                _buildNavTile(
                  icon: Icons.local_shipping_rounded,
                  color: AppColors.warning,
                  title: 'Outsourced Work',
                  subtitle: 'Bahar ke washer ki work slips',
                  onTap: () => context.push('/outsourced-work'),
                  isDark: isDark,
                ),
                _buildDivider(isDark),
                _buildNavTile(
                  icon: Icons.percent_rounded,
                  color: AppColors.primary,
                  title: 'Billing & Tax',
                  subtitle: 'Tax %, membership discounts, coupons',
                  onTap: () => context.push('/settings/billing'),
                  isDark: isDark,
                ),
                _buildDivider(isDark),
                _buildNavTile(
                  icon: Icons.receipt_outlined,
                  color: AppColors.accent,
                  title: 'Invoice Templates',
                  subtitle: 'Customize receipts & invoices',
                  onTap: () => context.push('/settings/invoices'),
                  isDark: isDark,
                ),
                _buildDivider(isDark),
                _buildNavTile(
                  icon: Icons.print_rounded,
                  color: AppColors.error,
                  title: 'Hardware & Printers',
                  subtitle: 'Thermal receipt printers & scanners',
                  onTap: () => context.push('/settings/printers'),
                  isDark: isDark,
                ),
                _buildDivider(isDark),
                _buildNavTile(
                  icon: Icons.group_outlined,
                  color: AppColors.memberPlatinum,
                  title: 'Suppliers',
                  subtitle: 'Manage vendors for stock',
                  onTap: () => context.push('/suppliers'),
                  isDark: isDark,
                ),
              ],
            ).animate().fadeIn(delay: 500.ms),

            const SizedBox(height: 24),

            // Data
            _buildSectionTitle('Data & Security', isDark),
            const SizedBox(height: 8),
            _buildSettingsCard(
              isDark: isDark,
              children: [
                _buildNavTile(
                  icon: Icons.inventory_2_outlined,
                  color: AppColors.primary,
                  title: 'Inventory & Stock',
                  subtitle: 'Manage chemicals & supplies',
                  onTap: () => context.push('/inventory'),
                  isDark: isDark,
                ),
                _buildDivider(isDark),
                _buildNavTile(
                  icon: Icons.security_rounded,
                  color: AppColors.success,
                  title: 'Privacy & Security',
                  subtitle: '2FA, device management, audit logs',
                  onTap: () => context.push('/settings/security'),
                  isDark: isDark,
                ),
                _buildDivider(isDark),
                _buildNavTile(
                  icon: Icons.chat_bubble_outline_rounded,
                  color: AppColors.success,
                  title: 'WhatsApp Integration',
                  subtitle: 'Auto-messaging templates',
                  onTap: () => context.push('/settings/whatsapp'),
                  isDark: isDark,
                ),
              ],
            ).animate().fadeIn(delay: 600.ms),

            const SizedBox(height: 24),

            // About
            _buildSectionTitle('About', isDark),
            const SizedBox(height: 8),
            _buildSettingsCard(
              isDark: isDark,
              children: [
                _buildNavTile(
                  icon: Icons.help_outline_rounded,
                  color: AppColors.primary,
                  title: 'Help & Support',
                  subtitle: 'FAQs, chat support, documentation',
                  onTap: () {},
                  isDark: isDark,
                ),
                _buildDivider(isDark),
                _buildNavTile(
                  icon: Icons.star_outline_rounded,
                  color: AppColors.memberGold,
                  title: 'Rate App',
                  subtitle: 'Share your feedback on the store',
                  onTap: () {},
                  isDark: isDark,
                ),
                _buildDivider(isDark),
                _buildNavTile(
                  icon: Icons.info_outline_rounded,
                  color: AppColors.textSecondaryLight,
                  title: 'App Version',
                  subtitle: 'LaundryPro AI v1.0.0 (Build 1)',
                  onTap: null,
                  isDark: isDark,
                  showChevron: false,
                ),
              ],
            ).animate().fadeIn(delay: 700.ms),

            const SizedBox(height: 24),

            // Logout
            Container(
              decoration: BoxDecoration(
                color: AppColors.error.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.error.withValues(alpha: 0.2)),
              ),
              child: ListTile(
                leading: Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: AppColors.error.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.logout_rounded,
                    color: AppColors.error,
                    size: 20,
                  ),
                ),
                title: Text(
                  'Sign Out',
                  style: AppTextStyles.titleSmall.copyWith(
                    color: AppColors.error,
                  ),
                ),
                subtitle: Text(
                  'You will be redirected to role selection',
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.error.withValues(alpha: 0.7),
                  ),
                ),
                trailing: const Icon(
                  Icons.arrow_forward_ios_rounded,
                  size: 14,
                  color: AppColors.error,
                ),
                onTap: () async {
                  final confirmed = await showDialog<bool>(
                    context: context,
                    builder: (context) => AlertDialog(
                      title: const Text('Sign Out'),
                      content: const Text(
                          'Are you sure you want to sign out?'),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(context, false),
                          child: const Text('Cancel'),
                        ),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.error),
                          onPressed: () => Navigator.pop(context, true),
                          child: const Text('Sign Out',
                              style: TextStyle(color: Colors.white)),
                        ),
                      ],
                    ),
                  );
                  if (confirmed == true && context.mounted) {
                    await ref
                        .read(authNotifierProvider.notifier)
                        .signOut();
                    if (context.mounted) context.go('/role-selection');
                  }
                },
              ),
            ).animate().fadeIn(delay: 800.ms),

            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileCard(BuildContext context, user, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: AppColors.primaryGradient,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.3),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Center(
              child: Text(
                user?.name.isNotEmpty == true
                    ? user!.name[0].toUpperCase()
                    : 'U',
                style: AppTextStyles.displaySmall.copyWith(
                  color: Colors.white,
                  fontSize: 28,
                ),
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  user?.name ?? 'User',
                  style: AppTextStyles.titleLarge.copyWith(
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  user?.email ?? '',
                  style: AppTextStyles.bodySmall.copyWith(
                    color: Colors.white.withValues(alpha: 0.8),
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    user?.role.toString().split('.').last.toUpperCase() ?? 'USER',
                    style: AppTextStyles.labelSmall.copyWith(
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Icon(
            Icons.edit_outlined,
            color: Colors.white,
            size: 20,
          ),
        ],
      ),
    );
  }

  Widget _buildThemeTile(BuildContext context, WidgetRef ref,
      ThemeMode themeMode, bool isDark) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: AppColors.accent.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.palette_outlined,
              color: AppColors.accent,
              size: 18,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Theme',
                  style: AppTextStyles.titleSmall.copyWith(
                    color: isDark
                        ? AppColors.textPrimaryDark
                        : AppColors.textPrimaryLight,
                  ),
                ),
                Text(
                  themeMode == ThemeMode.light
                      ? 'Light Mode'
                      : themeMode == ThemeMode.dark
                          ? 'Dark Mode'
                          : 'System Default',
                  style: AppTextStyles.bodySmall.copyWith(
                    color: isDark
                        ? AppColors.textSecondaryDark
                        : AppColors.textSecondaryLight,
                  ),
                ),
              ],
            ),
          ),
          _ThemeSelector(currentMode: themeMode),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title, bool isDark) {
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Text(
        title.toUpperCase(),
        style: AppTextStyles.labelSmall.copyWith(
          color: isDark
              ? AppColors.textTertiaryDark
              : AppColors.textTertiaryLight,
          letterSpacing: 1.2,
        ),
      ),
    );
  }

  Widget _buildSettingsCard({
    required bool isDark,
    required List<Widget> children,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? AppColors.borderDark : AppColors.borderLight,
        ),
      ),
      child: Column(children: children),
    );
  }

  Widget _buildNavTile({
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
    required VoidCallback? onTap,
    required bool isDark,
    bool showChevron = true,
  }) {
    return ListTile(
      leading: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: color, size: 18),
      ),
      title: Text(
        title,
        style: AppTextStyles.titleSmall.copyWith(
          color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: AppTextStyles.bodySmall.copyWith(
          color: isDark
              ? AppColors.textSecondaryDark
              : AppColors.textSecondaryLight,
        ),
      ),
      trailing: showChevron
          ? Icon(
              Icons.arrow_forward_ios_rounded,
              size: 14,
              color: isDark
                  ? AppColors.textTertiaryDark
                  : AppColors.textTertiaryLight,
            )
          : null,
      onTap: onTap,
    );
  }

  Widget _buildSwitchTile({
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
    required bool isDark,
  }) {
    return ListTile(
      leading: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: color, size: 18),
      ),
      title: Text(
        title,
        style: AppTextStyles.titleSmall.copyWith(
          color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: AppTextStyles.bodySmall.copyWith(
          color: isDark
              ? AppColors.textSecondaryDark
              : AppColors.textSecondaryLight,
        ),
      ),
      trailing: Switch(
        value: value,
        onChanged: onChanged,
      ),
    );
  }

  Widget _buildDivider(bool isDark) {
    return Divider(
      height: 1,
      indent: 66,
      color: isDark ? AppColors.borderDark : AppColors.borderLight,
    );
  }
}

// Theme selector widget
class _ThemeSelector extends ConsumerWidget {
  final ThemeMode currentMode;

  const _ThemeSelector({required this.currentMode});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _ThemeButton(
          icon: Icons.light_mode_rounded,
          isSelected: currentMode == ThemeMode.light,
          onTap: () =>
              ref.read(themeProvider.notifier).setTheme(ThemeMode.light),
        ),
        const SizedBox(width: 4),
        _ThemeButton(
          icon: Icons.dark_mode_rounded,
          isSelected: currentMode == ThemeMode.dark,
          onTap: () =>
              ref.read(themeProvider.notifier).setTheme(ThemeMode.dark),
        ),
        const SizedBox(width: 4),
        _ThemeButton(
          icon: Icons.brightness_auto_rounded,
          isSelected: currentMode == ThemeMode.system,
          onTap: () =>
              ref.read(themeProvider.notifier).setTheme(ThemeMode.system),
        ),
      ],
    );
  }
}

class _ThemeButton extends StatelessWidget {
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;

  const _ThemeButton({
    required this.icon,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(
          icon,
          size: 16,
          color: isSelected ? Colors.white : AppColors.textTertiaryLight,
        ),
      ),
    );
  }
}
