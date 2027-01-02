import "package:flutter/services.dart";
import "package:injectable/injectable.dart";

/// The one group the app's Android notifications are in (`NotificationGroup.kt`).
@lazySingleton
class const AndroidNotificationGroupClient() {
  static const _channel = MethodChannel("com.sesori.app/notification-group");

  /// The id of the group's folded entry, same as in `NotificationGroup.kt`.
  static const summaryId = -1;

  /// Moves the notification just shown as [id] into the group.
  Future<void> add({required int id, required String? bridgeId, required String? profileId}) =>
      _channel.invokeMethod<void>("add", {"id": id, "bridgeId": bridgeId, "profileId": profileId});

  /// The computer and profile of the newest notification in the group; null
  /// for what it doesn't name.
  Future<({String? bridgeId, String? profileId})> newest() async {
    final newest = await _channel.invokeMapMethod<String, String?>("newest");
    return (bridgeId: newest?["bridgeId"], profileId: newest?["profileId"]);
  }

  /// Dismisses the notification sent or shown under [number], and the folded
  /// entry with the last one.
  Future<void> clear({required int number}) => _channel.invokeMethod<void>("clear", number);
}
