/// A supervised bridge crash as sent to the crash sweep: the error's runtime
/// type only, since its message can contain secret-derived text.
final class const BridgeCrash({required final String type}) implements Exception {
  @override
  String toString() => "BridgeCrash: $type";
}
