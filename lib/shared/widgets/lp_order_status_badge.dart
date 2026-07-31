// lib/shared/widgets/lp_order_status_badge.dart

import 'package:flutter/material.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';

class LPOrderStatusBadge extends StatelessWidget {
  final String status;
  final bool showIcon;
  final bool large;

  const LPOrderStatusBadge({
    super.key,
    required this.status,
    this.showIcon = true,
    this.large = false,
  });

  @override
  Widget build(BuildContext context) {
    final color = _getColor();
    final icon = _getIcon();
    final label = _getLabel();

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: large ? 12 : 8,
        vertical: large ? 6 : 4,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(large ? 10 : 6),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showIcon) ...[
            Icon(icon, size: large ? 14 : 10, color: color),
            SizedBox(width: large ? 6 : 4),
          ],
          Text(
            label,
            style: (large ? AppTextStyles.labelMedium : AppTextStyles.badge).copyWith(
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Color _getColor() {
    switch (status) {
      case AppConstants.statusPending:
        return AppColors.statusPending;
      case AppConstants.statusWashing:
        return AppColors.statusWashing;
      case AppConstants.statusDrying:
        return AppColors.statusDrying;
      case AppConstants.statusIroning:
        return AppColors.statusIroning;
      case AppConstants.statusPacking:
        return AppColors.statusPacking;
      case AppConstants.statusReady:
        return AppColors.statusReady;
      case AppConstants.statusOutForDelivery:
        return AppColors.info;
      case AppConstants.statusDelivered:
        return AppColors.statusDelivered;
      case AppConstants.statusCancelled:
        return AppColors.statusCancelled;
      default:
        return AppColors.textTertiaryLight;
    }
  }

  IconData _getIcon() {
    switch (status) {
      case AppConstants.statusPending:
        return Icons.hourglass_empty_rounded;
      case AppConstants.statusWashing:
        return Icons.water_drop_outlined;
      case AppConstants.statusDrying:
        return Icons.air_rounded;
      case AppConstants.statusIroning:
        return Icons.iron_outlined;
      case AppConstants.statusPacking:
        return Icons.inventory_2_outlined;
      case AppConstants.statusReady:
        return Icons.check_circle_outline;
      case AppConstants.statusOutForDelivery:
        return Icons.local_shipping_outlined;
      case AppConstants.statusDelivered:
        return Icons.done_all_rounded;
      case AppConstants.statusCancelled:
        return Icons.cancel_outlined;
      default:
        return Icons.circle_outlined;
    }
  }

  String _getLabel() {
    switch (status) {
      case AppConstants.statusPending:
        return 'Pending';
      case AppConstants.statusWashing:
        return 'Washing';
      case AppConstants.statusDrying:
        return 'Drying';
      case AppConstants.statusIroning:
        return 'Ironing';
      case AppConstants.statusPacking:
        return 'Packing';
      case AppConstants.statusReady:
        return 'Ready';
      case AppConstants.statusOutForDelivery:
        return 'Out for Delivery';
      case AppConstants.statusDelivered:
        return 'Delivered';
      case AppConstants.statusCancelled:
        return 'Cancelled';
      default:
        return status;
    }
  }
}

class LPMembershipBadge extends StatelessWidget {
  final String tier;

  const LPMembershipBadge({super.key, required this.tier});

  @override
  Widget build(BuildContext context) {
    Color color;
    IconData icon;
    switch (tier.toLowerCase()) {
      case 'gold':
        color = AppColors.memberGold;
        icon = Icons.star_rounded;
        break;
      case 'platinum':
        color = AppColors.memberPlatinum;
        icon = Icons.diamond_rounded;
        break;
      default:
        color = AppColors.memberSilver;
        icon = Icons.workspace_premium_rounded;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [color.withValues(alpha: 0.8), color],
        ),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 10, color: Colors.white),
          const SizedBox(width: 4),
          Text(
            tier,
            style: AppTextStyles.badge.copyWith(color: Colors.white),
          ),
        ],
      ),
    );
  }
}

class LPPriorityBadge extends StatelessWidget {
  final String priority;

  const LPPriorityBadge({super.key, required this.priority});

  @override
  Widget build(BuildContext context) {
    Color color;
    switch (priority.toLowerCase()) {
      case 'express':
        color = AppColors.warning;
        break;
      case 'urgent':
        color = AppColors.error;
        break;
      default:
        color = AppColors.success;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.bolt_rounded, size: 10, color: color),
          const SizedBox(width: 4),
          Text(
            priority,
            style: AppTextStyles.badge.copyWith(color: color),
          ),
        ],
      ),
    );
  }
}
