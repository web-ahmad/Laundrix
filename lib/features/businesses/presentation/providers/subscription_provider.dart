import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../domain/entities/subscription_plan_entity.dart';

final subscriptionPlansProvider = FutureProvider.autoDispose<List<SubscriptionPlanEntity>>((ref) async {
  final res = await Supabase.instance.client
      .from('subscription_plans')
      .select()
      .order('price', ascending: true);
      
  return (res as List).map((e) => SubscriptionPlanEntity.fromJson(e)).toList();
});

class SubscriptionPlansNotifier extends StateNotifier<AsyncValue<void>> {
  SubscriptionPlansNotifier() : super(const AsyncValue.data(null));

  Future<void> addPlan(SubscriptionPlanEntity plan) async {
    state = const AsyncValue.loading();
    try {
      await Supabase.instance.client.from('subscription_plans').insert({
        'name': plan.name,
        'price': plan.price,
        'billing_cycle': plan.billingCycle,
        'features': plan.features,
        'is_active': plan.isActive,
      });
      state = const AsyncValue.data(null);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      rethrow;
    }
  }

  Future<void> updatePlan(SubscriptionPlanEntity plan) async {
    state = const AsyncValue.loading();
    try {
      await Supabase.instance.client.from('subscription_plans').update({
        'name': plan.name,
        'price': plan.price,
        'billing_cycle': plan.billingCycle,
        'features': plan.features,
        'is_active': plan.isActive,
      }).eq('id', plan.id);
      state = const AsyncValue.data(null);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      rethrow;
    }
  }
}

final subscriptionPlansNotifierProvider = StateNotifierProvider<SubscriptionPlansNotifier, AsyncValue<void>>((ref) {
  return SubscriptionPlansNotifier();
});
