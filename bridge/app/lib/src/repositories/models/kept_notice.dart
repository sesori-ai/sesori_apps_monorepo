import "package:freezed_annotation/freezed_annotation.dart";
import "package:sesori_shared/sesori_shared.dart";

part "kept_notice.freezed.dart";
part "kept_notice.g.dart";

/// What a kept notice is about: all a log or an error report says of it.
enum KeptNoticeKind() {
  page,
  secretRun,
  questionGuidance,
  taskApproval,
  wakeUpCommand,
  sideChatMerge,
  agentChange,
  dutyScript,
  agentOutage,
  missingTools,
  oneOffTask,
}

/// A `SessionNotice` as `KeptNoticeRepository` stores it until it is sent. It
/// can hold what a command with a secret printed, so it has no toString.
@Freezed(fromJson: true, toJson: true, copyWith: false, toStringOverride: false)
sealed class KeptNotice with _$KeptNotice {
  const factory({
    /// Whether it starts a turn of its own instead of joining a running one.
    required bool afterTurn,
    required String summary,
    required String guidance,
    required SesoriNotice? detail,

    required KeptNoticeReference? reference,

    /// The secret whose removal also takes this notice.
    required String? secretId,
  }) = _KeptNotice;

  factory fromJson(Map<String, dynamic> json) => _$KeptNoticeFromJson(json);
}

/// A `SessionNoticeReference` as [KeptNotice] stores it.
@Freezed(unionKey: "kind", fromJson: true, toJson: true, copyWith: false)
sealed class KeptNoticeReference with _$KeptNoticeReference {
  const factory page({required String requestId}) = KeptNoticePage;

  const factory sideChatMerge({required int exchangeCount}) = KeptNoticeSideChatMerge;

  factory fromJson(Map<String, dynamic> json) => _$KeptNoticeReferenceFromJson(json);
}
