import "dart:convert";
import "dart:math" as math;

import "package:injectable/injectable.dart";
import "package:sesori_persistence/sesori_persistence.dart";
import "package:sesori_shared/sesori_shared.dart" show jsonDecodeMap;

import "../foundation/models/product_analytics/product_analytics_event.dart";
import "../foundation/persistence/persistence_keys.dart";
import "../logging/logging.dart";
import "models/sesori_sent_chat_prompts.dart";

/// Remembers which of Sesori's funnel milestones this installation reported,
/// so each is reported once, and the prompts it sent in Sesori's chat. These
/// are ordinary device preferences and survive logout and upgrades, like the
/// attribution claims.
@lazySingleton
class SesoriFunnelStore({required final PersisterRepository _persister}) {
  /// How many of the latest prompts sent to each profile are kept.
  static const sentChatPromptsPerProfile = 50;

  Future<void> _promptWrites = Future.value();

  /// Whether [milestone] was reported. A failed read counts as reported: a
  /// lost funnel step is preferable to a duplicate.
  Future<bool> isReported({required SesoriFunnelMilestone milestone}) async {
    try {
      return await _persister.readBoolOrDefault(
        key: SesoriFunnelMilestoneKey(milestone: milestone),
        defaultValue: false,
      );
    } on Object catch (error, stackTrace) {
      logw("Failed to read a Sesori funnel milestone", error, stackTrace);
      return true;
    }
  }

  /// A failed write only risks reporting [milestone] again, so it is logged
  /// rather than surfaced.
  Future<void> markReported({required SesoriFunnelMilestone milestone}) async {
    try {
      await _persister.writeBool(key: SesoriFunnelMilestoneKey(milestone: milestone), value: true);
    } on Object catch (error, stackTrace) {
      logw("Failed to persist a Sesori funnel milestone", error, stackTrace);
    }
  }

  /// The prompt ids this installation sent in Sesori's chat, across
  /// profiles. A failed read counts as none: activation is better lost than
  /// claimed for a prompt sent elsewhere.
  Future<Set<String>> sentChatPromptIds() async {
    try {
      final prompts = await _readSentChatPrompts();
      return {for (final promptIds in prompts.promptIdsByProfile.values) ...promptIds};
    } on Object catch (error, stackTrace) {
      logw("Failed to read the prompts sent in Sesori's chat", error, stackTrace);
      return const {};
    }
  }

  /// Adds [promptId] to the prompts sent to the profile [profileKey], keeping
  /// its latest [sentChatPromptsPerProfile]. Additions run one at a time, so
  /// none overwrites another. When the saved prompts can't be read, nothing is
  /// written, so the other profiles' prompts are not replaced.
  Future<void> addSentChatPromptId({required String profileKey, required String promptId}) {
    final added = _promptWrites.then((_) async {
      try {
        final byProfile = (await _readSentChatPrompts()).promptIdsByProfile;
        final promptIds = [...?byProfile[profileKey], promptId];
        final kept = promptIds.skip(math.max(0, promptIds.length - sentChatPromptsPerProfile)).toList();
        final prompts = SesoriSentChatPrompts(promptIdsByProfile: {...byProfile, profileKey: kept});
        await _persister.writeString(key: const SesoriChatPromptsKey(), value: jsonEncode(prompts.toJson()));
      } on Object catch (error, stackTrace) {
        logw("Failed to persist a prompt sent in Sesori's chat", error, stackTrace);
      }
    });
    _promptWrites = added;
    return added;
  }

  /// The saved prompts, none when there are none yet or the saved value is not
  /// valid. Throws when the storage can't be read.
  Future<SesoriSentChatPrompts> _readSentChatPrompts() async {
    const none = SesoriSentChatPrompts(promptIdsByProfile: {});
    final value = await _persister.readString(key: const SesoriChatPromptsKey());
    if (value == null) return none;
    try {
      return SesoriSentChatPrompts.fromJson(jsonDecodeMap(value));
    } on Object catch (error, stackTrace) {
      logw("Discarding unreadable prompts sent in Sesori's chat", error, stackTrace);
      return none;
    }
  }
}
