import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart" show SessionNoticeReference;
import "package:sesori_shared/sesori_shared.dart" show SesoriNotice;

/// What the bridge tells a session, once, on the user's behalf or about how
/// something it asked for ended: [summary] is the text the user sees,
/// addressed to them, and [guidance] is what the agent reads beside it.
/// [reference] names what the notice refers to, such as the agent page it
/// settles, so the user's line can reopen it. [detail] says what the notice
/// is about, for apps that show it as more than its summary line.
class const SessionNotice({
  required final String summary,
  required final String guidance,
  required final SessionNoticeReference? reference,
  required final SesoriNotice? detail,
});

/// A [SessionNotice] that [waitingAs] names when its agent can't be reached:
/// an id and what it is, such as "octo/app#12 (PR report)", or null for none.
class const NamedSessionNotice({
  required super.summary,
  required super.guidance,
  required super.reference,
  required super.detail,
  required final String? waitingAs,
}) extends SessionNotice;

/// A [SessionNotice] that a duty changed the work item [itemId]. While its
/// agent can't be reached, the work list says whether that still waits.
class const DutySessionNotice({
  required super.summary,
  required super.guidance,
  required super.reference,
  required super.detail,
  required final String itemId,
}) extends SessionNotice;
