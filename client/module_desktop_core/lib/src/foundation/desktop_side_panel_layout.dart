import "package:freezed_annotation/freezed_annotation.dart";

part "desktop_side_panel_layout.freezed.dart";
part "desktop_side_panel_layout.g.dart";

/// The tabs of the side panel beside Sesori's chat, in their order.
enum DesktopSidePanelTab() {
  /// The question pages and To-dos that wait on the user.
  inbox,
  calendar,
  agents,

  /// Shows only once the profile has watched a pull request, so people who
  /// don't use Sesori for code never see it. Last, so its coming and going
  /// moves no other tab.
  pullRequests,
}

/// The user's choices for the side panel beside Sesori's chat. A window too
/// narrow for the panel hides it without changing them.
@Freezed()
sealed class DesktopSidePanelLayout with _$DesktopSidePanelLayout {
  const factory({
    @Default(360) double width,
    @Default(false) bool hidden,
    // A tab a later build stored and this one does not know opens the Inbox,
    // as do the Questions and To-dos tabs that earlier builds stored.
    @JsonKey(unknownEnumValue: DesktopSidePanelTab.inbox) @Default(DesktopSidePanelTab.inbox) DesktopSidePanelTab tab,
  }) = _DesktopSidePanelLayout;

  factory fromJson(Map<String, dynamic> json) => _$DesktopSidePanelLayoutFromJson(json);
}
