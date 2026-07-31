import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';

class AIInsightsScreen extends StatelessWidget {
  const AIInsightsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            Icon(Icons.auto_awesome_rounded, color: AppColors.primary),
            SizedBox(width: 8),
            Text('AI Insights'),
          ],
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildInsightCard(
              context: context,
              title: 'Operational Efficiency',
              description: 'AI suggests increasing Ironing Staff on Tuesdays. Historical data shows a 35% spike in ironing volume on Tuesday afternoons.',
              icon: Icons.tips_and_updates_rounded,
              color: Colors.amber,
              delay: 100,
            ),
            const SizedBox(height: 16),
            _buildInsightCard(
              context: context,
              title: 'Sales Forecast (Next 7 Days)',
              description: 'Expected Revenue: Rs. 145,000\nTrend: +12% compared to last week.\nKey Driver: Upcoming holiday weekend.',
              icon: Icons.insights_rounded,
              color: AppColors.success,
              delay: 200,
            ),
            const SizedBox(height: 16),
            _buildInsightCard(
              context: context,
              title: 'Customer Churn Alert',
              description: '3 High-Value customers haven\'t ordered in 3 weeks. AI recommends sending a 20% discount promo code to re-engage them.',
              icon: Icons.warning_rounded,
              color: AppColors.error,
              delay: 300,
              actionText: 'Send Promo Code',
              onAction: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Promo codes sent successfully!')),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInsightCard({
    required BuildContext context,
    required String title,
    required String description,
    required IconData icon,
    required Color color,
    required int delay,
    String? actionText,
    VoidCallback? onAction,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: color),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  style: AppTextStyles.titleMedium.copyWith(
                    color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const Icon(Icons.auto_awesome_rounded, color: AppColors.primary, size: 16),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            description,
            style: AppTextStyles.bodyMedium.copyWith(
              color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
              height: 1.5,
            ),
          ),
          if (actionText != null && onAction != null) ...[
            const SizedBox(height: 16),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: onAction,
                icon: Icon(Icons.send_rounded, color: color, size: 18),
                label: Text(actionText, style: TextStyle(color: color)),
                style: TextButton.styleFrom(
                  backgroundColor: color.withValues(alpha: 0.1),
                ),
              ),
            ),
          ],
        ],
      ),
    ).animate().fadeIn(delay: Duration(milliseconds: delay)).slideY(begin: 0.1, end: 0);
  }
}
