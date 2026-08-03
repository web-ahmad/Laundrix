// lib/features/notifications/domain/repositories/notification_repository.dart

import '../entities/notification_entity.dart';

abstract class NotificationRepository {
  /// Supabase Realtime stream — naya notification aate hi update
  Stream<List<NotificationEntity>> watchNotifications(String userId);

  /// Single fetch (badge count ke liye polling fallback)
  Future<List<NotificationEntity>> fetchNotifications(String userId);

  /// Ek notification read mark karo
  Future<void> markRead(String notificationId);

  /// Sab unread read mark karo (DB function call)
  Future<void> markAllRead(String userId);

  /// Unread count (badge ke liye)
  Future<int> getUnreadCount(String userId);

  /// FCM device token save karo (Firebase baad mein)
  Future<void> saveDeviceToken({
    required String userId,
    required String token,
    required String platform,
  });

  /// Notification settings load karo
  Future<NotificationSettings?> fetchSettings({
    required String userId,
    required String businessId,
  });

  /// Notification settings save/upsert karo
  Future<void> saveSettings(NotificationSettings settings);
}
