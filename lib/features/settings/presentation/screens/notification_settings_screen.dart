import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';

class NotificationSettingsScreen extends StatefulWidget {
  const NotificationSettingsScreen({super.key});

  @override
  State<NotificationSettingsScreen> createState() => _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState extends State<NotificationSettingsScreen> {
  bool _pushEnabled = true;
  bool _smsEnabled = false;
  bool _whatsappEnabled = true;

  final _whatsappTemplateCtrl = TextEditingController(
      text: 'Hi {{customer_name}},\n\nYour LaundryPro order ({{order_id}}) is now ready for pickup! 👕✨\n\nTotal Due: Rs. {{total_amount}}\n\nThank you for choosing us!');

  @override
  void dispose() {
    _whatsappTemplateCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notification Settings'),
        actions: [
          TextButton(
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Settings saved successfully!')),
              );
              Navigator.pop(context);
            },
            child: const Text('Save'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          // Channels Section
          Text(
            'Channels',
            style: AppTextStyles.titleMedium.copyWith(
              color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
            ),
          ),
          const SizedBox(height: 16),
          _buildSwitchTile(
            context: context,
            title: 'Push Notifications',
            subtitle: 'Send alerts directly to customer devices.',
            icon: Icons.notifications_active_rounded,
            value: _pushEnabled,
            onChanged: (val) => setState(() => _pushEnabled = val),
          ),
          const SizedBox(height: 12),
          _buildSwitchTile(
            context: context,
            title: 'WhatsApp Messages',
            subtitle: 'Send automated updates via WhatsApp Business API.',
            icon: Icons.chat_rounded,
            value: _whatsappEnabled,
            onChanged: (val) => setState(() => _whatsappEnabled = val),
          ),
          const SizedBox(height: 12),
          _buildSwitchTile(
            context: context,
            title: 'SMS Alerts',
            subtitle: 'Standard text messages (carrier charges may apply).',
            icon: Icons.sms_rounded,
            value: _smsEnabled,
            onChanged: (val) => setState(() => _smsEnabled = val),
          ),
          
          const SizedBox(height: 32),
          
          // Templates Section
          Text(
            'Message Templates',
            style: AppTextStyles.titleMedium.copyWith(
              color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
            ),
          ),
          const SizedBox(height: 16),
          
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
                    const Icon(Icons.check_circle_rounded, color: AppColors.success, size: 20),
                    const SizedBox(width: 8),
                    Text(
                      'Order Ready (WhatsApp/SMS)',
                      style: AppTextStyles.titleSmall.copyWith(
                        color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _whatsappTemplateCtrl,
                  maxLines: 6,
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                  ),
                  decoration: InputDecoration(
                    hintText: 'Enter message template...',
                    filled: true,
                    fillColor: isDark ? AppColors.surfaceDark2 : AppColors.surfaceLight2,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _buildVariableChip('{{customer_name}}', context),
                    _buildVariableChip('{{order_id}}', context),
                    _buildVariableChip('{{total_amount}}', context),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSwitchTile({
    required BuildContext context,
    required String title,
    required String subtitle,
    required IconData icon,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? AppColors.borderDark : AppColors.borderLight,
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: AppColors.primary, size: 22),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTextStyles.titleSmall.copyWith(
                    color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: AppTextStyles.labelSmall.copyWith(
                    color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
            activeColor: AppColors.primary,
          ),
        ],
      ),
    );
  }

  Widget _buildVariableChip(String label, BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return GestureDetector(
      onTap: () {
        final currentText = _whatsappTemplateCtrl.text;
        final cursorPosition = _whatsappTemplateCtrl.selection.baseOffset;
        
        if (cursorPosition >= 0) {
          final newText = currentText.replaceRange(cursorPosition, cursorPosition, label);
          _whatsappTemplateCtrl.value = TextEditingValue(
            text: newText,
            selection: TextSelection.collapsed(offset: cursorPosition + label.length),
          );
        } else {
          _whatsappTemplateCtrl.text += label;
        }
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
