import "dart:async";
import "dart:io";
import "dart:typed_data";

import "package:mocktail/mocktail.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_dart_core/testing.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

class _MockLargeFileLoadService() extends Mock implements LargeFileLoadService;

class _TestClock(final DateTime Function() _now) extends ClockProvider {
  @override
  DateTime call() => _now();
}

const _computer = OnlyComputer(bridgeId: "bridge");
const _path = "/a/tour.mp4";
const _byteLength = 20 * filePartBytes;

void main() {
  late _MockLargeFileLoadService files;
  late FakeLifecycleSource lifecycle;
  late HttpClient client;
  late Map<int, StreamController<FilePartEvent>> reads;
  late List<int> asked;
  late DateTime now;
  late List<VideoStreamEvent> events;
  late StreamSubscription<VideoStreamEvent> listening;

  FileLoadPart partOf({required int part, int byteLength = _byteLength}) => FileLoadPart(
    bytes: Uint8List(filePartBytes)..fillRange(0, filePartBytes, part),
    loadedBytes: (part + 1) * filePartBytes,
    byteLength: byteLength,
    changeMark: "m",
  );

  /// Answers what is being read of [part].
  Future<void> answer({required int part, FileLoadPart? answer}) async {
    final read = reads[part] ?? (throw StateError("part $part is not being read"));
    read.add(answer ?? partOf(part: part));
    await read.close();
    await pumpEventQueue();
  }

  Uri addressOf({required int index}) => events.whereType<VideoStreamReady>().elementAt(index).address;

  /// The number the player gets for a byte of [part], once the part is asked
  /// for.
  Future<int> play({required int part, int index = 0}) async {
    final request = await client.getUrl(addressOf(index: index));
    request.headers.set(HttpHeaders.rangeHeader, "bytes=${part * filePartBytes}-");
    final response = await request.close();
    return (await response.first).first;
  }

  Future<void> until({required bool Function() isDone}) async {
    while (!isDone()) {
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
  }

  setUp(() async {
    files = _MockLargeFileLoadService();
    lifecycle = FakeLifecycleSource();
    client = HttpClient();
    reads = {};
    asked = [];
    now = DateTime(2026);
    events = [];
    when(
      () => files.readParts(
        computer: _computer,
        path: _path,
        firstPart: any(named: "firstPart"),
        maxParts: 1,
        changeMark: any(named: "changeMark"),
      ),
    ).thenAnswer((invocation) {
      final part = switch (invocation.namedArguments[#firstPart]) {
        final int part => part,
        final other => throw StateError("unexpected part $other"),
      };
      asked.add(part);
      return (reads[part] = StreamController()).stream;
    });
    listening = VideoStreamService(
      files: files,
      server: PreviewVideoServer(),
      lifecycle: lifecycle,
      clock: _TestClock(() => now),
    ).open(computer: _computer, path: _path, byteLength: _byteLength, mime: "video/mp4").listen(events.add);
    addTearDown(() async {
      client.close(force: true);
      await listening.cancel();
      await lifecycle.close();
    });
    await until(isDone: () => events.isNotEmpty);
  });

  test("reads only what the player asks for, and keeps what it asks for twice", () async {
    expect(asked, isEmpty);

    final first = play(part: 7);
    await until(isDone: () => asked.isNotEmpty);
    await answer(part: 7);

    expect(await first, 7);
    expect(await play(part: 7), 7);
    expect(asked, [7]);
  });

  test("reads one part at a time, the newest request first", () async {
    final playing = play(part: 0);
    await until(isDone: () => asked.isNotEmpty);
    final others = [play(part: 1)];
    await Future<void>.delayed(const Duration(milliseconds: 50));
    others.add(play(part: 9));
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(asked, [0]);

    await answer(part: 0);
    expect(asked, [0, 9]);
    await answer(part: 9);
    expect(asked, [0, 9, 1]);
    await answer(part: 1);

    expect(await playing, 0);
    expect(await Future.wait(others), [1, 9]);
  });

  test("says when the connection is lost and back, and answers then", () async {
    final playing = play(part: 0);
    await until(isDone: () => asked.isNotEmpty);
    reads[0]
      ?..add(const FileLoadConnectionLost())
      ..add(const FileLoadConnectionBack());
    await answer(part: 0);

    expect(await playing, 0);
    expect(events.skip(1), [isA<FileLoadConnectionLost>(), isA<FileLoadConnectionBack>()]);
  });

  for (final (name, outages) in [
    // Two short ones, which the player sees as one long wait.
    ("outages", [20, 20]),
    ("an answer that got lost without an outage", [31]),
  ]) {
    test("moves to a new address after $name longer than the player waits", () async {
      unawaited(play(part: 3).then<void>((_) {}, onError: (Object _) {}));
      await until(isDone: () => asked.isNotEmpty);
      for (final seconds in outages) {
        now = now.add(Duration(seconds: seconds));
        reads[3]
          ?..add(const FileLoadConnectionLost())
          ..add(const FileLoadConnectionBack());
        await pumpEventQueue();
      }
      expect(events.whereType<VideoStreamReady>(), hasLength(1));

      await answer(part: 3);
      await until(isDone: () => events.last is VideoStreamReady);

      expect(addressOf(index: 1), isNot(addressOf(index: 0)));
      expect(await play(part: 3, index: 1), 3);
      expect(asked, [3]);
    });
  }

  test("stops once the file has another size", () async {
    unawaited(play(part: 0).then<void>((_) {}, onError: (Object _) {}));
    await until(isDone: () => asked.isNotEmpty);
    await answer(part: 0, answer: partOf(part: 0, byteLength: 5));

    expect(events.last, isA<FileLoadChanged>().having((event) => event.byteLength, "byteLength", 5));
    await expectLater(play(part: 1), throwsA(isA<HttpException>()));
    expect(asked, [0]);
  });

  test("closing stops at once, with no other part after the one on its way", () async {
    for (final part in [0, 1]) {
      unawaited(play(part: part).then<void>((_) {}, onError: (Object _) {}));
      await until(isDone: () => asked.isNotEmpty);
      await Future<void>.delayed(const Duration(milliseconds: 50));
    }

    await listening.cancel();

    expect(reads[0]?.hasListener, isFalse);
    await pumpEventQueue();
    expect(asked, [0]);
  });

  test("says once that a player which read 16 parts may never start", () async {
    for (var part = 0; part < 18; part++) {
      expect(events.whereType<VideoStreamNotStarting>(), hasLength(part < 16 ? 0 : 1));
      final playing = play(part: part);
      await until(isDone: () => asked.length > part);
      await answer(part: part);
      await playing;
    }
  });

  test("moves to a new address when the app returns, and closes with the preview", () async {
    lifecycle
      ..emitState(LifecycleState.inactive)
      ..emitState(LifecycleState.resumed);
    await pumpEventQueue();
    expect(events, hasLength(1));

    lifecycle
      ..emitState(LifecycleState.paused)
      ..emitState(LifecycleState.resumed);
    await until(isDone: () => events.length == 2);
    expect(addressOf(index: 1), isNot(addressOf(index: 0)));
    await expectLater(play(part: 0), throwsA(isA<SocketException>()));

    await listening.cancel();
    await expectLater(play(part: 0, index: 1), throwsA(isA<SocketException>()));
  });
}
