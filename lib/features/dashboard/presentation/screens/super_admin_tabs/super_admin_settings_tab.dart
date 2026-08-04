import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_text_styles.dart';
import '../../../../auth/presentation/providers/auth_provider.dart';
import '../../../../../shared/widgets/lp_text_field.dart';
import '../../../../../shared/widgets/lp_button.dart';
import '../../providers/settings_provider.dart';

class SuperAdminSettingsTab extends ConsumerStatefulWidget {
  const SuperAdminSettingsTab({super.key});

  @override
  ConsumerState<SuperAdminSettingsTab> createState() => _SuperAdminSettingsTabState();
}

class _SuperAdminSettingsTabState extends ConsumerState<SuperAdminSettingsTab> {
  final _appNameCtrl = TextEditingController();
  final _themeColorCtrl = TextEditingController();
  final _stripeSecretCtrl = TextEditingController();
  final _stripePubCtrl = TextEditingController();
  final _jazzcashMerchantCtrl = TextEditingController();
  final _jazzcashPassCtrl = TextEditingController();
  final _smtpHostCtrl = TextEditingController();
  final _smtpPortCtrl = TextEditingController();
  final _smtpUserCtrl = TextEditingController();
  final _smtpPassCtrl = TextEditingController();
  
  String? _logoUrl;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadSettings();
    });
  }

  Future<void> _loadSettings() async {
    final settings = await ref.read(globalSettingsProvider.future);
    if (settings != null) {
      _appNameCtrl.text = settings.appName ?? '';
      _themeColorCtrl.text = settings.themeColor ?? '';
      _stripeSecretCtrl.text = settings.stripeSecretKey ?? '';
      _stripePubCtrl.text = settings.stripePublishableKey ?? '';
      _jazzcashMerchantCtrl.text = settings.jazzcashMerchantId ?? '';
      _jazzcashPassCtrl.text = settings.jazzcashPassword ?? '';
      _smtpHostCtrl.text = settings.smtpHost ?? '';
      _smtpPortCtrl.text = settings.smtpPort ?? '';
      _smtpUserCtrl.text = settings.smtpUser ?? '';
      _smtpPassCtrl.text = settings.smtpPass ?? '';
      setState(() {
        _logoUrl = settings.logoUrl;
      });
    }
  }

  Future<void> _pickAndUploadImage() async {
    final ImagePicker picker = ImagePicker();
    final XFile? image = await picker.pickImage(source: ImageSource.gallery);
    
    if (image != null) {
      setState(() => _isLoading = true);
      try {
        final Uint8List bytes = await image.readAsBytes();
        final fileExt = image.path.split('.').last;
        final fileName = '${const Uuid().v4()}.$fileExt';
        
        await Supabase.instance.client.storage
            .from('public_assets')
            .uploadBinary('logos/$fileName', bytes);
            
        final url = Supabase.instance.client.storage
            .from('public_assets')
            .getPublicUrl('logos/$fileName');
            
        setState(() => _logoUrl = url);
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error uploading image: $e')));
        }
      } finally {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _saveSettings() async {
    setState(() => _isLoading = true);
    try {
      final updates = {
        'app_name': _appNameCtrl.text,
        'theme_color': _themeColorCtrl.text,
        'logo_url': _logoUrl,
        'stripe_secret_key': _stripeSecretCtrl.text,
        'stripe_publishable_key': _stripePubCtrl.text,
        'jazzcash_merchant_id': _jazzcashMerchantCtrl.text,
        'jazzcash_password': _jazzcashPassCtrl.text,
        'smtp_host': _smtpHostCtrl.text,
        'smtp_port': _smtpPortCtrl.text,
        'smtp_user': _smtpUserCtrl.text,
        'smtp_pass': _smtpPassCtrl.text,
      };
      
      await ref.read(globalSettingsNotifierProvider.notifier).updateSettings(updates);
      // ignore: unused_result
      ref.refresh(globalSettingsProvider);
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Settings saved successfully!')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error saving settings: $e')));
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Stack(
      children: [
        ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _buildSectionTitle(context, 'Master Branding', isDark),
            _buildCard(
              isDark,
              child: Column(
                children: [
                  LPTextField(
                    controller: _appNameCtrl,
                    label: 'SaaS App Name',
                    prefixIcon: Icons.apps_rounded,
                    hint: 'LaundryPro AI',
                  ),
                  const SizedBox(height: 16),
                  LPTextField(
                    controller: _themeColorCtrl,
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
                          image: _logoUrl != null 
                              ? DecorationImage(image: NetworkImage(_logoUrl!), fit: BoxFit.cover)
                              : null,
                        ),
                        child: _logoUrl == null ? const Icon(Icons.image_rounded) : null,
                      ),
                      const SizedBox(width: 16),
                      TextButton.icon(
                        onPressed: _isLoading ? null : _pickAndUploadImage,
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
                  LPTextField(
                    controller: _stripeSecretCtrl,
                    label: 'Stripe Secret Key',
                    prefixIcon: Icons.payment_rounded,
                    obscureText: true,
                    hint: 'sk_test_12345',
                  ),
                  const SizedBox(height: 16),
                  LPTextField(
                    controller: _stripePubCtrl,
                    label: 'Stripe Publishable Key',
                    prefixIcon: Icons.payment_rounded,
                    hint: 'pk_test_12345',
                  ),
                  const SizedBox(height: 16),
                  const Divider(),
                  const SizedBox(height: 16),
                  LPTextField(
                    controller: _jazzcashMerchantCtrl,
                    label: 'JazzCash Merchant ID',
                    prefixIcon: Icons.account_balance_wallet_rounded,
                  ),
                  const SizedBox(height: 16),
                  LPTextField(
                    controller: _jazzcashPassCtrl,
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
              child: Column(
                children: [
                  LPTextField(
                    controller: _smtpHostCtrl,
                    label: 'SMTP Host',
                    prefixIcon: Icons.dns_rounded,
                    hint: 'smtp.gmail.com',
                  ),
                  const SizedBox(height: 16),
                  LPTextField(
                    controller: _smtpPortCtrl,
                    label: 'SMTP Port',
                    prefixIcon: Icons.numbers_rounded,
                    hint: '587',
                  ),
                  const SizedBox(height: 16),
                  LPTextField(
                    controller: _smtpUserCtrl,
                    label: 'SMTP Username / Email',
                    prefixIcon: Icons.email_rounded,
                    hint: 'hello@laundrypro.com',
                  ),
                  const SizedBox(height: 16),
                  LPTextField(
                    controller: _smtpPassCtrl,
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
              onPressed: _isLoading ? () {} : _saveSettings,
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
        ),
        if (_isLoading)
          Container(
            color: Colors.black54,
            child: const Center(child: CircularProgressIndicator()),
          ),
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

  @override
  void dispose() {
    _appNameCtrl.dispose();
    _themeColorCtrl.dispose();
    _stripeSecretCtrl.dispose();
    _stripePubCtrl.dispose();
    _jazzcashMerchantCtrl.dispose();
    _jazzcashPassCtrl.dispose();
    _smtpHostCtrl.dispose();
    _smtpPortCtrl.dispose();
    _smtpUserCtrl.dispose();
    _smtpPassCtrl.dispose();
    super.dispose();
  }
}
