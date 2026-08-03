import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_text_styles.dart';
import '../../../../auth/presentation/providers/auth_provider.dart';
import '../../../../../shared/widgets/lp_text_field.dart';
import '../../../../../shared/widgets/lp_button.dart';

class SuperAdminSettingsTab extends ConsumerWidget {
  const SuperAdminSettingsTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _buildSectionTitle(context, 'Master Branding', isDark),
        _buildCard(
          isDark,
          child: Column(
            children: [
              const LPTextField(
                label: 'SaaS App Name',
                prefixIcon: Icons.apps_rounded,
                hint: 'LaundryPro AI',
              ),
              const SizedBox(height: 16),
              const LPTextField(
                label: 'Master Theme Color (Hex)',
                prefixIcon: Icons.color_lens_rounded,
                hint: '#3B82F6',
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Container(
                    width: 60, height: 60,
                    decoration: BoxDecoration(
                      color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
                      border: Border.all(color: isDark ? AppColors.borderDark : AppColors.borderLight),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.image_rounded),
                  ),
                  const SizedBox(width: 16),
                  TextButton.icon(
                    onPressed: () {},
                    icon: const Icon(Icons.upload_rounded),
                    label: const Text('Upload Logo'),
                  ),
                ],
              )
            ],
          ),
        ),
        
        const SizedBox(height: 24),
        _buildSectionTitle(context, 'Payment Gateways', isDark),
        _buildCard(
          isDark,
          child: Column(
            children: [
              const LPTextField(
                label: 'Stripe Secret Key',
                prefixIcon: Icons.payment_rounded,
                obscureText: true,
                hint: 'sk_test_12345',
              ),
              const SizedBox(height: 16),
              const LPTextField(
                label: 'Stripe Publishable Key',
                prefixIcon: Icons.payment_rounded,
                hint: 'pk_test_12345',
              ),
              const SizedBox(height: 16),
              const Divider(),
              const SizedBox(height: 16),
              const LPTextField(
                label: 'JazzCash Merchant ID',
                prefixIcon: Icons.account_balance_wallet_rounded,
              ),
              const SizedBox(height: 16),
              const LPTextField(
                label: 'JazzCash Password',
                prefixIcon: Icons.lock_rounded,
                obscureText: true,
              ),
            ],
          ),
        ),

        const SizedBox(height: 24),
        _buildSectionTitle(context, 'Email SMTP Settings (Auto-Emails)', isDark),
        _buildCard(
          isDark,
          child: const Column(
            children: [
              LPTextField(
                label: 'SMTP Host',
                prefixIcon: Icons.dns_rounded,
                hint: 'smtp.gmail.com',
              ),
              SizedBox(height: 16),
              LPTextField(
                label: 'SMTP Port',
                prefixIcon: Icons.numbers_rounded,
                hint: '587',
              ),
              SizedBox(height: 16),
              LPTextField(
                label: 'SMTP Username / Email',
                prefixIcon: Icons.email_rounded,
                hint: 'hello@laundrypro.com',
              ),
              SizedBox(height: 16),
              LPTextField(
                label: 'SMTP Password',
                prefixIcon: Icons.lock_rounded,
                obscureText: true,
                hint: '********',
              ),
            ],
          ),
        ),

        const SizedBox(height: 32),
        LPButton(
          label: 'Save All Settings',
          onPressed: () {},
          fullWidth: true,
        ),

        const SizedBox(height: 32),
        const Divider(),
        const SizedBox(height: 32),

        Container(
          decoration: BoxDecoration(
            color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.error.withValues(alpha: 0.5)),
          ),
          child: ListTile(
            leading: const Icon(Icons.logout_rounded, color: AppColors.error),
            title: const Text('Logout', style: TextStyle(color: AppColors.error, fontWeight: FontWeight.bold)),
            onTap: () {
              ref.read(authNotifierProvider.notifier).signOut();
            },
          ),
        ),
        const SizedBox(height: 48),
      ],
    );
  }

  Widget _buildSectionTitle(BuildContext context, String title, bool isDark) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12, left: 4),
      child: Text(
        title,
        style: AppTextStyles.titleMedium.copyWith(
          color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildCard(bool isDark, {required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: isDark ? AppColors.borderDark : AppColors.borderLight),
      ),
      child: child,
    );
  }
}

