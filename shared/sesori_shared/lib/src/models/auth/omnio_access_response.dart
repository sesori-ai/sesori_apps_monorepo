import "package:freezed_annotation/freezed_annotation.dart";

part "omnio_access_response.freezed.dart";
part "omnio_access_response.g.dart";

/// Response of `GET /voice/omnio/access`: whether the account may use the
/// Omnio voice test, which shows its developer switch.
@Freezed(fromJson: true, toJson: true)
sealed class OmnioAccessResponse with _$OmnioAccessResponse {
  const factory({
    required bool allowed,
  }) = _OmnioAccessResponse;

  factory fromJson(Map<String, dynamic> json) => _$OmnioAccessResponseFromJson(json);
}
