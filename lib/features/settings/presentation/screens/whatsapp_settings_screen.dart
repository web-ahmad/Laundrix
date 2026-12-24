// lib/features/settings/presentation/screens/whatsapp_settings_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/lp_button.dart';
import '../../../../shared/widgets/lp_text_field.dart';

class WhatsAppSettingsScreen extends ConsumerStatefulWidget {
  const WhatsAppSettingsScreen({super.key});

  @override
  ConsumerState<WhatsAppSettingsScreen> createState() => _WhatsAppSettingsScreenState();
}

class _WhatsAppSettingsScreenState extends ConsumerState<WhatsAppSettingsScreen> {
  final _messageTemplateController = TextEditingController();
  bool _enableAutoMessages = false;

  @override
  void initState() {
    super.initState();
    _messageTemplateController.text = "Hello! Your laundry order is ready for pickup.";
  }

  @override
  void dispose() {
    _messageTemplateController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('WhatsApp Settings')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SwitchListTile(
              title: const Text('Enable Auto Messages'),
              subtitle: const Text('Send WhatsApp messages automatically on order completion'),
              value: _enableAutoMessages,
              activeThumbColor: AppColors.primary,
              onChanged: (val) => setState(() => _enableAutoMessages = val),
            ),
            const SizedBox(height: 16),
            LPTextField(
              label: 'Default Message Template',
              controller: _messageTemplateController,
              hint: 'e.g. Hello! Your laundry order is ready.',
              maxLines: 4,
            ),
            const SizedBox(height: 32),
            LPButton(
              label: 'Save WhatsApp Settings',
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('WhatsApp Settings saved successfully')),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
