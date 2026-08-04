// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'subscription_plan_entity.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$SubscriptionPlanEntityImpl _$$SubscriptionPlanEntityImplFromJson(
        Map<String, dynamic> json) =>
    _$SubscriptionPlanEntityImpl(
      id: json['id'] as String,
      name: json['name'] as String,
      price: (json['price'] as num).toDouble(),
      billingCycle: json['billingCycle'] as String? ?? 'monthly',
      features: (json['features'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          const [],
      isActive: json['isActive'] as bool? ?? true,
      createdAt: json['createdAt'] == null
          ? null
          : DateTime.parse(json['createdAt'] as String),
    );

Map<String, dynamic> _$$SubscriptionPlanEntityImplToJson(
        _$SubscriptionPlanEntityImpl instance) =>
    <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      'price': instance.price,
      'billingCycle': instance.billingCycle,
      'features': instance.features,
      'isActive': instance.isActive,
      'createdAt': instance.createdAt?.toIso8601String(),
    };
