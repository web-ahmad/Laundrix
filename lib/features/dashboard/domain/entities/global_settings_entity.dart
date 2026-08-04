import 'package:freezed_annotation/freezed_annotation.dart';

part 'global_settings_entity.freezed.dart';
part 'global_settings_entity.g.dart';

@freezed
class GlobalSettingsEntity with _$GlobalSettingsEntity {
  const factory GlobalSettingsEntity({
    required int id,
    String? appName,
    String? themeColor,
    String? logoUrl,
    String? stripeSecretKey,
    String? stripePublishableKey,
    String? jazzcashMerchantId,
    String? jazzcashPassword,
    String? smtpHost,
    String? smtpPort,
    String? smtpUser,
    String? smtpPass,
  }) = _GlobalSettingsEntity;

  factory GlobalSettingsEntity.fromJson(Map<String, dynamic> json) =>
      _$GlobalSettingsEntityFromJson(json);
}
