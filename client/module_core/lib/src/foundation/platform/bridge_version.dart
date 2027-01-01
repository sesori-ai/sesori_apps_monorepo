import "package:meta/meta.dart";

/// A bridge's reported version, compared by its numeric `major.minor.patch`
/// release triple.
///
/// Any pre-release or build suffix (e.g. `-internal.1556`) is ignored, so an
/// internal build of a release compares equal to that release: it carries the
/// same wire contract. Raw version strings stay in transport DTOs
/// ([HealthResponse.version]); callers map them here once with [tryParse].
@immutable
class const BridgeVersion({required final int major, required final int minor, required final int patch})
    implements Comparable<BridgeVersion> {
  /// The first bridge release whose "restart when idle" offer reports a
  /// loss-aware hold (populates `RestartWait`). Earlier bridges only wait a
  /// fixed 15 quiet minutes and never send `waitingFor`.
  static const BridgeVersion lossAwareRestart = BridgeVersion(major: 2, minor: 0, patch: 3);

  /// Parses a `X.Y.Z` version, ignoring any `-pre`/`+build` suffix on the
  /// patch. Null when the string isn't three dotted numbers.
  static BridgeVersion? tryParse(String version) {
    final segments = version.split(".");
    if (segments.length < 3) return null;
    final major = int.tryParse(segments[0]);
    final minor = int.tryParse(segments[1]);
    // The patch may carry a suffix ("3-internal.1556"); take its leading digits.
    final patchDigits = RegExp(r"^\d+").firstMatch(segments[2])?.group(0);
    final patch = patchDigits == null ? null : int.tryParse(patchDigits);
    if (major == null || minor == null || patch == null) return null;
    return BridgeVersion(major: major, minor: minor, patch: patch);
  }

  bool operator >=(BridgeVersion other) => compareTo(other) >= 0;

  @override
  int compareTo(BridgeVersion other) => switch (major.compareTo(other.major)) {
    0 => switch (minor.compareTo(other.minor)) {
      0 => patch.compareTo(other.patch),
      final result => result,
    },
    final result => result,
  };

  @override
  bool operator ==(Object other) =>
      other is BridgeVersion && other.major == major && other.minor == minor && other.patch == patch;

  @override
  int get hashCode => Object.hash(major, minor, patch);

  @override
  String toString() => "$major.$minor.$patch";
}
