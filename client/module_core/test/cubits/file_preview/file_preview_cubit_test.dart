import "dart:async";
import "dart:io";
import "dart:typed_data";

import "package:mocktail/mocktail.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:test/test.dart";

class _MockFilePreviewRepository() extends Mock implements FilePreviewRepository;

class _MockVideoPreviewFileStorage() extends Mock implements VideoPreviewFileStorage;

const _reference = FileReference(absolutePath: "/a/notes.md", line: null);

void main() {
  late _MockFilePreviewRepository repository;
  late _MockVideoPreviewFileStorage videoFiles;

  setUp(() {
    repository = _MockFilePreviewRepository();
    videoFiles = _MockVideoPreviewFileStorage();
  });

  Future<FilePreviewState> settledState({required FilePreviewResult result}) async {
    when(() => repository.load(path: "/a/notes.md")).thenAnswer((_) async => result);
    final cubit = FilePreviewCubit(repository: repository, videoFiles: videoFiles, reference: _reference);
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

  test("writes a video beside the page that plays it, and deletes them on close", () async {
    const reference = FileReference(absolutePath: "/a/Demo.MP4", line: null);
    final bytes = Uint8List.fromList([0, 0, 0, 24]);
    when(() => repository.load(path: "/a/Demo.MP4")).thenAnswer((_) async => FilePreviewVideoContent(bytes: bytes));
    when(() => videoFiles.write(bytes: bytes, extension: ".mp4")).thenAnswer((_) async => "/tmp/v/index.html");
    when(() => videoFiles.delete(pagePath: "/tmp/v/index.html")).thenAnswer((_) async {});
    final cubit = FilePreviewCubit(repository: repository, videoFiles: videoFiles, reference: reference);

    expect(
      await cubit.stream.first,
      isA<FilePreviewShowsVideo>().having((s) => s.pagePath, "pagePath", "/tmp/v/index.html"),
    );
    await cubit.close();
    verify(() => videoFiles.delete(pagePath: "/tmp/v/index.html")).called(1);
  });

  test("deletes a video whose write finishes after the preview closed", () async {
    const reference = FileReference(absolutePath: "/a/demo.mp4", line: null);
    final bytes = Uint8List.fromList([0, 0, 0, 24]);
    final written = Completer<String>();
    when(() => repository.load(path: "/a/demo.mp4")).thenAnswer((_) async => FilePreviewVideoContent(bytes: bytes));
    when(() => videoFiles.write(bytes: bytes, extension: ".mp4")).thenAnswer((_) => written.future);
    when(() => videoFiles.delete(pagePath: "/tmp/v/index.html")).thenAnswer((_) async {});
    final cubit = FilePreviewCubit(repository: repository, videoFiles: videoFiles, reference: reference);
    await untilCalled(() => videoFiles.write(bytes: bytes, extension: ".mp4"));

    await cubit.close();
    written.complete("/tmp/v/index.html");
    await untilCalled(() => videoFiles.delete(pagePath: "/tmp/v/index.html"));

    verify(() => videoFiles.delete(pagePath: "/tmp/v/index.html")).called(1);
  });

  test("explains a video it could not write as failed", () async {
    final bytes = Uint8List.fromList([0]);
    when(() => repository.load(path: "/a/notes.md")).thenAnswer((_) async => FilePreviewVideoContent(bytes: bytes));
    when(
      () => videoFiles.write(
        bytes: bytes,
        extension: any(named: "extension"),
      ),
    ).thenThrow(const FileSystemException("full"));
    final cubit = FilePreviewCubit(repository: repository, videoFiles: videoFiles, reference: _reference);

    expect(
      await cubit.stream.first,
      isA<FilePreviewUnavailable>().having((s) => s.reason, "reason", FilePreviewUnavailableReason.failed),
    );
    await cubit.close();
    verifyNever(() => videoFiles.delete(pagePath: any(named: "pagePath")));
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
}
