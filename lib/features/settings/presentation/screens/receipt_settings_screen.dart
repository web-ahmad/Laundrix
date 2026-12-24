// lib/features/settings/presentation/screens/receipt_settings_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/lp_button.dart';
import '../../../../shared/widgets/lp_text_field.dart';

class ReceiptSettingsScreen extends ConsumerStatefulWidget {
  const ReceiptSettingsScreen({super.key});

  @override
  ConsumerState<ReceiptSettingsScreen> createState() => _ReceiptSettingsScreenState();
}

class _ReceiptSettingsScreenState extends ConsumerState<ReceiptSettingsScreen> {
  final _headerController = TextEditingController();
  final _footerController = TextEditingController();
  bool _showLogo = true;

  @override
  void dispose() {
    _headerController.dispose();
    _footerController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Receipt Settings')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SwitchListTile(
              title: const Text('Show Business Logo'),
              subtitle: const Text('Print logo at the top of the receipt'),
              value: _showLogo,
              activeThumbColor: AppColors.primary,
              onChanged: (val) => setState(() => _showLogo = val),
            ),
            const SizedBox(height: 16),
            LPTextField(
              label: 'Receipt Header Text',
              controller: _headerController,
              hint: 'e.g. Thanks for choosing LaundryPro!',
              maxLines: 2,
            ),
            const SizedBox(height: 16),
            LPTextField(
              label: 'Receipt Footer Text',
              controller: _footerController,
              hint: 'e.g. Terms & conditions apply.',
              maxLines: 2,
            ),
            const SizedBox(height: 32),
            LPButton(
              label: 'Save Receipt Settings',
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Settings saved successfully')),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
