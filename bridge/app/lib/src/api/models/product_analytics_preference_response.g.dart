// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'product_analytics_preference_response.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_ProductAnalyticsPreferenceResponse _$ProductAnalyticsPreferenceResponseFromJson(Map json) =>
    _ProductAnalyticsPreferenceResponse(
      preference: $enumDecode(
        _$ProductAnalyticsPreferenceEnumMap,
        json['preference'],
        unknownValue: ProductAnalyticsPreference.unknown,
      ),
    );

const _$ProductAnalyticsPreferenceEnumMap = {
  ProductAnalyticsPreference.enabled: 'enabled',
  ProductAnalyticsPreference.disabled: 'disabled',
  ProductAnalyticsPreference.unknown: 'unknown',
};
