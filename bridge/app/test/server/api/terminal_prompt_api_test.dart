import 'dart:async';
import 'dart:convert';
import 'dart:io';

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
  });
}

class _FakeStdin() extends Stream<List<int>> implements Stdin {
  final StreamController<List<int>> _controller = StreamController<List<int>>();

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
