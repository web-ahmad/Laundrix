import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../shared/widgets/lp_button.dart';
import '../../../../shared/widgets/lp_text_field.dart';

class MobileWalletView extends StatefulWidget {
  final String orderId;
  final String type;
  
  const MobileWalletView({
    super.key, 
    required this.orderId,
    required this.type,
  });

  @override
  State<MobileWalletView> createState() => _MobileWalletViewState();
}

class _MobileWalletViewState extends State<MobileWalletView> {
  final _mobileNumberController = TextEditingController();
  bool _isProcessing = false;

  @override
  void dispose() {
    _mobileNumberController.dispose();
    super.dispose();
  }

  Future<void> _processPayment() async {
    if (_mobileNumberController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter mobile number')),
      );
      return;
    }

    setState(() => _isProcessing = true);
    // Simulate network API call to trigger USSD prompt
    await Future.delayed(const Duration(seconds: 2));
    
    if (!mounted) return;
    context.pushReplacement('/payment/${widget.orderId}/result?status=success');
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.type == 'jazzcash' ? 'JazzCash' : 'EasyPaisa';
    
    return Scaffold(
      appBar: AppBar(title: Text('Pay with $title')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.orange.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const Icon(Icons.info_outline_rounded, color: Colors.orange),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text('Enter your $title mobile number. A payment prompt will be sent to your device.'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),
            Text('Mobile Account Number', style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 8),
            LPTextField(
              controller: _mobileNumberController,
              hint: '03XX XXXXXXX',
              keyboardType: TextInputType.phone,
              prefixIcon: Icons.phone_android_rounded,
            ),
            const SizedBox(height: 40),
            LPButton(
label: 'Send Payment Request',
              isLoading: _isProcessing,
              onPressed: _processPayment,
            ),
          ],
        ),
      ),
    );
  }
}
