import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import '../../../../shared/widgets/lp_button.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';

class PaymentResultScreen extends StatelessWidget {
  final String orderId;
  final String status;

  const PaymentResultScreen({
    super.key,
    required this.orderId,
    required this.status,
  });

  @override
  Widget build(BuildContext context) {
    final isSuccess = status == 'success';
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const Spacer(),
              Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                  color: (isSuccess ? AppColors.success : AppColors.error).withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  isSuccess ? Icons.check_circle_rounded : Icons.error_rounded,
                  size: 64,
                  color: isSuccess ? AppColors.success : AppColors.error,
                ),
              ).animate().scale(delay: 200.ms, duration: 500.ms, curve: Curves.easeOutBack),
              const SizedBox(height: 32),
              Text(
                isSuccess ? 'Payment Successful!' : 'Payment Failed',
                style: AppTextStyles.headlineSmall.copyWith(
                  color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                  fontWeight: FontWeight.bold,
                ),
              ).animate().fadeIn(delay: 400.ms).slideY(begin: 0.2, end: 0),
              const SizedBox(height: 16),
              Text(
                isSuccess 
                    ? 'Your payment for Order #$orderId has been processed successfully. A receipt has been sent to your email.'
                    : 'We could not process your payment at this time. Please check your details and try again.',
                textAlign: TextAlign.center,
                style: AppTextStyles.bodyMedium.copyWith(
                  color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                ),
              ).animate().fadeIn(delay: 600.ms),
              const Spacer(),
              if (!isSuccess)
                LPButton(
label: 'Try Again',
                  onPressed: () => context.pop(),
                ),
              if (!isSuccess) const SizedBox(height: 16),
              LPButton(
label: isSuccess ? 'Back to Dashboard' : 'Cancel',
                style: !isSuccess ? LPButtonStyle.outlined : LPButtonStyle.primary,
                onPressed: () => context.go('/'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
