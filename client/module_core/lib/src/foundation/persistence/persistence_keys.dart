import "package:sesori_persistence/sesori_persistence.dart";

import "../models/inbox_settled_section.dart";
import "../models/product_analytics/product_analytics_event.dart";

enum CoreSecretKey({@override required final String storageKey}) implements SecretStorageKey {
  relayRoomKey(storageKey: "relay_room_key"),
}

enum StringPreferenceKey({@override required final String storageKey}) implements StringPersistenceKey {
  appearanceMode(storageKey: "appearance_mode"),
  chatInputMode(storageKey: "chat_input_mode"),
  feedbackPrompt(storageKey: "feedback_prompt_v1"),
  founderCall(storageKey: "founder_call_v1"),
  notificationPreferencesDeviceId(storageKey: "notification_preferences_device_id_v1"),
  targetBridgeId(storageKey: "target_bridge_id_v1"),
}

enum BoolPreferenceKey({@override required final String storageKey}) implements BoolPersistenceKey {
  hasRegisteredBridges(storageKey: "has_registered_bridges"),
  dedicatedWorktree(storageKey: "new_session_dedicated_worktree_v1"),
}

final class const PluginPreferenceKey({required final String bridgeId}) implements StringPersistenceKey {
  static const prefix = "new_session_plugin_";

  @override
  String get storageKey => "$prefix${Uri.encodeComponent(bridgeId)}";
}

/// The Sesori profile the user last opened on the computer [bridgeId].
final class const OpenSesoriProfileKey({required final String bridgeId}) implements StringPersistenceKey {
  static const prefix = "open_sesori_profile_v1:";

  @override
  String get storageKey => "$prefix${Uri.encodeComponent(bridgeId)}";
}

/// Whether the user unfolded [section] of profile [profileId]'s inbox on the
/// computer [bridgeId].
final class const InboxSettledExpandedKey({
  required final String bridgeId,
  required final String profileId,
  required final InboxSettledSection section,
}) implements BoolPersistenceKey {
  static const prefix = "inbox_settled_expanded_v1:";

  @override
  String get storageKey =>
      "$prefix${Uri.encodeComponent(bridgeId)}:${Uri.encodeComponent(profileId)}:${section.storageValue}";
}

/// Whether this installation reported [milestone] of Sesori's funnel.
final class const SesoriFunnelMilestoneKey({required final SesoriFunnelMilestone milestone})
    implements BoolPersistenceKey {
  static const prefix = "sesori_funnel_reported_v1:";

  @override
  String get storageKey => "$prefix${milestone.wireName}";
}

/// The prompt ids of the latest messages this installation sent in Sesori's
/// chat, per profile.
final class const SesoriChatPromptsKey() implements StringPersistenceKey {
  @override
  String get storageKey => "sesori_funnel_chat_prompts_v1";
}

final class const ProductAnalyticsPreferenceKey({required final String userId}) implements StringPersistenceKey {
  static const prefix = "product_analytics_preference_v1:";

  @override
  String get storageKey => "$prefix$userId";
}
