import "dart:convert";
import "dart:typed_data";

import "package:mocktail/mocktail.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_dart_core/testing.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

class _MockVideoPreviewFileStorage() extends Mock implements VideoPreviewFileStorage;

void main() {
  late MockFilesystemApi api;
  late _MockVideoPreviewFileStorage videoFiles;
  late FilePreviewRepository repository;

  setUp(() {
    api = MockFilesystemApi();
    videoFiles = _MockVideoPreviewFileStorage();
    repository = FilePreviewRepository(api: api, videoFiles: videoFiles);
  });

  void answer(ApiResponse<FilePreviewResponse> response) =>
      when(() => api.readFilePreview(path: "/a/b.txt")).thenAnswer((_) async => response);

  test("maps text", () async {
    answer(ApiResponse.success(const FilePreviewResponse.text(content: "# Notes")));

    expect(
      await repository.load(path: "/a/b.txt"),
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
      await repository.load(path: "/a/b.txt"),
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
      await repository.load(path: "/a/b.txt"),
      isA<FilePreviewFailed>().having((r) => r.innerError, "innerError", isA<FormatException>()),
    );
  });

  test("decodes a PDF", () async {
    answer(ApiResponse.success(FilePreviewResponse.pdf(base64: base64Encode([37, 80, 68, 70]))));

    expect(
      await repository.load(path: "/a/b.txt"),
      isA<FilePreviewPdfContent>().having((r) => r.bytes, "bytes", [37, 80, 68, 70]),
    );
  });

  test("decodes a video", () async {
    answer(ApiResponse.success(FilePreviewResponse.video(base64: base64Encode([0, 0, 0, 24]))));

    expect(
      await repository.load(path: "/a/b.txt"),
      isA<FilePreviewVideoContent>().having((r) => r.bytes, "bytes", [0, 0, 0, 24]),
    );
  });

  test("stages a video under its lowercased extension and discards it", () async {
    final bytes = Uint8List.fromList([0, 0, 0, 24]);
    when(() => videoFiles.write(bytes: bytes, extension: ".mov")).thenAnswer((_) async => "/tmp/v/index.html");
    when(() => videoFiles.delete(pagePath: "/tmp/v/index.html")).thenAnswer((_) async {});

    expect(await repository.stageVideo(path: "/a/Clip.MOV", bytes: bytes), "/tmp/v/index.html");
    await repository.discardVideo(pagePath: "/tmp/v/index.html");

    verify(() => videoFiles.delete(pagePath: "/tmp/v/index.html")).called(1);
  });

  test("fails a PDF that does not decode", () async {
    answer(ApiResponse.success(const FilePreviewResponse.pdf(base64: "not base64!")));

    expect(
      await repository.load(path: "/a/b.txt"),
      isA<FilePreviewFailed>().having((r) => r.innerError, "innerError", isA<FormatException>()),
    );
  });

  final unavailable = <FilePreviewResponse, FilePreviewUnavailableReason>{
    const FilePreviewResponse.missing(): FilePreviewUnavailableReason.missing,
    const FilePreviewResponse.tooLarge(): FilePreviewUnavailableReason.tooLarge,
    const FilePreviewResponse.unsupported(): FilePreviewUnavailableReason.unsupported,
    const FilePreviewResponse.denied(): FilePreviewUnavailableReason.denied,
  };
  for (final MapEntry(key: response, value: reason) in unavailable.entries) {
    test("maps ${reason.name}", () async {
      answer(ApiResponse.success(response));

      expect(
        await repository.load(path: "/a/b.txt"),
        isA<FilePreviewContentUnavailable>().having((r) => r.reason, "reason", reason),
      );
    });
  }

  test("reads a 404 as a bridge without the route", () async {
    answer(ApiResponse.error(ApiError.nonSuccessCode(errorCode: 404, rawErrorString: "no handler found")));

    expect(await repository.load(path: "/a/b.txt"), isA<FilePreviewBridgeTooOld>());
  });

  test("keeps any other failure", () async {
    final error = ApiError.nonSuccessCode(errorCode: 500, rawErrorString: "boom");
    answer(ApiResponse.error(error));

    expect(
      await repository.load(path: "/a/b.txt"),
      isA<FilePreviewFailed>().having((r) => r.innerError, "innerError", error),
    );
  });
}
