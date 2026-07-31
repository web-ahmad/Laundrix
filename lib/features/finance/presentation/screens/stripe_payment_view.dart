import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../shared/widgets/lp_button.dart';
import '../../../../shared/widgets/lp_text_field.dart';

class StripePaymentView extends StatefulWidget {
  final String orderId;
  const StripePaymentView({super.key, required this.orderId});

  @override
  State<StripePaymentView> createState() => _StripePaymentViewState();
}

class _StripePaymentViewState extends State<StripePaymentView> {
  final _cardNumberController = TextEditingController();
  final _expiryController = TextEditingController();
  final _cvvController = TextEditingController();

  bool _isProcessing = false;

  @override
  void dispose() {
    _cardNumberController.dispose();
    _expiryController.dispose();
    _cvvController.dispose();
    super.dispose();
  }

  Future<void> _processPayment() async {
    setState(() => _isProcessing = true);
    // Simulate network delay for Stripe
    await Future.delayed(const Duration(seconds: 2));
    if (!mounted) return;
    context.pushReplacement('/payment/${widget.orderId}/result?status=success');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pay with Card')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.blue.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Row(
                children: [
                  Icon(Icons.lock_rounded, color: Colors.blue),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text('Your payment is securely processed by Stripe.'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),
            Text('Card Number', style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 8),
            LPTextField(
              controller: _cardNumberController,
              hint: '0000 0000 0000 0000',
              keyboardType: TextInputType.number,
              prefixIcon: Icons.credit_card_rounded,
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Expiry Date', style: Theme.of(context).textTheme.titleSmall),
                      const SizedBox(height: 8),
                      LPTextField(
                        controller: _expiryController,
                        hint: 'MM/YY',
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('CVV', style: Theme.of(context).textTheme.titleSmall),
                      const SizedBox(height: 8),
                      LPTextField(
                        controller: _cvvController,
                        hint: '123',
                        obscureText: true,
                        keyboardType: TextInputType.number,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 40),
            LPButton(
label: 'Pay Rs. 1,250',
              isLoading: _isProcessing,
              onPressed: _processPayment,
            ),
          ],
        ),
      ),
    );
  }
}
