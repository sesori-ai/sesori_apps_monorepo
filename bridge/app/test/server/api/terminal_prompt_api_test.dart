import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:sesori_bridge/src/server/api/terminal_prompt_api.dart';
import 'package:test/test.dart';

void main() {
  group('TerminalPromptApi', () {
    test('interactivity reflects the terminal handles', () {
      final api = TerminalPromptApi(
        stdin: stdin,
        stdout: stdout,
      );

      expect(api.isInteractive, equals(stdin.hasTerminal && stdout.hasTerminal));
    });

    group('readLineUnlessCancelled', () {
      late _FakeStdin input;
      late _FakeStdout output;
      late TerminalPromptApi api;

      setUp(() {
        input = _FakeStdin();
        output = _FakeStdout();
        api = TerminalPromptApi(stdin: input, stdout: output);
      });

      test('returns the typed line and stops reading', () async {
        final line = api.readLineUnlessCancelled(message: 'Open? [y/N]', cancel: Completer<void>().future);
        input.type('y\n');

        expect(await line, 'y');
        expect(output.text, 'Open? [y/N]');
        expect(input.hasListener, isFalse);
      });

      test('returns null at EOF', () async {
        final line = api.readLineUnlessCancelled(message: 'Open? [y/N]', cancel: Completer<void>().future);
        await input.close();

        expect(await line, isNull);
      });

      test('cancel ends the wait without any input and stops reading', () async {
        final cancel = Completer<void>();
        final line = api.readLineUnlessCancelled(message: 'Open? [y/N]', cancel: cancel.future);
        await Future<void>.delayed(Duration.zero);
        expect(input.hasListener, isTrue);

        cancel.complete();

        expect(await line, isNull);
        expect(input.hasListener, isFalse);
        expect(output.text, 'Open? [y/N]\n');
      });
    });

    group('readLine', () {
      test('a hidden answer ends its line and brings the echo back', () async {
        final input = _FakeStdin()..nextLine = 'secret';
        final output = _FakeStdout();
        final api = TerminalPromptApi(stdin: input, stdout: output);

        expect(await api.readLine(message: 'Password: ', disableEcho: true), 'secret');
        expect(output.text, 'Password: \n');
        expect(input.echoWhileReading, isFalse);
        expect(input.echoMode, isTrue);
      });

      test('Ctrl+C ends the program while it waits, and after an answer too', () async {
        Future<Process> ask() async => await Process.start(Platform.resolvedExecutable, [
          '--packages=${(await Isolate.packageConfig)?.toFilePath()}',
          'test/server/api/terminal_prompt_program.dart',
        ]);

        final waiting = await ask();
        addTearDown(waiting.kill);
        final question = waiting.stdout.transform(utf8.decoder).asBroadcastStream();
        await question.firstWhere((text) => text.contains('Email: '));
        waiting.kill(ProcessSignal.sigint);
        expect(await waiting.exitCode, 130);
        expect(await waiting.stderr.transform(utf8.decoder).join(), isEmpty);

        final answered = await ask();
        addTearDown(answered.kill);
        final output = answered.stdout.transform(utf8.decoder).asBroadcastStream();
        answered.stdin.writeln('a');
        await output.firstWhere((text) => text.contains('answered'));
        answered.kill(ProcessSignal.sigint);
        expect(await answered.exitCode, -ProcessSignal.sigint.signalNumber);
      }, skip: Platform.isWindows ? 'needs POSIX signals' : null);
    });
  });
}

class _FakeStdin() extends Stream<List<int>> implements Stdin {
  final StreamController<List<int>> _controller = StreamController<List<int>>();

  String? nextLine;
  bool? echoWhileReading;

  @override
  bool echoMode = true;

  @override
  String? readLineSync({Encoding encoding = systemEncoding, bool retainNewlines = false}) {
    echoWhileReading = echoMode;
    return nextLine;
  }

  bool get hasListener => _controller.hasListener;

  void type(String text) => _controller.add(utf8.encode(text));

  Future<void> close() => _controller.close();

  @override
  StreamSubscription<List<int>> listen(
    void Function(List<int> event)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) => _controller.stream.listen(onData, onError: onError, onDone: onDone, cancelOnError: cancelOnError);

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError('not used here');
}

class _FakeStdout() implements Stdout {
  final StringBuffer _buffer = StringBuffer();

  String get text => _buffer.toString();

  @override
  void write(Object? object) => _buffer.write(object);

  @override
  void writeln([Object? object = '']) => _buffer.writeln(object);

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError('not used here');
}
