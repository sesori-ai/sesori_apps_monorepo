// Checks the release-body cap in generate_release_notes.dart. Like the
// generator, it needs no packages: run it with
// `dart tool/generate_release_notes_test.dart`; it exits non-zero on failure.

import 'dart:io';

import 'generate_release_notes.dart';

const String _compareUrl = 'https://github.com/owner/repo/compare/v1.0.0...v2.0.0-internal.7';

final List<String> _failures = [];

void _expect({required bool condition, required String description}) {
  if (!condition) {
    _failures.add(description);
  }
}

// Mirrors the generator's layout: per-section "- " lines, then the "* " list.
// The emoji makes each line longer in UTF-16 code units than in characters.
String _notesWith({required int entryCount}) {
  final buffer = StringBuffer('## What\'s Changed\n\n### App\n\n#### Changed\n');
  for (var number = 1; number <= entryCount; number++) {
    buffer.writeln('- 🌱 Keep release notes under the limit, entry $number (#$number)');
  }
  buffer.write('\n### All PRs merged\n');
  for (var number = 1; number <= entryCount; number++) {
    buffer.writeln(
      '* 🌱 Keep release notes under the limit, entry $number by @dev in https://github.com/owner/repo/pull/$number',
    );
  }
  buffer.write('\n**Full Changelog**: $_compareUrl\n');
  return buffer.toString();
}

int _entryLineCount({required String text}) =>
    text.split('\n').where((line) => line.startsWith('- ') || line.startsWith('* ')).length;

void _testLargeNotesAreCutAtAnEntry() {
  final notes = _notesWith(entryCount: 2000);
  _expect(condition: notes.length > releaseNotesMaxLength, description: 'fixture must exceed the cap');

  final fitted = fitReleaseNotes(notes: notes, compareUrl: _compareUrl, maxLength: releaseNotesMaxLength);
  _expect(condition: fitted.length <= releaseNotesMaxLength, description: 'fitted notes stay within the cap');

  final omissionIndex = fitted.lastIndexOf('\n\n');
  final kept = fitted.substring(0, omissionIndex + 1);
  final footer = fitted.substring(omissionIndex + 1);
  _expect(condition: notes.startsWith(kept), description: 'kept part is an unchanged prefix of the notes');
  _expect(condition: kept.endsWith('\n'), description: 'cut lands on a line boundary');

  final omitted = _entryLineCount(text: notes) - _entryLineCount(text: kept);
  _expect(condition: omitted > 0, description: 'some entries are left out');
  _expect(
    condition: footer == releaseNotesOmissionLine(omitted: omitted, compareUrl: _compareUrl),
    description: 'footer names the $omitted left-out entries and the compare link, got: $footer',
  );
  _expect(condition: footer.contains('$omitted'), description: 'footer states the omitted count');
  _expect(condition: footer.contains(_compareUrl), description: 'footer links the full compare view');
}

void _testSmallNotesStayUnchanged() {
  final notes = _notesWith(entryCount: 5);
  final fitted = fitReleaseNotes(notes: notes, compareUrl: _compareUrl, maxLength: releaseNotesMaxLength);
  _expect(condition: fitted == notes, description: 'notes under the cap are returned unchanged');
}

void main() {
  _testLargeNotesAreCutAtAnEntry();
  _testSmallNotesStayUnchanged();
  if (_failures.isEmpty) {
    stdout.writeln('All release notes checks passed.');
    return;
  }
  for (final failure in _failures) {
    stderr.writeln('FAIL: $failure');
  }
  exitCode = 1;
}
