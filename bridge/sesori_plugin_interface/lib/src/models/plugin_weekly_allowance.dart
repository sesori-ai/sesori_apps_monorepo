/// How much of the computer login's weekly plan allowance is used.
class const PluginWeeklyAllowance({
  /// Share of the weekly allowance used, from 0 to 100.
  required final int usedPercent,

  /// When the weekly window resets; null when the harness did not say.
  required final DateTime? resetsAt,

  /// When the read that produced this reading started. Of two readings, the
  /// later start is the newer one, whichever finished last.
  required final DateTime readStartedAt,
});
