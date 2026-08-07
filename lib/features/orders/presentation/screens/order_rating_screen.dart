import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/lp_button.dart';
import '../../../../shared/widgets/lp_text_field.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../customers/presentation/providers/customer_portal_provider.dart';

class OrderRatingScreen extends ConsumerStatefulWidget {
  final String orderId;
  const OrderRatingScreen({super.key, required this.orderId});

  @override
  ConsumerState<OrderRatingScreen> createState() => _OrderRatingScreenState();
}

class _OrderRatingScreenState extends ConsumerState<OrderRatingScreen> {
  int _rating = 0;
  bool _saving = false;
  final _reviewController = TextEditingController();

  @override
  void dispose() {
    _reviewController.dispose();
    super.dispose();
  }

  Future<void> _submitRating() async {
    if (_rating == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pehle rating chunein')),
      );
      return;
    }

    setState(() => _saving = true);

    // DB khud check karta hai ke order isi customer ka hai aur delivered ho
    // chuka hai — is liye yahan sirf nateeja dikhana hai.
    final error = await ref.read(customerOrderActionsProvider).rateOrder(
          orderId: widget.orderId,
          rating: _rating,
          review: _reviewController.text.trim().isEmpty
              ? null
              : _reviewController.text.trim(),
        );

    if (!mounted) return;
    setState(() => _saving = false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(error ?? 'Shukriya! Aap ki raye mil gayi.'),
        backgroundColor: error != null ? AppColors.error : AppColors.success,
        behavior: SnackBarBehavior.floating,
      ),
    );

    if (error == null) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(title: const Text('Rate Your Order')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.star_rounded, color: AppColors.primary, size: 64),
            ),
            const SizedBox(height: 24),
            Text(
              'Service kaisi rahi?',
              style: AppTextStyles.headlineSmall.copyWith(
                color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Aap ki raye se hum behtar hote hain',
              style: AppTextStyles.bodyMedium.copyWith(
                color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
              ),
            ),
            const SizedBox(height: 40),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(5, (index) {
                return IconButton(
                  onPressed: () => setState(() => _rating = index + 1),
                  icon: Icon(
                    index < _rating ? Icons.star_rounded : Icons.star_outline_rounded,
                    color: index < _rating ? AppColors.memberGold : AppColors.textTertiaryLight,
                    size: 48,
                  ),
                );
              }),
            ),
            const SizedBox(height: 40),
            LPTextField(
              controller: _reviewController,
              label: 'Add a Comment (Optional)',
              hint: 'Tell us about your experience...',
              maxLines: 4,
            ),
            const SizedBox(height: 40),
            SizedBox(
              width: double.infinity,
              child: LPButton(
                label: _saving ? 'Bheja ja raha hai...' : 'Feedback Bhejein',
                onPressed: _saving ? null : _submitRating,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
