import "package:freezed_annotation/freezed_annotation.dart";

part "sesori_setup_request.freezed.dart";
part "sesori_setup_request.g.dart";

/// `POST /sesori/setup`: sets Sesori up on a computer with its first profile,
/// whose orchestrator runs on the harness [pluginId].
@Freezed(fromJson: true, toJson: true)
sealed class SesoriSetupRequest with _$SesoriSetupRequest {
  const factory({required String profileName, required String pluginId}) = _SesoriSetupRequest;

  factory fromJson(Map<String, dynamic> json) => _$SesoriSetupRequestFromJson(json);
}
