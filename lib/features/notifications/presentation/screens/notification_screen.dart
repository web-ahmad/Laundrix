// lib/features/notifications/presentation/screens/notification_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../domain/entities/notification_entity.dart';
import '../providers/notification_provider.dart';

class NotificationScreen extends ConsumerWidget {
  const NotificationScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final notificationsAsync = ref.watch(notificationsProvider);
    final actions = ref.watch(notificationActionsProvider);

    return Scaffold(
      backgroundColor: isDark ? AppColors.bgDark : AppColors.bgLight,
      appBar: AppBar(
        backgroundColor: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
        elevation: 0,
        title: Row(
          children: [
            Text(
              'Notifications',
              style: AppTextStyles.appBarTitle.copyWith(
                color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
              ),
            ),
            const SizedBox(width: 8),
            // Unread badge pill
            Consumer(builder: (context, ref, _) {
              final count = ref.watch(unreadCountProvider);
              if (count == 0) return const SizedBox.shrink();
              return AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.error,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  count > 99 ? '99+' : '$count',
                  style: AppTextStyles.badge.copyWith(color: Colors.white),
                ),
              );
            }),
          ],
        ),
        actions: [
          notificationsAsync.when(
            data: (list) {
              final hasUnread = list.any((n) => !n.isRead);
              if (!hasUnread) return const SizedBox.shrink();
              return TextButton.icon(
                onPressed: actions == null
                    ? null
                    : () async {
                        await actions.markAllRead();
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: const Text('Sab notifications read ho gaye ✓'),
                              backgroundColor: AppColors.success,
                              behavior: SnackBarBehavior.floating,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          );
                        }
                      },
                icon: const Icon(Icons.done_all_rounded, size: 18),
                label: const Text('Sab Read'),
                style: TextButton.styleFrom(foregroundColor: AppColors.primary),
              );
            },
            loading: () => const SizedBox.shrink(),
            error: (_, __) => const SizedBox.shrink(),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: notificationsAsync.when(
        loading: () => _buildShimmer(isDark),
        error: (e, _) => Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.wifi_off_rounded, size: 48,
                  color: isDark ? AppColors.textTertiaryDark : AppColors.textTertiaryLight),
              const SizedBox(height: 12),
              Text('Notifications load nahi ho sake',
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                  )),
            ],
          ),
        ),
        data: (notifications) {
          if (notifications.isEmpty) return _buildEmptyState(isDark);
          final grouped = _groupByDate(notifications);
          return ListView.builder(
            padding: const EdgeInsets.only(bottom: 24),
            itemCount: grouped.length,
            itemBuilder: (context, index) {
              final entry = grouped[index];
              if (entry is String) {
                // Date header
                return _buildDateHeader(entry, isDark);
              }
              final notif = entry as NotificationEntity;
              return _NotificationTile(
                key: ValueKey(notif.id),
                notification: notif,
                isDark: isDark,
                onDismiss: () => actions?.markRead(notif.id),
                delay: (index * 40).clamp(0, 400),
              );
            },
          );
        },
      ),
    );
  }

  // Groups notifications into [String (date header), NotificationEntity, ...] list
  List<dynamic> _groupByDate(List<NotificationEntity> notifications) {
    final result = <dynamic>[];
    String? currentGroup;

    for (final n in notifications) {
      final group = _dateGroup(n.createdAt);
      if (group != currentGroup) {
        result.add(group);
        currentGroup = group;
      }
      result.add(n);
    }
    return result;
  }

  String _dateGroup(DateTime dt) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    final d = DateTime(dt.year, dt.month, dt.day);

    if (d == today) return 'Aaj';
    if (d == yesterday) return 'Kal';
    if (today.difference(d).inDays < 7) {
      return DateFormat('EEEE', 'en').format(dt); // Monday, Tuesday...
    }
    return DateFormat('d MMM yyyy', 'en').format(dt);
  }

  Widget _buildDateHeader(String label, bool isDark) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
      child: Text(
        label,
        style: AppTextStyles.labelMedium.copyWith(
          color: isDark ? AppColors.textTertiaryDark : AppColors.textTertiaryLight,
          letterSpacing: 0.8,
        ),
      ),
    );
  }

  Widget _buildEmptyState(bool isDark) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 88,
            height: 88,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.08),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.notifications_none_rounded,
              size: 44,
              color: AppColors.primary,
            ),
          )
              .animate()
              .scale(duration: 500.ms, curve: Curves.elasticOut)
              .shimmer(duration: 1200.ms, delay: 600.ms),
          const SizedBox(height: 20),
          Text(
            'Koi notification nahi',
            style: AppTextStyles.titleMedium.copyWith(
              color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
            ),
          ).animate().fadeIn(delay: 200.ms),
          const SizedBox(height: 8),
          Text(
            'Order status badlne pe yahan update aayega',
            style: AppTextStyles.bodySmall.copyWith(
              color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
            ),
            textAlign: TextAlign.center,
          ).animate().fadeIn(delay: 350.ms),
        ],
      ),
    );
  }

  Widget _buildShimmer(bool isDark) {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: 6,
      itemBuilder: (_, i) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Container(
          height: 80,
          decoration: BoxDecoration(
            color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
            borderRadius: BorderRadius.circular(16),
          ),
        ).animate(onPlay: (c) => c.repeat()).shimmer(
              duration: 1500.ms,
              color: isDark
                  ? AppColors.surfaceDark2.withValues(alpha: 0.6)
                  : AppColors.surfaceLight2,
            ),
      ),
    );
  }
}

// ─── Notification Tile ────────────────────────────────────────────────────────

class _NotificationTile extends StatelessWidget {
  final NotificationEntity notification;
  final bool isDark;
  final VoidCallback? onDismiss;
  final int delay;

  const _NotificationTile({
    super.key,
    required this.notification,
    required this.isDark,
    this.onDismiss,
    this.delay = 0,
  });

  @override
  Widget build(BuildContext context) {
    final config = _notifConfig(notification.type);
    final isUnread = !notification.isRead;

    return Dismissible(
      key: ValueKey('dismiss-${notification.id}'),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 24),
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 10),
        decoration: BoxDecoration(
          color: AppColors.success.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.done_rounded, color: AppColors.success, size: 22),
            const SizedBox(height: 4),
            Text('Read', style: AppTextStyles.labelSmall.copyWith(color: AppColors.success)),
          ],
        ),
      ),
      onDismissed: (_) => onDismiss?.call(),
      child: Container(
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 10),
        decoration: BoxDecoration(
          color: isUnread
              ? config.color.withValues(alpha: 0.04)
              : (isDark ? AppColors.surfaceDark : AppColors.surfaceLight),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isUnread
                ? config.color.withValues(alpha: 0.25)
                : (isDark ? AppColors.borderDark : AppColors.borderLight),
            width: isUnread ? 1.5 : 1,
          ),
          boxShadow: isUnread
              ? [
                  BoxShadow(
                    color: config.color.withValues(alpha: 0.06),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  )
                ]
              : null,
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: onDismiss,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Icon container
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: config.color.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(config.icon, color: config.color, size: 22),
                  ),
                  const SizedBox(width: 12),

                  // Content
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                notification.title,
                                style: AppTextStyles.titleSmall.copyWith(
                                  color: isDark
                                      ? AppColors.textPrimaryDark
                                      : AppColors.textPrimaryLight,
                                  fontWeight: isUnread ? FontWeight.w700 : FontWeight.w600,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (isUnread) ...[
                              const SizedBox(width: 8),
                              Container(
                                width: 7,
                                height: 7,
                                decoration: BoxDecoration(
                                  color: config.color,
                                  shape: BoxShape.circle,
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          notification.body,
                          style: AppTextStyles.bodySmall.copyWith(
                            color: isDark
                                ? AppColors.textSecondaryDark
                                : AppColors.textSecondaryLight,
                            height: 1.45,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            // Type label chip
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 7, vertical: 2),
                              decoration: BoxDecoration(
                                color: config.color.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                notification.type.displayLabel,
                                style: AppTextStyles.badge.copyWith(
                                  color: config.color,
                                  fontSize: 10,
                                ),
                              ),
                            ),
                            const Spacer(),
                            Text(
                              _timeAgo(notification.createdAt),
                              style: AppTextStyles.labelSmall.copyWith(
                                color: isDark
                                    ? AppColors.textTertiaryDark
                                    : AppColors.textTertiaryLight,
                                fontSize: 10,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ).animate().fadeIn(delay: Duration(milliseconds: delay)).slideY(
            begin: 0.05,
            end: 0,
            duration: 350.ms,
            curve: Curves.easeOut,
          ),
    );
  }

  _NotifConfig _notifConfig(NotificationType type) {
    switch (type) {
      case NotificationType.orderReceived:
        return _NotifConfig(Icons.receipt_long_rounded, AppColors.primary);
      case NotificationType.washingStarted:
        return _NotifConfig(Icons.local_laundry_service_rounded, AppColors.statusWashing);
      case NotificationType.ironingStarted:
        return _NotifConfig(Icons.iron_rounded, AppColors.statusIroning);
      case NotificationType.readyForPickup:
        return _NotifConfig(Icons.check_circle_rounded, AppColors.success);
      case NotificationType.outForDelivery:
        return _NotifConfig(Icons.delivery_dining_rounded, AppColors.warning);
      case NotificationType.delivered:
        return _NotifConfig(Icons.done_all_rounded, AppColors.statusDelivered);
      case NotificationType.paymentReminder:
        return _NotifConfig(Icons.payments_rounded, AppColors.error);
      case NotificationType.lowStock:
        return _NotifConfig(Icons.inventory_2_rounded, AppColors.accent);
      case NotificationType.payrollPaid:
        return _NotifConfig(Icons.account_balance_wallet_rounded, AppColors.success);
      case NotificationType.birthdayGreet:
        return _NotifConfig(Icons.cake_rounded, AppColors.memberPlatinum);
      case NotificationType.system:
        return _NotifConfig(Icons.info_rounded, AppColors.info);
    }
  }

  String _timeAgo(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 1) return 'Abhi';
    if (diff.inMinutes < 60) return '${diff.inMinutes} min pehle';
    if (diff.inHours < 24) return '${diff.inHours} ghante pehle';
    if (diff.inDays == 1) return 'Kal';
    if (diff.inDays < 7) return '${diff.inDays} din pehle';
    return DateFormat('d MMM', 'en').format(dt);
  }
}

class _NotifConfig {
  final IconData icon;
  final Color color;
  const _NotifConfig(this.icon, this.color);
}
