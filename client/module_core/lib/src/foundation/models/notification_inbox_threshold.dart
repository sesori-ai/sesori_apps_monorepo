import "package:freezed_annotation/freezed_annotation.dart";

/// The lowest question-page and To-do priority that still notifies this
/// device. The auth server stores it per device and filters on it.
@JsonEnum(valueField: "wireValue")
enum NotificationInboxThreshold({required final String wireValue}) {
  off(wireValue: "off"),
  urgent(wireValue: "urgent"),
  high(wireValue: "high"),
  normal(wireValue: "normal"),
  all(wireValue: "all"),
  // A value from a newer auth server. Shown as no choice; never sent.
  unknown(wireValue: "unknown"),
}
