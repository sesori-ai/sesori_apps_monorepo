/// The remote rule for the rating prompt that opens by itself.
sealed class const FeedbackPromptConfig();

/// The master switch is off: the prompt never opens by itself. **Rate Sesori**
/// in Settings still works.
final class const FeedbackPromptDisabled() extends FeedbackPromptConfig;

/// The prompt opens right after the finished agent turn that brings the points
/// across sessions to [interactionThreshold], and no sooner than [cooldown]
/// after it last did.
final class const FeedbackPromptEnabled({
  required final int interactionThreshold,
  required final Duration cooldown,
}) extends FeedbackPromptConfig;
