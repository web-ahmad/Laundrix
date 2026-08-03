// lib/features/notifications/presentation/providers/notification_provider.dart

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/supabase_notification_repository.dart';
import '../../domain/entities/notification_entity.dart';
import '../../domain/repositories/notification_repository.dart';
import '../../../../features/auth/presentation/providers/auth_provider.dart';

// ── Repository ───────────────────────────────────────────────────────────────

final notificationRepoProvider = Provider<NotificationRepository>((ref) {
  final client = ref.watch(supabaseClientProvider);
  return SupabaseNotificationRepository(client);
});

// ── Real-time stream of notifications ────────────────────────────────────────

final notificationsProvider =
    StreamProvider.autoDispose<List<NotificationEntity>>((ref) {
  final user = ref.watch(currentUserProvider);
  if (user == null) return const Stream.empty();

  final repo = ref.watch(notificationRepoProvider);
  return repo.watchNotifications(user.id);
});

// ── Unread count (derived) ────────────────────────────────────────────────────

final unreadCountProvider = Provider.autoDispose<int>((ref) {
  final notifs = ref.watch(notificationsProvider);
  return notifs.when(
    data: (list) => list.where((n) => !n.isRead).length,
    loading: () => 0,
    error: (_, __) => 0,
  );
});

// ── Notification Settings ─────────────────────────────────────────────────────

final notificationSettingsProvider =
    FutureProvider.autoDispose<NotificationSettings?>((ref) async {
  final user = ref.watch(currentUserProvider);
  if (user == null) return null;

  final repo = ref.watch(notificationRepoProvider);
  return repo.fetchSettings(
    userId: user.id,
    businessId: user.businessId ?? '',
  );
});

// ── Actions Notifier ──────────────────────────────────────────────────────────

class NotificationActions {
  final NotificationRepository _repo;
  final String _userId;

  NotificationActions(this._repo, this._userId);

  Future<void> markRead(String notificationId) =>
      _repo.markRead(notificationId);

  Future<void> markAllRead() => _repo.markAllRead(_userId);

  Future<void> saveSettings(NotificationSettings settings) =>
      _repo.saveSettings(settings);
}

final notificationActionsProvider = Provider.autoDispose<NotificationActions?>((ref) {
  final user = ref.watch(currentUserProvider);
  if (user == null) return null;
  final repo = ref.watch(notificationRepoProvider);
  return NotificationActions(repo, user.id);
});

// ── Notification Settings Notifier (for UI state) ────────────────────────────

class NotificationSettingsNotifier
    extends StateNotifier<AsyncValue<NotificationSettings?>> {
  final NotificationRepository _repo;
  final String _userId;
  final String _businessId;

  NotificationSettingsNotifier(this._repo, this._userId, this._businessId)
      : super(const AsyncValue.loading()) {
    _load();
  }

  Future<void> _load() async {
    try {
      final settings = await _repo.fetchSettings(
        userId: _userId,
        businessId: _businessId,
      );
      state = AsyncValue.data(settings);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> update(NotificationSettings settings) async {
    state = AsyncValue.data(settings);
    await _repo.saveSettings(settings);
  }
}

final notificationSettingsNotifierProvider = StateNotifierProvider.autoDispose<
    NotificationSettingsNotifier, AsyncValue<NotificationSettings?>>((ref) {
  final user = ref.watch(currentUserProvider);
  final repo = ref.watch(notificationRepoProvider);
  return NotificationSettingsNotifier(
    repo,
    user?.id ?? '',
    user?.businessId ?? '',
  );
});
