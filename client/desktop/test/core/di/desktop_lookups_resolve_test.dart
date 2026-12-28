import "dart:io";

import "package:flutter_test/flutter_test.dart";

/// Shared modules register services whose platform parts each shell supplies.
/// Injectable does not fail the build when desktop lacks one, so the page that
/// looks the service up breaks when it opens. This follows the generated
/// registrations instead of building the services, which would start them.
void main() {
  test("everything the desktop shell looks up has all its parts registered", () {
    final generated = RegExp(r"^    gh\.\w+<\s*_i\d+\.(\w+)", multiLine: true);
    final needs = <String, Set<String>>{};
    for (final module in [
      "desktop/lib/core",
      "module_persistence/lib/src",
      "module_auth/lib/src",
      "module_core/lib/src",
      "module_desktop_core/lib/src",
    ]) {
      final source = File("../$module/di/injection.config.dart").readAsStringSync();
      final starts = generated.allMatches(source).toList();
      for (final (index, start) in starts.indexed) {
        final end = index + 1 < starts.length ? starts[index + 1].start : source.length;
        needs[start.group(1) ?? fail("no type")] = {
          for (final need in RegExp(r"gh<\s*_i\d+\.(\w+)").allMatches(source.substring(start.start, end)))
            need.group(1) ?? fail("no type"),
        };
      }
    }
    for (final byHand in RegExp(r"getIt\.register\w+<(\w+)>").allMatches(
      File("lib/core/di/injection.dart").readAsStringSync(),
    )) {
      needs[byHand.group(1) ?? fail("no type")] = const {};
    }

    // The part missing under [type], or `null` when it can be built.
    String? missingUnder({required String type, required Set<String> path}) {
      final parts = needs[type];
      if (parts == null) return type;
      if (path.contains(type)) return null;
      for (final part in parts) {
        final missing = missingUnder(type: part, path: {...path, type});
        if (missing != null) return missing;
      }
      return null;
    }

    final lookups = {
      for (final file in Directory("lib").listSync(recursive: true).whereType<File>())
        if (file.path.endsWith(".dart"))
          // Two letters or more: a comment writes `getIt<T>()`.
          for (final lookup in RegExp(r"getIt(?:\.call)?<(\w{2,})>").allMatches(file.readAsStringSync()))
            lookup.group(1) ?? fail("no type"),
    };
    expect(lookups, contains("IssueReportService"));
    expect({
      for (final type in lookups) type: ?missingUnder(type: type, path: const {}),
    }, isEmpty);
  });
}
