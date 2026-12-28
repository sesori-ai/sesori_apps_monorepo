import "package:sesori_persistence/sesori_persistence.dart";

import "../models/inbox_settled_section.dart";
import "../models/product_analytics/product_analytics_event.dart";

enum CoreSecretKey({@override required final String storageKey}) implements SecretStorageKey {
  /// The single room key of the unsigned handshake. It is only deleted now,
  /// once per launch, so a key a legacy handshake may have leaked is never
  /// resumed.
  // COMPATIBILITY 2026-12-14 (v2.0.0): v1.16 apps stored this key. Remove once no supported install upgrades
  // from v1.16.
  relayRoomKey(storageKey: "relay_room_key"),

  /// The per-bridge room-key records written after verified v2 handshakes.
  relayRoomKeyRecords(storageKey: "relay_room_key_records_v1"),

  /// The Ed25519 seed of this install's device key I_p. It survives logout:
  /// the next login enrolls the same key.
  deviceKeySeed(storageKey: "device_key_seed_v1"),
}

enum StringPreferenceKey({@override required final String storageKey}) implements StringPersistenceKey {
  appearanceMode(storageKey: "appearance_mode"),
  chatInputMode(storageKey: "chat_input_mode"),
  composerDrafts(storageKey: "composer_drafts_v1"),
  feedbackPrompt(storageKey: "feedback_prompt_v1"),
  founderCall(storageKey: "founder_call_v1"),
  notificationPreferencesDeviceId(storageKey: "notification_preferences_device_id_v1"),
  queuedMessages(storageKey: "queued_messages_v1"),
  targetBridgeId(storageKey: "target_bridge_id_v1"),
}

enum BoolPreferenceKey({@override required final String storageKey}) implements BoolPersistenceKey {
  hasRegisteredBridges(storageKey: "has_registered_bridges"),

  /// Whether Sesori's chat has opened on this install.
  sesoriChatOpened(storageKey: "sesori_chat_opened_v1"),
  dedicatedWorktree(storageKey: "new_session_dedicated_worktree_v1"),

  /// The developer switch for the Omnio voice test.
  voiceOmnioEnabled(storageKey: "voice_omnio_enabled_v1"),
}

final class const PluginPreferenceKey({required final String bridgeId}) implements StringPersistenceKey {
  static const prefix = "new_session_plugin_";

  @override
  String get storageKey => "$prefix${Uri.encodeComponent(bridgeId)}";
}

/// Whether the user has acted in the Sesori chat [sessionId] on this device,
/// which ends its opening there for good.
final class const SesoriOpeningDoneKey({required final String sessionId}) implements BoolPersistenceKey {
  static const prefix = "sesori_opening_done_v1:";

  @override
  String get storageKey => "$prefix${Uri.encodeComponent(sessionId)}";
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
