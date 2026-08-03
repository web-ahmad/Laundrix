import 'package:flutter/material.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_text_styles.dart';

class SuperAdminReportsTab extends StatelessWidget {
  const SuperAdminReportsTab({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.analytics_rounded, size: 64, color: AppColors.textTertiaryLight.withValues(alpha: 0.3)),
          const SizedBox(height: 16),
          Text('Platform Reports', style: AppTextStyles.titleMedium),
          const SizedBox(height: 8),
          Text('Coming soon...', style: AppTextStyles.bodyMedium),
        ],
      ),
    );
  }
}

