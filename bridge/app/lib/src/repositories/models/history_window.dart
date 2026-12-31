/// Which stored messages a history read returns, oldest first.
sealed class const HistoryWindow();

/// The whole transcript: what an app that predates pagination asks for.
final class const HistoryWindowAll() extends HistoryWindow;

/// The newest [limit] messages ordered below [before], or below nothing when
/// [before] is null: one page.
final class const HistoryWindowNewest({required final int limit, required final int? before}) extends HistoryWindow;

/// Every message from [throughSeq] up to, but not including, [before]: the
/// load-through to a prompt the app has not loaded. [throughSeq] is lower than
/// [before].
final class const HistoryWindowThrough({required final int throughSeq, required final int before})
    extends HistoryWindow;

/// The [older] closest messages below sequence number [from] and the [newer]
/// closest ones from it on, whether or not they reach the newest message.
final class const HistoryWindowFrom({required final int from, required final int older, required final int newer})
    extends HistoryWindow;
