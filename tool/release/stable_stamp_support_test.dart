import 'dart:io';

/// Run with `dart tool/release/stable_stamp_support_test.dart` from the
/// repository root. It needs the tag [_legacyTag], and fails without it.
Future<void> main() async {
  await _test('a source with both files is stamped', () async {
    await _expectAnswer(source: await _tree(constant: true, stampTool: true), answer: 'stamp');
  });

  await _test('a source with both files and a staging tool that can stamp is stamped', () async {
    await _expectAnswer(
      source: await _tree(constant: true, stampTool: true),
      stagingTool: _currentStagingTool,
      answer: 'stamp',
    );
  });

  await _test('a source with neither file is legacy, whatever the staging tool supports', () async {
    final source = await _tree(constant: false, stampTool: false);
    await _expectAnswer(source: source, answer: 'legacy');
    await _expectAnswer(source: source, stagingTool: _currentStagingTool, answer: 'legacy');
    await _expectAnswer(source: source, stagingTool: await _oldStagingTool(), answer: 'legacy');
  });

  await _test('a source without the constant fails and names it', () async {
    await _expectFailure(
      source: await _tree(constant: false, stampTool: true),
      message: 'bridge_release.dart is missing',
    );
  });

  await _test('a source without the stamp tool fails and names it', () async {
    await _expectFailure(
      source: await _tree(constant: true, stampTool: false),
      message: 'stamp_stable_release.dart is missing',
    );
  });

  await _test('a staging tool that cannot stamp fails', () async {
    await _expectFailure(
      source: await _tree(constant: true, stampTool: true),
      stagingTool: await _oldStagingTool(),
      message: 'does not support --stable-release',
    );
  });

  await _test('a path that is not a product checkout fails instead of reading as legacy', () async {
    await _expectFailure(source: await _temporary.createTemp('empty'), message: 'No bridge source');
  });

  await _test('this checkout is stamped, by the bridge and both desktop jobs', () async {
    await _expectAnswer(source: Directory.current, answer: 'stamp');
    await _expectAnswer(source: Directory.current, stagingTool: _currentStagingTool, answer: 'stamp');
  });

  await _test('$_legacyTag, from before the stamp, is legacy with the current staging tool', () async {
    final source = await _temporary.createTemp('legacy');
    final archive = '${source.path}.tar';
    await _run('git', [
      'archive',
      '--output=$archive',
      _legacyTag,
      'bridge/app/tool',
      'bridge/sesori_bridge_foundation/lib',
      'client/desktop/tool',
    ]);
    await _run('tar', ['-xf', archive, '-C', source.path]);
    await _expectAnswer(source: source, answer: 'legacy');
    await _expectAnswer(source: source, stagingTool: _currentStagingTool, answer: 'legacy');
    await _expectAnswer(
      source: source,
      stagingTool: '${source.path}/client/desktop/tool/stage_desktop_bundle.dart',
      answer: 'legacy',
    );
  });

  _temporary.deleteSync(recursive: true);
  if (_failures.isEmpty) {
    stdout.writeln('All stable stamp support tests passed.');
    return;
  }
  _failures.forEach(stderr.writeln);
  exitCode = 1;
}

const _legacyTag = 'v2.0.0-internal.1472';
const _currentStagingTool = 'client/desktop/tool/stage_desktop_bundle.dart';

final Directory _temporary = Directory.systemTemp.createTempSync('stable-stamp-support-');
final List<String> _failures = [];

Future<void> _test(String name, Future<void> Function() body) async {
  try {
    await body();
  } on Object catch (error) {
    _failures.add('FAILED: $name\n  $error');
  }
}

Future<void> _expectAnswer({required Directory source, required String answer, String? stagingTool}) async {
  final result = await _check(source: source, stagingTool: stagingTool);
  if (result.exitCode != 0 || result.stdout != '$answer\n') {
    throw StateError('expected "$answer", got ${result.exitCode}: ${result.stdout}${result.stderr}');
  }
}

Future<void> _expectFailure({required Directory source, required String message, String? stagingTool}) async {
  final result = await _check(source: source, stagingTool: stagingTool);
  if (result.exitCode == 0 || result.stdout != '' || !'${result.stderr}'.contains(message)) {
    throw StateError('expected "$message", got ${result.exitCode}: ${result.stdout}${result.stderr}');
  }
}

Future<ProcessResult> _check({required Directory source, required String? stagingTool}) =>
    Process.run(Platform.resolvedExecutable, [
      'tool/release/stable_stamp_support.dart',
      '--source',
      source.path,
      if (stagingTool != null) ...['--staging-tool', stagingTool],
    ]);

Future<Directory> _tree({required bool constant, required bool stampTool}) async {
  final root = await _temporary.createTemp('source');
  await Directory('${root.path}/bridge/app').create(recursive: true);
  for (final path in [
    if (constant) 'bridge/sesori_bridge_foundation/lib/src/bridge_release.dart',
    if (stampTool) 'bridge/app/tool/stamp_stable_release.dart',
  ]) {
    await File('${root.path}/$path').create(recursive: true);
  }
  return root;
}

Future<String> _oldStagingTool() async {
  final tool = File('${(await _temporary.createTemp('tool')).path}/stage_desktop_bundle.dart');
  await tool.writeAsString('ArgParser()..addOption("channel");\n');
  return tool.path;
}

Future<void> _run(String executable, List<String> arguments) async {
  final result = await Process.run(executable, arguments);
  if (result.exitCode != 0) throw StateError('$executable ${arguments.join(' ')} failed: ${result.stderr}');
}
