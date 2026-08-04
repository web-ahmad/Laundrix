// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'global_settings_entity.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$GlobalSettingsEntityImpl _$$GlobalSettingsEntityImplFromJson(
        Map<String, dynamic> json) =>
    _$GlobalSettingsEntityImpl(
      id: (json['id'] as num).toInt(),
      appName: json['appName'] as String?,
      themeColor: json['themeColor'] as String?,
      logoUrl: json['logoUrl'] as String?,
      stripeSecretKey: json['stripeSecretKey'] as String?,
      stripePublishableKey: json['stripePublishableKey'] as String?,
      jazzcashMerchantId: json['jazzcashMerchantId'] as String?,
      jazzcashPassword: json['jazzcashPassword'] as String?,
      smtpHost: json['smtpHost'] as String?,
      smtpPort: json['smtpPort'] as String?,
      smtpUser: json['smtpUser'] as String?,
      smtpPass: json['smtpPass'] as String?,
    );

Map<String, dynamic> _$$GlobalSettingsEntityImplToJson(
        _$GlobalSettingsEntityImpl instance) =>
    <String, dynamic>{
      'id': instance.id,
      'appName': instance.appName,
      'themeColor': instance.themeColor,
      'logoUrl': instance.logoUrl,
      'stripeSecretKey': instance.stripeSecretKey,
      'stripePublishableKey': instance.stripePublishableKey,
      'jazzcashMerchantId': instance.jazzcashMerchantId,
      'jazzcashPassword': instance.jazzcashPassword,
      'smtpHost': instance.smtpHost,
      'smtpPort': instance.smtpPort,
      'smtpUser': instance.smtpUser,
      'smtpPass': instance.smtpPass,
    };
