import "package:sesori_shared/sesori_shared.dart" show SesoriNotice;

/// What the bridge tells a session, once, about how something it asked for
/// ended: [summary] is the line the user sees, addressed to them, and
/// [guidance] is what the agent reads beside it. [pageRequestId] names the
/// agent page the notice settles, so the user's line can reopen it.
/// [detail] says what the notice is about, for apps that show it as more than
/// its summary line.
class const SessionNotice({
  required final String summary,
  required final String guidance,
  required final String? pageRequestId,
  required final SesoriNotice? detail,
});
