/// Whether a plugin reports terminal quota interruptions of live turns that a
/// continuation can be scheduled on.
enum PluginQuotaReportingSupport() {
  /// It reports none, or only ones without a reset time.
  unavailable,

  /// Reporting depends on the provider and error shape. A reported interruption
  /// may still have no usable reset time.
  conditional,
}

/// The reset information attached to one terminal quota error.
sealed class const PluginQuotaReset();

final class const PluginQuotaResetUnknown() extends PluginQuotaReset;

/// An absolute UTC reset later than the interruption's original observation.
final class const PluginQuotaResetKnown({required final DateTime resetAt}) extends PluginQuotaReset;

/// Plugin-owned interpretation of a terminal quota error from the current turn.
///
/// The error identity must match the plugin's live and historical error message.
/// History replay, warnings and intermediate native retries must not emit this.
final class const PluginQuotaInterruption({
  required final String errorMessageId,
  required final DateTime observedAt,
  required final PluginQuotaReset reset,

  /// The model whose own limit ended the turn, as the harness names it. Other
  /// models still work then. Null when the whole login is out.
  required final String? limitedModel,
});
