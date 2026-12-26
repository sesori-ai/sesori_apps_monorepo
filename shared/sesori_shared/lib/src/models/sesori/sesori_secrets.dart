import "package:freezed_annotation/freezed_annotation.dart";

import "pending_page.dart";

part "sesori_secrets.freezed.dart";
part "sesori_secrets.g.dart";

/// `GET /secrets`: the secrets the bridge keeps, newest first. Never their
/// values: those stay on the computer.
@Freezed(fromJson: true, toJson: true)
sealed class SesoriSecretList with _$SesoriSecretList {
  const factory({required List<SesoriSecretSummary> secrets}) = _SesoriSecretList;

  factory fromJson(Map<String, dynamic> json) => _$SesoriSecretListFromJson(json);
}

/// One kept secret, as the user sees it in Settings › Secrets.
@Freezed(fromJson: true, toJson: true)
sealed class SesoriSecretSummary with _$SesoriSecretSummary {
  const factory({
    required String id,

    /// Its name, as the user sees it.
    required String title,

    /// What it is for; null when nobody wrote it.
    required String? note,
    @JsonKey(unknownEnumValue: PageSecretForm.unknown) required PageSecretForm form,
    @JsonKey(unknownEnumValue: PageSecretRetention.unknown) required PageSecretRetention retention,

    /// The name of the agent that asked for it; null when that agent is gone.
    required String? askedBy,

    /// UTC milliseconds.
    required int receivedAt,

    /// When the bridge deletes it, in UTC milliseconds; null for a secret kept
    /// until the user removes it.
    required int? expiresAt,

    /// When a run with it last started, in UTC milliseconds; null before the
    /// first.
    required int? lastUsedAt,

    /// Whether its runs go ahead without asking the user.
    required bool alwaysAllowed,
  }) = _SesoriSecretSummary;

  factory fromJson(Map<String, dynamic> json) => _$SesoriSecretSummaryFromJson(json);
}

/// `POST /secrets/remove`: deletes the secret [secretId] now and withdraws
/// its runs still waiting for approval. Succeeds when it is already gone.
@Freezed(fromJson: true, toJson: true)
sealed class RemoveSecretRequest with _$RemoveSecretRequest {
  const factory({required String secretId}) = _RemoveSecretRequest;

  factory fromJson(Map<String, dynamic> json) => _$RemoveSecretRequestFromJson(json);
}

/// `POST /secrets/update`: names the secret [secretId] [title] and sets its
/// [note], null for none. Succeeds when it is already gone.
@Freezed(fromJson: true, toJson: true)
sealed class UpdateSecretRequest with _$UpdateSecretRequest {
  /// The most characters of a secret's name.
  static const maxTitleLength = 200;

  /// The most characters of a secret's note.
  static const maxNoteLength = 1000;

  const factory({required String secretId, required String title, required String? note}) = _UpdateSecretRequest;

  factory fromJson(Map<String, dynamic> json) => _$UpdateSecretRequestFromJson(json);
}

/// `POST /secrets/always-allow`: sets whether runs with the secret [secretId]
/// go ahead without asking. Succeeds when it is already gone.
@Freezed(fromJson: true, toJson: true)
sealed class SetSecretAlwaysAllowedRequest with _$SetSecretAlwaysAllowedRequest {
  const factory({required String secretId, required bool alwaysAllowed}) = _SetSecretAlwaysAllowedRequest;

  factory fromJson(Map<String, dynamic> json) => _$SetSecretAlwaysAllowedRequestFromJson(json);
}
