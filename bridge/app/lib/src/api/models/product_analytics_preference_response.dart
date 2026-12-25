import "package:freezed_annotation/freezed_annotation.dart";

part "product_analytics_preference_response.freezed.dart";
part "product_analytics_preference_response.g.dart";

/// The account's product analytics choice. The auth server's
/// `ProductAnalyticsPreference` enum; `auth_server_analytics_contract_test.dart`
/// fails when the two differ.
enum ProductAnalyticsPreference() {
  enabled,
  disabled,

  /// A value this build doesn't know, so it can't tell whether analytics is
  /// allowed.
  unknown,
}

/// The part of the auth server's `GET /product-analytics/preference` reply the
/// bridge needs.
@Freezed(fromJson: true, toJson: false)
sealed class ProductAnalyticsPreferenceResponse with _$ProductAnalyticsPreferenceResponse {
  const factory({
    @JsonKey(unknownEnumValue: ProductAnalyticsPreference.unknown) required ProductAnalyticsPreference preference,
  }) = _ProductAnalyticsPreferenceResponse;

  factory fromJson(Map<String, dynamic> json) => _$ProductAnalyticsPreferenceResponseFromJson(json);
}
