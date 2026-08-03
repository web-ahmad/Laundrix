// lib/features/notifications/data/supabase_notification_repository.dart

import 'package:supabase_flutter/supabase_flutter.dart';
import '../domain/entities/notification_entity.dart';
import '../domain/repositories/notification_repository.dart';

class SupabaseNotificationRepository implements NotificationRepository {
  final SupabaseClient _client;

  SupabaseNotificationRepository(this._client);

  // ── Watch (Realtime) ──────────────────────────────────────────────────────

  @override
  Stream<List<NotificationEntity>> watchNotifications(String userId) {
    return _client
        .from('notifications')
        .stream(primaryKey: ['id'])
        .eq('recipient_id', userId)
        .order('created_at', ascending: false)
        .limit(60)
        .map((rows) => rows.map(NotificationEntity.fromMap).toList());
  }

  // ── Fetch (one-shot) ─────────────────────────────────────────────────────

  @override
  Future<List<NotificationEntity>> fetchNotifications(String userId) async {
    final rows = await _client
        .from('notifications')
        .select()
        .eq('recipient_id', userId)
        .order('created_at', ascending: false)
        .limit(60);
    return rows.map(NotificationEntity.fromMap).toList();
  }

  // ── Mark Read ─────────────────────────────────────────────────────────────

  @override
  Future<void> markRead(String notificationId) async {
    await _client.from('notifications').update({
      'is_read': true,
      'read_at': DateTime.now().toIso8601String(),
    }).eq('id', notificationId);
  }

  @override
  Future<void> markAllRead(String userId) async {
    // DB function call — ek hi round-trip
    await _client.rpc('mark_all_notifications_read', params: {
      'p_recipient_id': userId,
    });
  }

  // ── Unread Count ──────────────────────────────────────────────────────────

  @override
  Future<int> getUnreadCount(String userId) async {
    final rows = await _client
        .from('notifications')
        .select()
        .eq('recipient_id', userId)
        .eq('is_read', false);
    return rows.length;
  }

  // ── Device Token ─────────────────────────────────────────────────────────

  @override
  Future<void> saveDeviceToken({
    required String userId,
    required String token,
    required String platform,
  }) async {
    await _client.from('device_tokens').upsert({
      'user_id':   userId,
      'fcm_token': token,
      'platform':  platform,
      'is_active': true,
      'updated_at': DateTime.now().toIso8601String(),
    }, onConflict: 'user_id, platform');
  }

  // ── Notification Settings ─────────────────────────────────────────────────

  @override
  Future<NotificationSettings?> fetchSettings({
    required String userId,
    required String businessId,
  }) async {
    final row = await _client
        .from('notification_settings')
        .select()
        .eq('user_id', userId)
        .eq('business_id', businessId)
        .maybeSingle();

    if (row == null) return null;
    return NotificationSettings.fromMap(row);
  }

  @override
  Future<void> saveSettings(NotificationSettings settings) async {
    await _client.from('notification_settings').upsert(
      settings.toMap(),
      onConflict: 'user_id, business_id',
    );
  }
}
