import "package:bloc/bloc.dart";

import "../../repositories/models/desktop_link_email_result.dart";
import "../../services/desktop_link_email_service.dart";
import "desktop_link_email_state.dart";

/// Drives the connect screen's "Email me the link" action.
class DesktopLinkEmailCubit({required final DesktopLinkEmailService _service}) extends Cubit<DesktopLinkEmailState> {
  this : super(const DesktopLinkEmailState.idle());

  Future<void> send() async {
    if (state is DesktopLinkEmailSending) return;
    emit(const DesktopLinkEmailState.sending());
    final result = await _service.send();
    if (isClosed) return;
    emit(switch (result) {
      DesktopLinkEmailSent(:final email) => DesktopLinkEmailState.sent(email: email),
      DesktopLinkEmailNotSent(:final reason) => DesktopLinkEmailState.notSent(reason: reason),
      // The service reported it; to the user it is a send that failed.
      DesktopLinkEmailUnexpected() => const DesktopLinkEmailState.notSent(
        reason: DesktopLinkEmailNotSentReason.sendFailed,
      ),
    });
  }
}
