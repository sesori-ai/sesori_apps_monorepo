import "dart:async";
import "dart:convert";
import "dart:io";
import "dart:typed_data";

import "package:mocktail/mocktail.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_dart_core/testing.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

class _FixedTemporaryDirectoryProvider({required final Directory _directory}) implements TemporaryDirectoryProvider {
  @override
  Future<Directory> temporaryDirectory() async => _directory;
}

class _FreeSpace({required int free}) implements FreeDiskSpace {
  int _free = free;

  void set({required int bytes}) => _free = bytes;

  @override
  Future<int> freeBytes({required String folder}) async => _free;
}

class const _NoVideos() implements VideoPlayback {
  @override
  bool get isSupported => false;
}

const _computer = OnlyComputer(bridgeId: "bridge");
const _path = "/a/tour.mp4";
const _config = ServerConnectionConfig(relayUrl: "relay.test", authToken: "token", bridgeId: "bridge");
const _connected = ConnectionStatus.connected(
  config: _config,
  health: HealthResponse(healthy: true, version: "1", filesystemAccessDegraded: false),
);

void main() {
  late Directory folder;
  late MockFilesystemApi api;
  late _FreeSpace space;
  late BehaviorSubject<ConnectionStatus> status;
  late LargeFileLoadService service;

  /// Two whole parts and three bytes, each part filled with its number.
  final file = Uint8List(2 * filePartBytes + 3)
    ..fillRange(filePartBytes, 2 * filePartBytes, 1)
    ..fillRange(2 * filePartBytes, 2 * filePartBytes + 3, 2);

  setUp(() {
    folder = Directory.systemTemp.createTempSync("large_file_load_test_");
    addTearDown(() => folder.deleteSync(recursive: true));
    api = MockFilesystemApi();
    space = _FreeSpace(free: file.length);
    status = BehaviorSubject.seeded(_connected);
    addTearDown(status.close);
    final connection = MockConnectionService();
    when(() => connection.status).thenAnswer((_) => status.stream);
    service = LargeFileLoadService(
      connection: connection,
      repository: FilePreviewRepository(
        api: api,
        files: PreviewFileStorage(
          temporaryDirectoryClient: TemporaryDirectoryClient(
            provider: _FixedTemporaryDirectoryProvider(directory: folder),
          ),
        ),
        diskSpace: space,
        videoPlayback: const _NoVideos(),
      ),
    );
  });

  /// One folder for each file on disk.
  List<FileSystemEntity> loadedFolders() => [
    for (final previews in folder.listSync())
      if (previews is Directory) ...previews.listSync(),
  ];

  ApiResponse<FilePartResponse> answerOf({required int part, required String changeMark}) {
    final start = part * filePartBytes;
    final end = start + filePartBytes;
    return ApiResponse.success(
      FilePartResponse.part(
        base64: base64Encode(Uint8List.sublistView(file, start, end < file.length ? end : file.length)),
        byteLength: file.length,
        changeMark: changeMark,
      ),
    );
  }

  void answer({required int part, required FutureOr<ApiResponse<FilePartResponse>> Function() response}) => when(
    () => api.readFilePart(computer: _computer, path: _path, part: part),
  ).thenAnswer((_) async => await response());

  Stream<LargeFileEvent> load() => service.loadToDisk(computer: _computer, path: _path, byteLength: file.length);

  test("loads the parts one after another into one file", () async {
    var running = 0;
    for (var part = 0; part < 3; part++) {
      answer(
        part: part,
        response: () async {
          expect(++running, 1);
          await pumpEventQueue();
          running--;
          return answerOf(part: part, changeMark: "m");
        },
      );
    }

    final events = await load().toList();

    expect(
      [for (final event in events.whereType<LargeFileProgress>()) event.loadedBytes],
      [
        filePartBytes,
        2 * filePartBytes,
        file.length,
      ],
    );
    final [finished] = events.whereType<LargeFileFinished>().toList();
    expect(File(finished.filePath).readAsBytesSync(), file);
  });

  test("goes on from the last finished part once the connection is back", () async {
    answer(part: 0, response: () => answerOf(part: 0, changeMark: "m"));
    // The computer goes offline and never answers.
    answer(part: 1, response: () => Completer<ApiResponse<FilePartResponse>>().future);
    answer(part: 2, response: () => answerOf(part: 2, changeMark: "m"));
    final events = <LargeFileEvent>[];
    final done = load().forEach(events.add);
    await untilCalled(() => api.readFilePart(computer: _computer, path: _path, part: 1));

    status.add(const ConnectionStatus.bridgeOffline(config: _config));
    await pumpEventQueue();
    expect(
      events.last,
      isA<LargeFileProgress>()
          .having((event) => event.waitsForConnection, "waitsForConnection", isTrue)
          .having((event) => event.loadedBytes, "loadedBytes", filePartBytes),
    );

    answer(part: 1, response: () => answerOf(part: 1, changeMark: "m"));
    status.add(_connected);
    await done;

    final [finished] = events.whereType<LargeFileFinished>().toList();
    expect(File(finished.filePath).readAsBytesSync(), file);
    verify(() => api.readFilePart(computer: _computer, path: _path, part: 0)).called(1);
  });

  test("stops at a changed file and leaves nothing on disk", () async {
    answer(part: 0, response: () => answerOf(part: 0, changeMark: "before"));
    answer(part: 1, response: () => answerOf(part: 1, changeMark: "after"));

    expect(await load().last, isA<FileLoadChanged>());
    expect(loadedFolders(), isEmpty);
  });

  test("never goes on with another computer's file", () async {
    answer(part: 0, response: () => answerOf(part: 0, changeMark: "m"));
    answer(
      part: 1,
      response: () => ApiResponse.error(ApiError.dartHttpClient(const OtherComputerConnectedException())),
    );

    expect(
      await load().last,
      isA<FileLoadStopped>().having((event) => event.reason, "reason", FileLoadStopReason.otherComputer),
    );
    expect(loadedFolders(), isEmpty);
  });

  test("a cancel deletes what is loaded, also while it waits for the connection", () async {
    answer(part: 0, response: () => answerOf(part: 0, changeMark: "m"));
    answer(part: 1, response: () => ApiResponse.error(ApiError.dartHttpClient(Exception("Relay is not connected"))));
    final waits = Completer<void>();
    final loading = load().listen((event) {
      if (event is LargeFileProgress && event.waitsForConnection) waits.complete();
    });
    await waits.future;
    status.add(const ConnectionStatus.bridgeOffline(config: _config));
    expect(loadedFolders(), hasLength(1));

    await loading.cancel();

    expect(loadedFolders(), isEmpty);
  });

  test("says before loading that the file does not fit", () async {
    space.set(bytes: file.length - 1);

    expect(await load().single, isA<LargeFileNeedsSpace>());
    verifyNever(() => api.readFilePart(computer: _computer, path: _path, part: 0));
    expect(loadedFolders(), isEmpty);
  });

  test("says that the disk filled up while loading", () async {
    answer(
      part: 0,
      response: () {
        // Writing fails, as on a full disk.
        for (final entry in loadedFolders()) {
          entry.deleteSync(recursive: true);
        }
        space.set(bytes: 5);
        return answerOf(part: 0, changeMark: "m");
      },
    );

    expect(await load().last, isA<LargeFileNeedsSpace>().having((event) => event.freeBytes, "freeBytes", 5));
  });

  test("reads only as many parts as asked for", () async {
    answer(part: 1, response: () => answerOf(part: 1, changeMark: "m"));

    final events = await service
        .readParts(computer: _computer, path: _path, firstPart: 1, maxParts: 1, changeMark: "m")
        .toList();

    expect(events.single, isA<FileLoadPart>());
  });
}
