import 'package:freezed_annotation/freezed_annotation.dart';

part 'subscription_plan_entity.freezed.dart';
part 'subscription_plan_entity.g.dart';

@freezed
class SubscriptionPlanEntity with _$SubscriptionPlanEntity {
  const factory SubscriptionPlanEntity({
    required String id,
    required String name,
    required double price,
    @Default('monthly') String billingCycle,
    @Default([]) List<String> features,
    @Default(true) bool isActive,
    DateTime? createdAt,
  }) = _SubscriptionPlanEntity;

  factory SubscriptionPlanEntity.fromJson(Map<String, dynamic> json) =>
      _$SubscriptionPlanEntityFromJson(json);
}
