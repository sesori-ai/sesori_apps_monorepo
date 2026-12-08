import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart" show SessionNoticeReference;

/// What the bridge tells a session, once, on the user's behalf or about how
/// something it asked for ended: [summary] is the text the user sees,
/// addressed to them, and [guidance] is what the agent reads beside it.
/// [reference] names what the notice refers to, such as the agent page it
/// settles, so the user's line can reopen it.
class const SessionNotice({
  required final String summary,
  required final String guidance,
  required final SessionNoticeReference? reference,
});
