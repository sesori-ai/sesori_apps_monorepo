/// The messages of one conversation and direction that have waited too long
/// to reach their recipient: [count] of them, at least one, the oldest stored
/// at [oldestAt].
class const UndeliveredMessages({required final int count, required final DateTime oldestAt});
