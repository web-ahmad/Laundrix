import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../shared/widgets/lp_button.dart';

class PaymentMethodScreen extends StatefulWidget {
  final String orderId;
  const PaymentMethodScreen({super.key, required this.orderId});

  @override
  State<PaymentMethodScreen> createState() => _PaymentMethodScreenState();
}

class _PaymentMethodScreenState extends State<PaymentMethodScreen> {
  String _selectedMethod = 'card'; // 'card', 'jazzcash', 'easypaisa', 'cash'

  Widget _buildMethodCard(String id, String title, String subtitle, IconData icon) {
    final isSelected = _selectedMethod == id;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return GestureDetector(
      onTap: () => setState(() => _selectedMethod = id),
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected 
              ? AppColors.primary.withValues(alpha: 0.1) 
              : (isDark ? AppColors.surfaceDark : AppColors.surfaceLight),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected 
                ? AppColors.primary 
                : (isDark ? AppColors.borderDark : AppColors.borderLight),
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: (isSelected ? AppColors.primary : AppColors.textSecondaryLight).withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                color: isSelected ? AppColors.primary : AppColors.textSecondaryLight,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppTextStyles.titleMedium.copyWith(
                      color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                    ),
                  ),
                ],
              ),
            ),
            if (isSelected)
              const Icon(Icons.check_circle_rounded, color: AppColors.primary)
            else
              const Icon(Icons.circle_outlined, color: AppColors.textSecondaryLight),
          ],
        ),
      ),
    );
  }

  void _proceedToPayment() {
    if (_selectedMethod == 'card') {
      context.push('/payment/${widget.orderId}/card');
    } else if (_selectedMethod == 'jazzcash' || _selectedMethod == 'easypaisa') {
      context.push('/payment/${widget.orderId}/wallet?type=$_selectedMethod');
    } else {
      // Cash
      context.pushReplacement('/payment/${widget.orderId}/result?status=success');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Select Payment Method')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Amount to Pay', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Text('Rs. 1,250', style: Theme.of(context).textTheme.headlineLarge?.copyWith(
              color: AppColors.primary,
              fontWeight: FontWeight.bold,
            )),
            const SizedBox(height: 32),
            _buildMethodCard('card', 'Credit/Debit Card', 'Powered by Stripe', Icons.credit_card_rounded),
            _buildMethodCard('jazzcash', 'JazzCash', 'Mobile Wallet', Icons.account_balance_wallet_rounded),
            _buildMethodCard('easypaisa', 'EasyPaisa', 'Mobile Wallet', Icons.account_balance_wallet_rounded),
            _buildMethodCard('cash', 'Cash on Delivery', 'Pay when delivered', Icons.money_rounded),
            
            const SizedBox(height: 32),
            LPButton(
label: 'Continue',
              onPressed: _proceedToPayment,
            ),
          ],
        ),
      ),
    );
  }
}
