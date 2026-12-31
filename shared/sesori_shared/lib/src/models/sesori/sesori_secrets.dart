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

    /// The names of the agents that may use it, the one that asked first.
    // COMPATIBILITY 2026-12-31 (v2.0.3): null from bridges up to 2.0.3; make it non-null once they are unsupported.
    required List<String>? usableBy,

    /// UTC milliseconds.
    required int receivedAt,

    /// When the bridge deletes it, in UTC milliseconds; null for a secret kept
    /// until the user removes it.
    required int? expiresAt,

    /// When a run with it last started, in UTC milliseconds; null before the
    /// first.
    required int? lastUsedAt,

    /// Whether its runs always go ahead without asking the user; false while
    /// they do so only for a time.
    required bool alwaysAllowed,

    /// Which of its runs go ahead without asking.
    // COMPATIBILITY 2026-12-31 (v2.0.3): null from bridges up to 2.0.3, which know only [alwaysAllowed] and no
    // `POST /secrets/allow-for-time`; make it non-null and drop [alwaysAllowed] once they are unsupported.
    required SesoriSecretPermission? permission,
  }) = _SesoriSecretSummary;

  factory fromJson(Map<String, dynamic> json) => _$SesoriSecretSummaryFromJson(json);
}

/// Which runs with a secret go ahead without asking the user.
@Freezed(unionKey: "type", fallbackUnion: "unknown", fromJson: true, toJson: true)
sealed class SesoriSecretPermission with _$SesoriSecretPermission {
  /// A permission this build does not know. Never shown as allowed.
  const factory unknown() = SesoriSecretPermissionUnknown;

  /// None: the user approves each. [endedAt] is when the last time they were
  /// allowed for ended, in UTC milliseconds; null when there was none.
  const factory ask({required int? endedAt}) = SesoriSecretAsks;

  /// Those of the agents in [times], never empty, until their time is up.
  const factory forTime({required List<SesoriSecretTime> times}) = SesoriSecretAllowedForTime;

  /// All of them.
  const factory always() = SesoriSecretAlwaysAllowed;

  factory fromJson(Map<String, dynamic> json) => _$SesoriSecretPermissionFromJson(json);
}

/// The agent named [agentName] may use a secret without asking [until] then,
/// in UTC milliseconds.
@Freezed(fromJson: true, toJson: true)
sealed class SesoriSecretTime with _$SesoriSecretTime {
  const factory({required String agentName, required int until}) = _SesoriSecretTime;

  factory fromJson(Map<String, dynamic> json) => _$SesoriSecretTimeFromJson(json);
}

/// `POST /secrets/remove`: deletes the secret [secretId] now and withdraws
/// its runs still waiting for approval. Succeeds when it is already gone.
@Freezed(fromJson: true, toJson: true)
sealed class RemoveSecretRequest with _$RemoveSecretRequest {
  const factory({required String secretId}) = _RemoveSecretRequest;

  factory fromJson(Map<String, dynamic> json) => _$RemoveSecretRequestFromJson(json);
}

/// `POST /secrets/update`: names the secret [secretId] [title] and sets its
/// [note], where null keeps what it has and an empty note takes it away.
/// Succeeds when it is already gone.
@Freezed(fromJson: true, toJson: true)
sealed class UpdateSecretRequest with _$UpdateSecretRequest {
  /// The most characters of a secret's name.
  static const maxTitleLength = 200;

  /// The most characters of a secret's note.
  static const maxNoteLength = 1000;

  /// What a name or note must not hold: controls but tab and newline, bidi
  /// controls, and zero-width characters but the joiner inside an emoji.
  static final RegExp hiddenCharacters = RegExp(
    r"[\u0000-\u0008\u000B-\u001F\u007F-\u009F\u200B\u200C\u200E\u200F\u202A-\u202E\u2060-\u2064\u2066-\u2069\uFEFF]"
    r"|(?<!\p{Extended_Pictographic}[\uFE0F\u{1F3FB}-\u{1F3FF}]?)\u200D"
    r"|\u200D(?!\p{Extended_Pictographic})",
    unicode: true,
  );

  const factory({required String secretId, required String? title, required String? note}) = _UpdateSecretRequest;

  factory fromJson(Map<String, dynamic> json) => _$UpdateSecretRequestFromJson(json);
}

/// `POST /secrets/always-allow`: sets whether runs with the secret [secretId]
/// go ahead without asking; when not, a time they were allowed for ends too.
/// Succeeds when it is already gone.
@Freezed(fromJson: true, toJson: true)
sealed class SetSecretAlwaysAllowedRequest with _$SetSecretAlwaysAllowedRequest {
  const factory({required String secretId, required bool alwaysAllowed}) = _SetSecretAlwaysAllowedRequest;

  factory fromJson(Map<String, dynamic> json) => _$SetSecretAlwaysAllowedRequestFromJson(json);
}

/// `POST /secrets/allow-for-time`: lets every agent that may use the secret
/// [secretId] do so without asking for [seconds] from now, at most
/// [maxSeconds] and never past the secret's own end. Succeeds when it is
/// already gone.
@Freezed(fromJson: true, toJson: true)
sealed class AllowSecretForTimeRequest with _$AllowSecretForTimeRequest {
  /// 30 days.
  static const maxSeconds = 30 * 24 * 60 * 60;

  const factory({required String secretId, required int seconds}) = _AllowSecretForTimeRequest;

  factory fromJson(Map<String, dynamic> json) => _$AllowSecretForTimeRequestFromJson(json);
}
