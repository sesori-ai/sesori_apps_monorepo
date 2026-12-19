import "package:freezed_annotation/freezed_annotation.dart";

import "../../repositories/models/desktop_link_email_result.dart";

part "desktop_link_email_state.freezed.dart";

/// Where emailing the Sesori Desktop link stands on the connect screen.
@Freezed()
sealed class DesktopLinkEmailState with _$DesktopLinkEmailState {
  /// Nothing sent yet.
  const factory idle() = DesktopLinkEmailIdle;

  /// The request is under way; the button waits.
  const factory sending() = DesktopLinkEmailSending;

  /// The email went to [email].
  const factory sent({required String email}) = DesktopLinkEmailSentState;

  /// The email did not go out, for [reason].
  const factory notSent({required DesktopLinkEmailNotSentReason reason}) = DesktopLinkEmailNotSentState;
}
