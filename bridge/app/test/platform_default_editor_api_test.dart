import 'dart:io';

import 'package:sesori_bridge/src/api/default_editor_api.dart';
import 'package:sesori_bridge/src/foundation/process_runner.dart';
import 'package:sesori_bridge_foundation/sesori_bridge_foundation.dart' show PlatformOs;
import 'package:test/test.dart';

class _FakeProcessRunner({
  required final Future<int> Function({required String executable, required List<String> arguments}) _handler,
}) implements ProcessRunner {
  @override
  void killRunning() {}
  @override
  Future<int> startDetached({
    required String executable,
    required List<String> arguments,
  }) => _handler(executable: executable, arguments: arguments);

  @override
  Future<ProcessResult> run({
    required String executable,
    required List<String> arguments,
    required Map<String, String>? environment,
    required String? workingDirectory,
    Duration timeout = const Duration(seconds: 15),
  }) => throw StateError('Default editor launchers must use startDetached');
}

void main() {
  for (final testCase in <({PlatformOs platform, List<String> command})>[
    (platform: PlatformOs.macos, command: ['open', '/tmp/example.txt']),
    (platform: PlatformOs.linux, command: ['xdg-open', '/tmp/example.txt']),
    (platform: PlatformOs.windows, command: ['rundll32', 'url.dll,FileProtocolHandler', '/tmp/example.txt']),
  ]) {
    test('${testCase.platform.name} opens file with platform command', () async {
      final calls = <List<String>>[];
      final api = DefaultEditorApi.forPlatform(
        platform: testCase.platform,
        processRunner: _FakeProcessRunner(
          handler: ({required executable, required arguments}) async {
            calls.add([executable, ...arguments]);
            return 1;
          },
        ),
      );

      await api.openFile(filePath: '/tmp/example.txt');

      expect(calls, [testCase.command]);
    });
  }

  test('Windows passes shell metacharacters as one argument', () async {
    final calls = <List<String>>[];
    final api = DefaultEditorApi.forPlatform(
      platform: PlatformOs.windows,
      processRunner: _FakeProcessRunner(
        handler: ({required executable, required arguments}) async {
          calls.add([executable, ...arguments]);
          return 0;
        },
      ),
    );

    await api.openFile(filePath: r'C:\tmp\report & del *.txt');

    expect(calls.single, ['rundll32', 'url.dll,FileProtocolHandler', r'C:\tmp\report & del *.txt']);
  });

  test('propagates command failures', () async {
    final api = DefaultEditorApi.forPlatform(
      platform: PlatformOs.macos,
      processRunner: _FakeProcessRunner(
        handler: ({required executable, required arguments}) async => throw const SocketException('boom'),
      ),
    );

    await expectLater(api.openFile(filePath: '/tmp/example.txt'), throwsA(isA<SocketException>()));
  });
}
