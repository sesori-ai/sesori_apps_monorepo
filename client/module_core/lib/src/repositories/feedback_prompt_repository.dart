import "dart:math";

import "package:injectable/injectable.dart";

import "../api/feedback_prompt_config_api.dart";
import "../api/storage/feedback_prompt_storage.dart";
import "../foundation/models/feedback/feedback_prompt_config.dart";
import "../foundation/models/feedback/feedback_prompt_state.dart";
import "../foundation/platform/feedback_prompt_config_source.dart";

@lazySingleton
class FeedbackPromptRepository({
  required final FeedbackPromptConfigApi _configApi,
  required final FeedbackPromptStorage _storage,
}) {
  static const defaultInteractionThreshold = defaultFeedbackPromptInteractionThreshold;
  static const _minimumInteractionThreshold = 3;
  static const defaultCooldownDays = defaultFeedbackPromptCooldownDays;

  /// The remote rule: on unless the switch is off, with the defaults for any
  /// value that is missing or below one, and never fewer than three
  /// interactions.
  Future<FeedbackPromptConfig> readConfig() async {
    final values = await _configApi.fetchValues();
    if (values.enabled == false) return const FeedbackPromptDisabled();
    return FeedbackPromptEnabled(
      interactionThreshold: max(
        _minimumInteractionThreshold,
        _atLeastOne(value: values.interactionThreshold, fallback: defaultInteractionThreshold),
      ),
      cooldown: Duration(
        days: _atLeastOne(value: values.cooldownDays, fallback: defaultCooldownDays),
      ),
    );
  }

  /// This device's progress; a device that never stored any starts from zero.
  Future<FeedbackPromptState> readState() async =>
      await _storage.read() ?? const FeedbackPromptCounting(pointsBySession: {}, lastShownAt: null, lastUsedOn: null);

  Future<void> writeState({required FeedbackPromptState state}) => _storage.write(state: state);
}

int _atLeastOne({required int? value, required int fallback}) => value != null && value >= 1 ? value : fallback;
