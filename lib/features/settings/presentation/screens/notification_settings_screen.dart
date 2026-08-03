// lib/features/settings/presentation/screens/notification_settings_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../notifications/domain/entities/notification_entity.dart';
import '../../../notifications/presentation/providers/notification_provider.dart';

class NotificationSettingsScreen extends ConsumerWidget {
  const NotificationSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final settingsAsync = ref.watch(notificationSettingsNotifierProvider);

    return Scaffold(
      backgroundColor: isDark ? AppColors.bgDark : AppColors.bgLight,
      appBar: AppBar(
        backgroundColor: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
        elevation: 0,
        title: Text(
          'Notification Settings',
          style: AppTextStyles.appBarTitle.copyWith(
            color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
          ),
        ),
      ),
      body: settingsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (settings) {
          // Default settings agar DB mein nahi hai
          final s = settings ?? const NotificationSettings(userId: '', businessId: '');
          return _SettingsBody(settings: s, isDark: isDark);
        },
      ),
    );
  }
}

// ─── Settings Body ────────────────────────────────────────────────────────────

class _SettingsBody extends ConsumerStatefulWidget {
  final NotificationSettings settings;
  final bool isDark;

  const _SettingsBody({required this.settings, required this.isDark});

  @override
  ConsumerState<_SettingsBody> createState() => _SettingsBodyState();
}

class _SettingsBodyState extends ConsumerState<_SettingsBody> {
  late NotificationSettings _settings;
  late TextEditingController _templateCtrl;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _settings = widget.settings;
    _templateCtrl = TextEditingController(text: _settings.orderReadyTemplate);
  }

  @override
  void dispose() {
    _templateCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final updated = _settings.copyWith(
      orderReadyTemplate: _templateCtrl.text,
    );
    await ref
        .read(notificationSettingsNotifierProvider.notifier)
        .update(updated);
    if (mounted) {
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Settings save ho gayi ✓'),
          backgroundColor: AppColors.success,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = widget.isDark;
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        // ── Channels ──────────────────────────────────────────────────────
        _SectionHeader(label: 'Channels', isDark: isDark),
        const SizedBox(height: 12),
        _SwitchTile(
          context: context,
          isDark: isDark,
          title: 'Push Notifications',
          subtitle: 'Customer devices pe direct alert',
          icon: Icons.notifications_active_rounded,
          iconColor: AppColors.primary,
          value: _settings.pushEnabled,
          onChanged: (v) => setState(() => _settings = _settings.copyWith(pushEnabled: v)),
          delay: 0,
        ),
        const SizedBox(height: 10),
        _SwitchTile(
          context: context,
          isDark: isDark,
          title: 'WhatsApp Messages',
          subtitle: 'WhatsApp Business API se automated updates',
          icon: Icons.chat_rounded,
          iconColor: const Color(0xFF25D366),
          value: _settings.whatsappEnabled,
          onChanged: (v) => setState(() => _settings = _settings.copyWith(whatsappEnabled: v)),
          delay: 60,
        ),
        const SizedBox(height: 10),
        _SwitchTile(
          context: context,
          isDark: isDark,
          title: 'SMS Alerts',
          subtitle: 'Standard text messages',
          icon: Icons.sms_rounded,
          iconColor: AppColors.info,
          value: _settings.smsEnabled,
          onChanged: (v) => setState(() => _settings = _settings.copyWith(smsEnabled: v)),
          delay: 120,
        ),

        const SizedBox(height: 28),

        // ── Auto Triggers ─────────────────────────────────────────────────
        _SectionHeader(label: 'Auto Triggers', isDark: isDark),
        const SizedBox(height: 4),
        Text(
          'Yeh triggers khud chalte hain — aap ko kuch nahi karna',
          style: AppTextStyles.bodySmall.copyWith(
            color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
          ),
        ),
        const SizedBox(height: 14),

        _TriggerTile(
          isDark: isDark,
          icon: Icons.receipt_long_rounded,
          iconColor: AppColors.primary,
          title: 'Order Status Updates',
          subtitle: 'Received → Washing → Ready → Delivered',
          value: _settings.orderStatusEnabled,
          onChanged: (v) => setState(() => _settings = _settings.copyWith(orderStatusEnabled: v)),
          delay: 0,
        ),
        const SizedBox(height: 8),
        _TriggerTile(
          isDark: isDark,
          icon: Icons.payments_rounded,
          iconColor: AppColors.error,
          title: 'Payment Reminder',
          subtitle: 'Outstanding balance 3 din se zyada hone pe',
          value: _settings.paymentReminderEnabled,
          onChanged: (v) => setState(() => _settings = _settings.copyWith(paymentReminderEnabled: v)),
          delay: 40,
        ),
        const SizedBox(height: 8),
        _TriggerTile(
          isDark: isDark,
          icon: Icons.inventory_2_rounded,
          iconColor: AppColors.accent,
          title: 'Low Stock Alert',
          subtitle: 'Item reorder level se neeche jaane pe',
          value: _settings.lowStockEnabled,
          onChanged: (v) => setState(() => _settings = _settings.copyWith(lowStockEnabled: v)),
          delay: 80,
        ),
        const SizedBox(height: 8),
        _TriggerTile(
          isDark: isDark,
          icon: Icons.account_balance_wallet_rounded,
          iconColor: AppColors.success,
          title: 'Payroll Paid',
          subtitle: 'Employee ko salary milne pe notification',
          value: _settings.payrollEnabled,
          onChanged: (v) => setState(() => _settings = _settings.copyWith(payrollEnabled: v)),
          delay: 120,
        ),
        const SizedBox(height: 8),
        _TriggerTile(
          isDark: isDark,
          icon: Icons.cake_rounded,
          iconColor: AppColors.memberPlatinum,
          title: 'Birthday Greet',
          subtitle: 'Customer ke birthday pe automated message',
          value: _settings.birthdayEnabled,
          onChanged: (v) => setState(() => _settings = _settings.copyWith(birthdayEnabled: v)),
          delay: 160,
        ),

        const SizedBox(height: 28),

        // ── Message Template ──────────────────────────────────────────────
        _SectionHeader(label: 'Message Template', isDark: isDark),
        const SizedBox(height: 4),
        Text(
          '"Order Ready" — WhatsApp / SMS mein yahi message jayega',
          style: AppTextStyles.bodySmall.copyWith(
            color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
          ),
        ),
        const SizedBox(height: 14),

        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isDark ? AppColors.borderDark : AppColors.borderLight,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.check_circle_rounded,
                      color: AppColors.success, size: 18),
                  const SizedBox(width: 8),
                  Text(
                    'Order Ready Template',
                    style: AppTextStyles.titleSmall.copyWith(
                      color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _templateCtrl,
                maxLines: 5,
                style: AppTextStyles.bodyMedium.copyWith(
                  color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                ),
                decoration: InputDecoration(
                  hintText: 'Message template likhein...',
                  filled: true,
                  fillColor: isDark ? AppColors.surfaceDark2 : AppColors.surfaceLight2,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Variables:',
                style: AppTextStyles.labelSmall.copyWith(
                  color: isDark ? AppColors.textTertiaryDark : AppColors.textTertiaryLight,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _VariableChip('{{customer_name}}', _templateCtrl, isDark),
                  _VariableChip('{{order_number}}', _templateCtrl, isDark),
                  _VariableChip('{{total_amount}}', _templateCtrl, isDark),
                ],
              ),
            ],
          ),
        ).animate().fadeIn(delay: 200.ms),

        const SizedBox(height: 32),

        // Save Button
        SizedBox(
          width: double.infinity,
          height: 52,
          child: ElevatedButton.icon(
            onPressed: _saving ? null : _save,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            icon: _saving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: Colors.white),
                  )
                : const Icon(Icons.save_rounded),
            label: Text(
              _saving ? 'Save ho raha hai...' : 'Settings Save Karein',
              style: AppTextStyles.buttonText,
            ),
          ),
        ).animate().fadeIn(delay: 300.ms),

        const SizedBox(height: 40),
      ],
    );
  }
}

// ─── Helper Widgets ───────────────────────────────────────────────────────────

class _SectionHeader extends StatelessWidget {
  final String label;
  final bool isDark;
  const _SectionHeader({required this.label, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Text(
      label.toUpperCase(),
      style: AppTextStyles.labelMedium.copyWith(
        color: isDark ? AppColors.textTertiaryDark : AppColors.textTertiaryLight,
        letterSpacing: 1,
      ),
    );
  }
}

class _SwitchTile extends StatelessWidget {
  final BuildContext context;
  final bool isDark;
  final String title;
  final String subtitle;
  final IconData icon;
  final Color iconColor;
  final bool value;
  final ValueChanged<bool> onChanged;
  final int delay;

  const _SwitchTile({
    required this.context,
    required this.isDark,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.iconColor,
    required this.value,
    required this.onChanged,
    this.delay = 0,
  });

  @override
  Widget build(BuildContext _) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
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
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: iconColor, size: 20),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: AppTextStyles.titleSmall.copyWith(
                      color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                    )),
                const SizedBox(height: 2),
                Text(subtitle,
                    style: AppTextStyles.labelSmall.copyWith(
                      color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                    )),
              ],
            ),
          ),
          Switch(value: value, onChanged: onChanged, activeThumbColor: AppColors.primary),
        ],
      ),
    ).animate().fadeIn(delay: Duration(milliseconds: delay)).slideX(begin: 0.05, end: 0);
  }
}

class _TriggerTile extends StatelessWidget {
  final bool isDark;
  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;
  final int delay;

  const _TriggerTile({
    required this.isDark,
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
    this.delay = 0,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isDark ? AppColors.borderDark : AppColors.borderLight,
        ),
      ),
      child: SwitchListTile.adaptive(
        dense: true,
        value: value,
        onChanged: onChanged,
        activeThumbColor: AppColors.primary,
        activeTrackColor: AppColors.primary.withValues(alpha: 0.3),
        secondary: Container(
          padding: const EdgeInsets.all(7),
          decoration: BoxDecoration(
            color: iconColor.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: iconColor, size: 18),
        ),
        title: Text(title,
            style: AppTextStyles.titleSmall.copyWith(
              color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
              fontSize: 13,
            )),
        subtitle: Text(subtitle,
            style: AppTextStyles.labelSmall.copyWith(
              color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
            )),
      ),
    ).animate().fadeIn(delay: Duration(milliseconds: delay));
  }
}

class _VariableChip extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final bool isDark;

  const _VariableChip(this.label, this.controller, this.isDark);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        final pos = controller.selection.baseOffset;
        final text = controller.text;
        final newText = pos >= 0
            ? text.replaceRange(pos, pos, label)
            : text + label;
        controller.value = TextEditingValue(
          text: newText,
          selection: TextSelection.collapsed(
              offset: (pos >= 0 ? pos : text.length) + label.length),
        );
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: isDark ? AppColors.surfaceDark2 : AppColors.surfaceLight2,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isDark ? AppColors.borderDark : AppColors.borderLight,
          ),
        ),
        child: Text(
          label,
          style: AppTextStyles.labelSmall.copyWith(
            color: AppColors.primary,
            fontFamily: 'monospace',
          ),
        ),
      ),
    );
  }
}
