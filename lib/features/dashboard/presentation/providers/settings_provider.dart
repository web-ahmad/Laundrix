import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../domain/entities/global_settings_entity.dart';

final globalSettingsProvider = FutureProvider.autoDispose<GlobalSettingsEntity?>((ref) async {
  final res = await Supabase.instance.client
      .from('global_settings')
      .select()
      .eq('id', 1)
      .maybeSingle();
      
  if (res == null) return null;
  return GlobalSettingsEntity.fromJson(res);
});

class GlobalSettingsNotifier extends StateNotifier<AsyncValue<void>> {
  GlobalSettingsNotifier() : super(const AsyncValue.data(null));

  Future<void> updateSettings(Map<String, dynamic> updates) async {
    state = const AsyncValue.loading();
    try {
      await Supabase.instance.client
          .from('global_settings')
          .update(updates)
          .eq('id', 1);
      state = const AsyncValue.data(null);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      rethrow;
    }
  }
}

final globalSettingsNotifierProvider = StateNotifierProvider<GlobalSettingsNotifier, AsyncValue<void>>((ref) {
  return GlobalSettingsNotifier();
});
