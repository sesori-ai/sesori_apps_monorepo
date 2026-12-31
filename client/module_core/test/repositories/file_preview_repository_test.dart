import "dart:convert";
import "dart:typed_data";

import "package:mocktail/mocktail.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_dart_core/testing.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

class _MockPreviewFileStorage() extends Mock implements PreviewFileStorage;

class _MockFreeDiskSpace() extends Mock implements FreeDiskSpace;

class _MockVideoPlayback() extends Mock implements VideoPlayback;

void main() {
  setUpAll(() => registerFallbackValue(const OnlyComputer(bridgeId: null)));

  late MockFilesystemApi api;
  late _MockPreviewFileStorage files;
  late _MockFreeDiskSpace diskSpace;
  late _MockVideoPlayback videoPlayback;
  late FilePreviewRepository repository;

  setUp(() {
    api = MockFilesystemApi();
    files = _MockPreviewFileStorage();
    diskSpace = _MockFreeDiskSpace();
    videoPlayback = _MockVideoPlayback();
    when(() => videoPlayback.isSupported).thenReturn(true);
    repository = FilePreviewRepository(
      api: api,
      files: files,
      diskSpace: diskSpace,
      videoPlayback: videoPlayback,
    );
  });

  void answer(ApiResponse<FilePreviewResponse> response) => when(
    () => api.readFilePreview(
      path: "/a/b.txt",
      computer: any(named: "computer"),
      acceptsVideo: any(named: "acceptsVideo"),
    ),
  ).thenAnswer((_) async => response);

  test("maps text", () async {
    answer(ApiResponse.success(const FilePreviewResponse.text(content: "# Notes")));

    expect(
      await repository.load(
        path: "/a/b.txt",
        computer: const OnlyComputer(bridgeId: "bridge"),
      ),
      isA<FilePreviewTextContent>().having((r) => r.content, "content", "# Notes"),
    );
  });

  test("decodes an image", () async {
    answer(
      ApiResponse.success(
        FilePreviewResponse.image(mime: "image/png", base64: base64Encode([1, 2, 3]), byteLength: 3),
      ),
    );

    expect(
      await repository.load(
        path: "/a/b.txt",
        computer: const OnlyComputer(bridgeId: "bridge"),
      ),
      isA<FilePreviewImageContent>()
          .having((r) => r.bytes, "bytes", [1, 2, 3])
          .having((r) => r.mime, "mime", "image/png"),
    );
  });

  test("fails an image that does not decode", () async {
    answer(
      ApiResponse.success(
        const FilePreviewResponse.image(mime: "image/png", base64: "not base64!", byteLength: 3),
      ),
    );

    expect(
      await repository.load(
        path: "/a/b.txt",
        computer: const OnlyComputer(bridgeId: "bridge"),
      ),
      isA<FilePreviewFailed>().having((r) => r.innerError, "innerError", isA<FormatException>()),
    );
  });

  test("decodes a PDF", () async {
    answer(ApiResponse.success(FilePreviewResponse.pdf(base64: base64Encode([37, 80, 68, 70]))));

    expect(
      await repository.load(
        path: "/a/b.txt",
        computer: const OnlyComputer(bridgeId: "bridge"),
      ),
      isA<FilePreviewPdfContent>().having((r) => r.bytes, "bytes", [37, 80, 68, 70]),
    );
  });

  test("decodes a video", () async {
    answer(ApiResponse.success(FilePreviewResponse.video(base64: base64Encode([0, 0, 0, 24]))));

    expect(
      await repository.load(
        path: "/a/b.txt",
        computer: const OnlyComputer(bridgeId: "bridge"),
      ),
      isA<FilePreviewVideoContent>().having((r) => r.bytes, "bytes", [0, 0, 0, 24]),
    );
  });

  test("stages a video under its lowercased extension and discards it", () async {
    final bytes = Uint8List.fromList([0, 0, 0, 24]);
    when(() => files.create(extension: ".mov")).thenAnswer((_) async => "/tmp/v/file.mov");
    when(() => files.append(filePath: "/tmp/v/file.mov", bytes: bytes)).thenAnswer((_) async {});
    when(() => files.writeVideoPage(filePath: "/tmp/v/file.mov", autoplay: false))
        .thenAnswer((_) async => "/tmp/v/index.html");
    when(() => files.delete(filePath: "/tmp/v/index.html")).thenAnswer((_) async {});

    expect(await repository.stageVideo(path: "/a/Clip.MOV", bytes: bytes), "/tmp/v/index.html");
    await repository.discardFile(filePath: "/tmp/v/index.html");

    verifyInOrder([
      () => files.append(filePath: "/tmp/v/file.mov", bytes: bytes),
      () => files.delete(filePath: "/tmp/v/index.html"),
    ]);
  });

  test("fails a PDF that does not decode", () async {
    answer(ApiResponse.success(const FilePreviewResponse.pdf(base64: "not base64!")));

    expect(
      await repository.load(
        path: "/a/b.txt",
        computer: const OnlyComputer(bridgeId: "bridge"),
      ),
      isA<FilePreviewFailed>().having((r) => r.innerError, "innerError", isA<FormatException>()),
    );
  });

  test("tells how a file over the limit shows, from its extension", () async {
    const computer = OnlyComputer(bridgeId: "bridge");
    for (final (path, kind) in [
      ("/a/Shot.PNG", isA<LargeImageFile>().having((kind) => kind.mime, "mime", "image/png")),
      ("/a/report.pdf", isA<LargePdfFile>()),
      ("/a/tour.mp4", isA<LargeVideoFile>()),
      ("/a/orders.csv", isA<LargeTextFile>()),
    ]) {
      when(
        () => api.readFilePreview(
          path: path,
          computer: computer,
          acceptsVideo: any(named: "acceptsVideo"),
        ),
      ).thenAnswer((_) async => ApiResponse.success(const FilePreviewResponse.tooLarge(byteLength: 68000000)));

      expect(
        await repository.load(path: path, computer: computer),
        isA<FilePreviewOverLimitContent>()
            .having((r) => r.byteLength, "byteLength", 68000000)
            .having((r) => r.kind, "kind", kind),
        reason: path,
      );
    }
  });

  test("refuses a large video at once where none plays", () async {
    const computer = OnlyComputer(bridgeId: "bridge");
    when(() => videoPlayback.isSupported).thenReturn(false);
    when(
      () => api.readFilePreview(path: "/a/tour.m4v", computer: computer, acceptsVideo: false),
    ).thenAnswer((_) async => ApiResponse.success(const FilePreviewResponse.tooLarge(byteLength: 68000000)));

    expect(
      await repository.load(path: "/a/tour.m4v", computer: computer),
      isA<FilePreviewContentUnavailable>().having(
        (result) => result.reason,
        "reason",
        FilePreviewUnavailableReason.unsupported,
      ),
    );
  });

  group("readPart", () {
    const computer = OnlyComputer(bridgeId: "bridge");

    Future<FilePartResult> partFor(ApiResponse<FilePartResponse> response) {
      when(() => api.readFilePart(computer: computer, path: "/a/b.txt", part: 1)).thenAnswer((_) async => response);
      return repository.readPart(computer: computer, path: "/a/b.txt", part: 1);
    }

    ApiResponse<FilePartResponse> bytes({required int length, required int byteLength}) => ApiResponse.success(
      FilePartResponse.part(base64: base64Encode(Uint8List(length)), byteLength: byteLength, changeMark: "m"),
    );

    test("tells how much of the file is loaded with a part", () async {
      expect(
        await partFor(bytes(length: 3, byteLength: filePartBytes + 3)),
        isA<FileLoadPart>()
            .having((part) => part.bytes, "bytes", [0, 0, 0])
            .having((part) => part.loadedBytes, "loadedBytes", filePartBytes + 3)
            .having((part) => part.changeMark, "changeMark", "m"),
      );
    });

    test("takes a part cut short, or past the end, for a changed file", () async {
      expect(await partFor(bytes(length: 2, byteLength: filePartBytes + 3)), isA<FileLoadChanged>());
      expect(await partFor(bytes(length: 0, byteLength: 5)), isA<FileLoadChanged>());
    });

    test("tells a lost connection, another computer and a refusal apart", () async {
      expect(
        await partFor(ApiResponse.error(ApiError.dartHttpClient(Exception("Relay is not connected")))),
        isA<FileLoadConnectionLost>(),
      );
      expect(await partFor(ApiResponse.success(const FilePartResponse.withinLimit())), isA<FileLoadWithinLimit>());
      for (final (response, reason) in [
        (
          ApiResponse<FilePartResponse>.error(ApiError.dartHttpClient(const OtherComputerConnectedException())),
          FileLoadStopReason.otherComputer,
        ),
        (ApiResponse<FilePartResponse>.error(ApiError.generic()), FileLoadStopReason.failed),
        (ApiResponse.success(const FilePartResponse.missing()), FileLoadStopReason.missing),
        (ApiResponse.success(const FilePartResponse.unsupported()), FileLoadStopReason.unsupported),
        (ApiResponse.success(const FilePartResponse.denied()), FileLoadStopReason.denied),
      ]) {
        expect(await partFor(response), isA<FileLoadStopped>().having((result) => result.reason, "reason", reason));
      }
    });
  });

  test("does not know the free space when the device does not say", () async {
    when(() => files.root).thenAnswer((_) async => "/tmp");
    when(() => diskSpace.freeBytes(folder: "/tmp")).thenAnswer((_) async => 41000000);
    expect(await repository.freeBytes(), 41000000);

    when(() => diskSpace.freeBytes(folder: "/tmp")).thenThrow(const FormatException("no answer"));
    expect(await repository.freeBytes(), isNull);
  });

  final unavailable = <FilePreviewResponse, FilePreviewUnavailableReason>{
    const FilePreviewResponse.missing(): FilePreviewUnavailableReason.missing,
    const FilePreviewResponse.tooLarge(byteLength: null): FilePreviewUnavailableReason.tooLarge,
    const FilePreviewResponse.unsupported(): FilePreviewUnavailableReason.unsupported,
    const FilePreviewResponse.denied(): FilePreviewUnavailableReason.denied,
  };
  for (final MapEntry(key: response, value: reason) in unavailable.entries) {
    test("maps ${reason.name}", () async {
      answer(ApiResponse.success(response));

      expect(
        await repository.load(
          path: "/a/b.txt",
          computer: const OnlyComputer(bridgeId: "bridge"),
        ),
        isA<FilePreviewContentUnavailable>().having((r) => r.reason, "reason", reason),
      );
    });
  }

  test("reads a 404 as a bridge without the route", () async {
    answer(ApiResponse.error(ApiError.nonSuccessCode(errorCode: 404, rawErrorString: "no handler found")));

    expect(
      await repository.load(
        path: "/a/b.txt",
        computer: const OnlyComputer(bridgeId: "bridge"),
      ),
      isA<FilePreviewBridgeTooOld>(),
    );
  });

  test("keeps any other failure", () async {
    final error = ApiError.nonSuccessCode(errorCode: 500, rawErrorString: "boom");
    answer(ApiResponse.error(error));

    expect(
      await repository.load(
        path: "/a/b.txt",
        computer: const OnlyComputer(bridgeId: "bridge"),
      ),
      isA<FilePreviewFailed>().having((r) => r.innerError, "innerError", error),
    );
  });
}
