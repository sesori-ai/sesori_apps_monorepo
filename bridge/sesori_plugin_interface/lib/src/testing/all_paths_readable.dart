import "../host/path_access_guard.dart";

/// A [PathAccessGuard] for tests: every path can be read, as on Linux,
/// Windows, or macOS with Full Disk Access.
class const AllPathsReadable() implements PathAccessGuard {
  @override
  Future<bool> mayRead({required String path}) async => true;
}
