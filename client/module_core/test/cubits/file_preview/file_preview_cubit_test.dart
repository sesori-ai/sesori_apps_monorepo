import "dart:async";
import "dart:convert";
import "dart:io";
import "dart:typed_data";

import "package:mocktail/mocktail.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:test/test.dart";

class _MockFilePreviewRepository() extends Mock implements FilePreviewRepository;

class _MockLargeFileLoadService() extends Mock implements LargeFileLoadService;

const _reference = FileReference(absolutePath: "/a/notes.md", line: null);

void main() {
  setUpAll(() => registerFallbackValue(const OnlyComputer(bridgeId: null)));

  late _MockFilePreviewRepository repository;
  late _MockLargeFileLoadService largeFiles;

  setUp(() {
    repository = _MockFilePreviewRepository();
    largeFiles = _MockLargeFileLoadService();
  });

  Future<FilePreviewState> settledState({required FilePreviewResult result}) async {
    when(
      () => repository.load(
        path: "/a/notes.md",
        computer: any(named: "computer"),
      ),
    ).thenAnswer((_) async => result);
    final cubit = FilePreviewCubit(
      repository: repository,
      largeFiles: largeFiles,
      reference: _reference,
      computer: const OnlyComputer(bridgeId: "bridge"),
    );
    expect(cubit.state, isA<FilePreviewLoading>());
    final state = await cubit.stream.first;
    await cubit.close();
    return state;
  }

  test("shows text", () async {
    final state = await settledState(result: const FilePreviewTextContent(content: "# Notes"));
    expect(state, isA<FilePreviewShowsText>().having((s) => s.content, "content", "# Notes"));
  });

  test("shows an image", () async {
    final state = await settledState(
      result: FilePreviewImageContent(bytes: Uint8List.fromList([1, 2, 3]), mime: "image/png"),
    );
    expect(
      state,
      isA<FilePreviewShowsImage>()
          .having((s) => s.bytes, "bytes", [1, 2, 3])
          .having((s) => s.mime, "mime", "image/png"),
    );
  });

  test("shows a PDF", () async {
    final state = await settledState(result: FilePreviewPdfContent(bytes: Uint8List.fromList([37, 80, 68, 70])));
    expect(state, isA<FilePreviewShowsPdf>().having((s) => s.bytes, "bytes", [37, 80, 68, 70]));
  });

  test("stages a video through the repository, and discards it on close", () async {
    const reference = FileReference(absolutePath: "/a/Demo.MP4", line: null);
    final bytes = Uint8List.fromList([0, 0, 0, 24]);
    when(
      () => repository.load(
        path: "/a/Demo.MP4",
        computer: any(named: "computer"),
      ),
    ).thenAnswer((_) async => FilePreviewVideoContent(bytes: bytes));
    when(() => repository.stageVideo(path: "/a/Demo.MP4", bytes: bytes)).thenAnswer((_) async => "/tmp/v/index.html");
    when(() => repository.discardFile(filePath: "/tmp/v/index.html")).thenAnswer((_) async {});
    final cubit = FilePreviewCubit(
      repository: repository,
      largeFiles: largeFiles,
      reference: reference,
      computer: const OnlyComputer(bridgeId: "bridge"),
    );

    expect(
      await cubit.stream.first,
      isA<FilePreviewShowsVideo>().having((s) => s.pagePath, "pagePath", "/tmp/v/index.html"),
    );
    await cubit.close();
    verify(() => repository.discardFile(filePath: "/tmp/v/index.html")).called(1);
  });

  test("deletes a video whose write finishes after the preview closed", () async {
    const reference = FileReference(absolutePath: "/a/demo.mp4", line: null);
    final bytes = Uint8List.fromList([0, 0, 0, 24]);
    final written = Completer<String>();
    when(
      () => repository.load(
        path: "/a/demo.mp4",
        computer: any(named: "computer"),
      ),
    ).thenAnswer((_) async => FilePreviewVideoContent(bytes: bytes));
    when(() => repository.stageVideo(path: "/a/demo.mp4", bytes: bytes)).thenAnswer((_) => written.future);
    when(() => repository.discardFile(filePath: "/tmp/v/index.html")).thenAnswer((_) async {});
    final cubit = FilePreviewCubit(
      repository: repository,
      largeFiles: largeFiles,
      reference: reference,
      computer: const OnlyComputer(bridgeId: "bridge"),
    );
    await untilCalled(() => repository.stageVideo(path: "/a/demo.mp4", bytes: bytes));

    await cubit.close();
    written.complete("/tmp/v/index.html");
    await untilCalled(() => repository.discardFile(filePath: "/tmp/v/index.html"));

    verify(() => repository.discardFile(filePath: "/tmp/v/index.html")).called(1);
  });

  test("explains a video it could not write as failed", () async {
    final bytes = Uint8List.fromList([0]);
    when(
      () => repository.load(
        path: "/a/notes.md",
        computer: any(named: "computer"),
      ),
    ).thenAnswer((_) async => FilePreviewVideoContent(bytes: bytes));
    when(
      () => repository.stageVideo(path: "/a/notes.md", bytes: bytes),
    ).thenThrow(const FileSystemException("full"));
    final cubit = FilePreviewCubit(
      repository: repository,
      largeFiles: largeFiles,
      reference: _reference,
      computer: const OnlyComputer(bridgeId: "bridge"),
    );

    expect(
      await cubit.stream.first,
      isA<FilePreviewUnavailable>().having((s) => s.reason, "reason", FilePreviewUnavailableReason.failed),
    );
    await cubit.close();
    verifyNever(() => repository.discardFile(filePath: any(named: "filePath")));
  });

  final unavailable = <FilePreviewResult, FilePreviewUnavailableReason>{
    for (final reason in [
      FilePreviewUnavailableReason.missing,
      FilePreviewUnavailableReason.tooLarge,
      FilePreviewUnavailableReason.unsupported,
      FilePreviewUnavailableReason.denied,
    ])
      FilePreviewContentUnavailable(reason: reason): reason,
    const FilePreviewBridgeTooOld(): FilePreviewUnavailableReason.bridgeTooOld,
    FilePreviewFailed(innerError: ApiError.generic(), stackTrace: StackTrace.empty):
        FilePreviewUnavailableReason.failed,
  };
  for (final MapEntry(key: result, value: reason) in unavailable.entries) {
    test("explains ${reason.name}", () async {
      final state = await settledState(result: result);
      expect(state, isA<FilePreviewUnavailable>().having((s) => s.reason, "reason", reason));
    });
  }

  group("a file over the limit", () {
    const computer = OnlyComputer(bridgeId: "bridge");
    late StreamController<LargeFileEvent> events;
    late List<FilePreviewState> states;

    /// A cubit whose file is over the limit, once it says so.
    Future<FilePreviewCubit> openLarge({required String path, required LargeFileKind kind}) async {
      when(
        () => repository.load(path: path, computer: computer),
      ).thenAnswer((_) async => FilePreviewOverLimitContent(byteLength: 68, kind: kind));
      when(
        () => largeFiles.loadToDisk(
          computer: computer,
          path: path,
          byteLength: any(named: "byteLength"),
        ),
      ).thenAnswer(
        (_) {
          events = StreamController();
          return events.stream;
        },
      );
      final cubit = FilePreviewCubit(
        computer: computer,
        repository: repository,
        largeFiles: largeFiles,
        reference: FileReference(absolutePath: path, line: null),
      );
      addTearDown(cubit.close);
      states = [];
      cubit.stream.listen(states.add);
      await pumpEventQueue();
      return cubit;
    }

    test("loads only when asked, says how far it is, and plays from disk until closed", () async {
      final cubit = await openLarge(path: "/a/tour.mp4", kind: const LargeVideoFile());
      expect(cubit.state, isA<FilePreviewOverLimit>().having((s) => s.byteLength, "byteLength", 68));
      verifyNever(
        () => largeFiles.loadToDisk(
          computer: computer,
          path: "/a/tour.mp4",
          byteLength: any(named: "byteLength"),
        ),
      );

      cubit.loadAnyway();
      events.add(const LargeFileProgress(loadedBytes: 24, byteLength: 68, waitsForConnection: true));
      await pumpEventQueue();
      expect(
        cubit.state,
        isA<FilePreviewLoadingAnyway>()
            .having((s) => s.loadedBytes, "loadedBytes", 24)
            .having((s) => s.waitsForConnection, "waitsForConnection", isTrue),
      );

      when(() => repository.writeVideoPage(filePath: "/tmp/p/file.mp4")).thenAnswer((_) async => "/tmp/p/index.html");
      when(() => repository.discardFile(filePath: "/tmp/p/file.mp4")).thenAnswer((_) async {});
      events.add(const LargeFileFinished(filePath: "/tmp/p/file.mp4"));
      await pumpEventQueue();
      expect(cubit.state, isA<FilePreviewShowsVideo>().having((s) => s.pagePath, "pagePath", "/tmp/p/index.html"));

      await cubit.close();
      verify(() => repository.discardFile(filePath: "/tmp/p/file.mp4")).called(1);
    });

    test("shows a loaded PDF from disk and a loaded image from its bytes", () async {
      when(() => repository.discardFile(filePath: any(named: "filePath"))).thenAnswer((_) async {});
      final pdf = await openLarge(path: "/a/r.pdf", kind: const LargePdfFile());
      pdf.loadAnyway();
      events.add(const LargeFileFinished(filePath: "/tmp/p/file.pdf"));
      await pumpEventQueue();
      expect(pdf.state, isA<FilePreviewShowsPdfFile>().having((s) => s.filePath, "filePath", "/tmp/p/file.pdf"));

      when(() => repository.readFile(filePath: "/tmp/p/file.png")).thenAnswer((_) async => Uint8List.fromList([1]));
      final image = await openLarge(
        path: "/a/s.png",
        kind: const LargeImageFile(mime: "image/png"),
      );
      image.loadAnyway();
      events.add(const LargeFileFinished(filePath: "/tmp/p/file.png"));
      await pumpEventQueue();
      expect(image.state, isA<FilePreviewShowsImage>().having((s) => s.bytes, "bytes", [1]));
    });

    test("cancel stops the loading and offers the file again", () async {
      final cubit = await openLarge(path: "/a/tour.mp4", kind: const LargeVideoFile());
      cubit.loadAnyway();
      cubit.cancelLoading();

      expect(cubit.state, isA<FilePreviewOverLimit>());
      expect(events.hasListener, isFalse);
    });

    test("a cancel while the loaded file is about to show drops it", () async {
      final cubit = await openLarge(
        path: "/a/s.png",
        kind: const LargeImageFile(mime: "image/png"),
      );
      final read = Completer<Uint8List>();
      when(() => repository.readFile(filePath: "/tmp/p/file.png")).thenAnswer((_) => read.future);
      when(() => repository.discardFile(filePath: "/tmp/p/file.png")).thenAnswer((_) async {});
      cubit.loadAnyway();
      events.add(const LargeFileFinished(filePath: "/tmp/p/file.png"));
      await pumpEventQueue();

      cubit.cancelLoading();
      read.complete(Uint8List(1));
      await pumpEventQueue();

      expect(cubit.state, isA<FilePreviewOverLimit>());
      verify(() => repository.discardFile(filePath: "/tmp/p/file.png")).called(1);
    });

    test("a second tap leaves only one load running", () async {
      final cubit = await openLarge(path: "/a/tour.mp4", kind: const LargeVideoFile());
      cubit.loadAnyway();
      final first = events;
      cubit.loadAnyway();

      expect(first.hasListener, isFalse);
      expect(events.hasListener, isTrue);
    });

    test("explains why it stopped, and tries again with the changed size", () async {
      final cubit = await openLarge(path: "/a/tour.mp4", kind: const LargeVideoFile());
      for (final (event, state) in [
        (
          const LargeFileNeedsSpace(freeBytes: 41),
          isA<FilePreviewNeedsSpace>().having((s) => s.freeBytes, "freeBytes", 41),
        ),
        (
          const FileLoadStopped(reason: FileLoadStopReason.otherComputer),
          isA<FilePreviewInterrupted>().having((s) => s.reason, "reason", FilePreviewInterruption.otherComputer),
        ),
        (
          const FileLoadStopped(reason: FileLoadStopReason.missing),
          isA<FilePreviewUnavailable>().having((s) => s.reason, "reason", FilePreviewUnavailableReason.missing),
        ),
        (
          const FileLoadChanged(byteLength: 70),
          isA<FilePreviewInterrupted>().having((s) => s.reason, "reason", FilePreviewInterruption.changed),
        ),
      ]) {
        cubit.loadAnyway();
        events.add(event);
        await pumpEventQueue();
        expect(cubit.state, state);
      }

      cubit.loadAnyway();
      verify(() => largeFiles.loadToDisk(computer: computer, path: "/a/tour.mp4", byteLength: 70)).called(1);
    });

    test("reads the preview again once the file is within the limit", () async {
      final cubit = await openLarge(path: "/a/r.pdf", kind: const LargePdfFile());
      cubit.loadAnyway();
      when(
        () => repository.load(path: "/a/r.pdf", computer: computer),
      ).thenAnswer((_) async => FilePreviewPdfContent(bytes: Uint8List(1)));
      events.add(const FileLoadWithinLimit());
      await pumpEventQueue();

      expect(cubit.state, isA<FilePreviewShowsPdf>());
    });
  });

  group("a long text", () {
    const computer = OnlyComputer(bridgeId: "bridge");
    late StreamController<LongTextEvent> parts;
    late FilePreviewCubit cubit;

    setUp(() async {
      when(
        () => repository.load(path: "/a/notes.md", computer: computer),
      ).thenAnswer((_) async => const FilePreviewOverLimitContent(byteLength: 9, kind: LargeTextFile()));
      when(
        () => largeFiles.readText(
          computer: computer,
          path: "/a/notes.md",
          loaded: any(named: "loaded"),
        ),
      ).thenAnswer((_) {
        parts = StreamController();
        return parts.stream;
      });
      cubit = FilePreviewCubit(
        computer: computer,
        repository: repository,
        largeFiles: largeFiles,
        reference: _reference,
      );
      addTearDown(cubit.close);
      await pumpEventQueue();
    });

    Future<LongText> deliver({required String content, required int loaded, required LongText? before}) async {
      final text = LongText.after(
        before: before,
        part: FileLoadPart(
          bytes: utf8.encode(content),
          loadedBytes: loaded,
          byteLength: 9,
          changeMark: "m",
        ),
      );
      parts.add(LongTextLoaded(text: text));
      unawaited(parts.close());
      await pumpEventQueue();
      return text;
    }

    Matcher shows({required String content, required Matcher more}) => isA<FilePreviewShowsLongText>()
        .having((s) => s.content, "content", content)
        .having((s) => s.more, "more", more);

    test("shows its first part unasked, and more when asked", () async {
      expect(cubit.state, isA<FilePreviewLoading>());
      final loaded = await deliver(content: "ab", loaded: 3, before: null);
      expect(cubit.state, shows(content: "ab", more: isA<LongTextIdle>()));

      cubit.loadMore();
      verify(() => largeFiles.readText(computer: computer, path: "/a/notes.md", loaded: loaded)).called(1);
      expect(cubit.state, shows(content: "ab", more: isA<LongTextLoading>()));
      await deliver(content: "c", loaded: 9, before: loaded);
      expect(cubit.state, shows(content: "abc", more: isA<LongTextIdle>()));
    });

    test("can't show a text that is not UTF-8", () async {
      parts.add(const FileLoadStopped(reason: FileLoadStopReason.unsupported));
      await pumpEventQueue();
      expect(
        cubit.state,
        isA<FilePreviewUnavailable>().having((s) => s.reason, "reason", FilePreviewUnavailableReason.unsupported),
      );
    });

    test("keeps what shows when the rest stops, and starts over once it changed", () async {
      await deliver(content: "a", loaded: 1, before: null);
      cubit.loadMore();
      parts.add(const FileLoadConnectionLost());
      await pumpEventQueue();
      expect(
        cubit.state,
        shows(
          content: "a",
          more: isA<LongTextLoading>().having((more) => more.waitsForConnection, "waitsForConnection", isTrue),
        ),
      );
      parts.add(const FileLoadChanged(byteLength: 12));
      await pumpEventQueue();
      expect(
        cubit.state,
        shows(
          content: "a",
          more: isA<LongTextInterrupted>().having((more) => more.reason, "reason", FilePreviewInterruption.changed),
        ),
      );

      cubit.loadMore();
      expect(cubit.state, isA<FilePreviewLoading>());
      await deliver(content: "z", loaded: 1, before: null);
      expect(cubit.state, shows(content: "z", more: isA<LongTextIdle>()));
    });

    test("says that it waits for the connection before anything shows", () async {
      parts.add(const FileLoadConnectionLost());
      await pumpEventQueue();
      expect(
        cubit.state,
        isA<FilePreviewLoadingAnyway>().having((s) => s.waitsForConnection, "waitsForConnection", isTrue),
      );
    });
  });
}
