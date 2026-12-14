import "package:freezed_annotation/freezed_annotation.dart";

part "sesori_setup_request.freezed.dart";
part "sesori_setup_request.g.dart";

/// `POST /sesori/setup`, which sets Sesori up on a computer with its first
/// profile, and `POST /sesori/profiles`, which adds a further, empty one. The
/// new profile's orchestrator runs on the harness [pluginId].
@Freezed(fromJson: true, toJson: true)
sealed class SesoriSetupRequest with _$SesoriSetupRequest {
  const factory({
    required String profileName,
    required String pluginId,

    /// The added harness account the orchestrator runs on, or null for the
    /// computer's own login.
    // COMPATIBILITY 2026-12-14 (v2.0.0): Apps before harness accounts omit
    // accountId, which reads as null: the orchestrator runs on the computer's
    // own login, as before. Nothing to remove, since null keeps that meaning.
    required String? accountId,
  }) = _SesoriSetupRequest;

  factory fromJson(Map<String, dynamic> json) => _$SesoriSetupRequestFromJson(json);
}
