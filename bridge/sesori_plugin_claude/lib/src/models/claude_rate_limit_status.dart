import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;

/// Whether the plan rate limit of a `rate_limit_event` frame lets requests through.
enum ClaudeRateLimitStatus() {
  allowed,
  allowedWarning,
  rejected,
  unknown;

  static ClaudeRateLimitStatus parse({required Object? raw}) {
    switch (raw) {
      case "allowed":
        return allowed;
      case "allowed_warning":
        return allowedWarning;
      case "rejected":
        return rejected;
      default:
        Log.w("[claude] the rate-limit status '$raw' is not one this bridge knows; not read as a used-up limit");
        return unknown;
    }
  }
}
