import "package:meta/meta.dart";

/// A choice a prompt is sent with, which its harness can stop offering.
enum PromptPick() {
  model,
  effort,
  agent,
  command,
}

/// How a prompt send failed, as far as this client can tell.
@immutable
sealed class const PromptSendFailure() {
  /// The bridge answered with a client error, so the prompt did not run and
  /// the user may remove it. [reason] is the harness's explanation, written
  /// for the user, when it gave one.
  const factory rejected({required String? reason}) = RejectedPromptSend;

  /// A server error, timeout or lost response. The prompt may already have
  /// been accepted, so only a same-id Retry is safe.
  const factory uncertain() = UncertainPromptSend;

  /// The bridge refused the prompt because the harness no longer offers its
  /// [pick], so the prompt did not run and the user may remove it. The pick is
  /// never replaced for them: Retry sends with what the composer shows by then,
  /// and a gone command offers only Remove. [name] is what the app calls the
  /// pick.
  const factory pickUnavailable({required PromptPick pick, required String name}) = PickUnavailablePromptSend;

  /// The bridge refused an option the prompt names (agent, model, variant,
  /// fast mode or command) as one it no longer offers, so the prompt did not
  /// run. Only launch follow-ups receive it, and they resend their stored
  /// options, so a retry would be refused again and Remove is the only action.
  const factory optionsChanged() = OptionsChangedPromptSend;

  /// Another app on the computer holds the session open for writing (such as
  /// Codex Desktop), so the harness refused the prompt. Retry works once that
  /// app lets go of the session.
  const factory sessionOpenElsewhere() = SessionOpenElsewherePromptSend;

  /// The prompt was sent before the app closed or its harness stopped working,
  /// and neither the chat nor the computer's queue shows it. Not [canRetry]
  /// when it lost its attachments with the app, or when the bridge may have
  /// forgotten its id, so that a resend could run it twice. The bridge had
  /// [accepted] it when it answers that id without running it again.
  const factory notFound({required bool canRetry, required bool accepted}) = NotFoundPromptSend;

  /// Whether the prompt is known not to have run, so removing it is safe.
  bool get provesNotRun => switch (this) {
    RejectedPromptSend() ||
    PickUnavailablePromptSend() ||
    OptionsChangedPromptSend() ||
    SessionOpenElsewherePromptSend() ||
    NotFoundPromptSend() => true,
    UncertainPromptSend() => false,
  };
}

final class const RejectedPromptSend({required final String? reason}) extends PromptSendFailure {
  @override
  bool operator ==(Object other) => other is RejectedPromptSend && other.reason == reason;

  @override
  int get hashCode => Object.hash(runtimeType, reason);
}

final class const UncertainPromptSend() extends PromptSendFailure {
  @override
  bool operator ==(Object other) => other is UncertainPromptSend;

  @override
  int get hashCode => runtimeType.hashCode;
}

final class const PickUnavailablePromptSend({required final PromptPick pick, required final String name})
    extends PromptSendFailure {
  @override
  bool operator ==(Object other) => other is PickUnavailablePromptSend && other.pick == pick && other.name == name;

  @override
  int get hashCode => Object.hash(runtimeType, pick, name);
}

final class const OptionsChangedPromptSend() extends PromptSendFailure {
  @override
  bool operator ==(Object other) => other is OptionsChangedPromptSend;

  @override
  int get hashCode => runtimeType.hashCode;
}

final class const SessionOpenElsewherePromptSend() extends PromptSendFailure {
  @override
  bool operator ==(Object other) => other is SessionOpenElsewherePromptSend;

  @override
  int get hashCode => runtimeType.hashCode;
}

final class const NotFoundPromptSend({required final bool canRetry, required final bool accepted})
    extends PromptSendFailure {
  @override
  bool operator ==(Object other) =>
      other is NotFoundPromptSend && other.canRetry == canRetry && other.accepted == accepted;

  @override
  int get hashCode => Object.hash(runtimeType, canRetry, accepted);
}
