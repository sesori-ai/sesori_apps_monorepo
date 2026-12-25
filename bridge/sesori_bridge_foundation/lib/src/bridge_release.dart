/// Whether this build is a stable release, the only kind that may send
/// `harness_turn_usage`.
///
/// Only the stable release jobs set it, by running
/// `bridge/app/tool/stamp_stable_release.dart` before they compile. It is never
/// committed as true. The tool rewrites this line, so keep its shape.
const bool bridgeStableRelease = false;
