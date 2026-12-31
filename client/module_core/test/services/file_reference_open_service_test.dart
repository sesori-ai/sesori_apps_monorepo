import "package:mocktail/mocktail.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_dart_core/testing.dart";
import "package:test/test.dart";

class _Locality({required final String? _localBridgeId}) implements ActiveBridgeLocality {
  @override
  String? get localBridgeId => _localBridgeId;

  @override
  Stream<String?> get localBridgeIdStream => Stream.value(_localBridgeId);

  @override
  bool isLocalBridge({required String bridgeId}) => bridgeId == _localBridgeId;
}

const _reference = FileReference(absolutePath: "/work/repo/lib/main.dart", line: 12);

void main() {
  late MockConnectionService connection;
  late MockUrlLauncher launcher;

  setUpAll(() {
    registerFallbackValue(Uri());
    registerFallbackValue(UrlLaunchMode.externalApp);
  });

  setUp(() {
    connection = MockConnectionService();
    launcher = MockUrlLauncher();
    when(() => connection.activeConfig).thenReturn(
      const ServerConnectionConfig(relayUrl: "relay", authToken: null, bridgeId: "br_here"),
    );
  });

  FileReferenceOpenService service({required String? localBridgeId}) => FileReferenceOpenService(
    connectionService: connection,
    locality: _Locality(localBridgeId: localBridgeId),
    urlLauncher: launcher,
  );

  test("files are local only with a bridge on this computer", () {
    expect(service(localBridgeId: "br_here").hasLocalFiles, isTrue);
    expect(service(localBridgeId: "br_elsewhere").hasLocalFiles, isFalse);
    when(() => connection.activeConfig).thenReturn(null);
    expect(service(localBridgeId: "br_here").hasLocalFiles, isFalse);
  });

  test("opens a file on this computer in its default app", () async {
    when(() => launcher.launch(any(), mode: any(named: "mode"))).thenAnswer((_) async => true);

    final outcome = await service(localBridgeId: "br_here").open(
      computer: const OnlyComputer(bridgeId: "br_here"),
      reference: _reference,
    );

    expect(outcome, isA<FileReferenceOpenedLocally>());
    verify(() => launcher.launch(Uri.file("/work/repo/lib/main.dart"), mode: UrlLaunchMode.externalApp)).called(1);
  });

  test("asks for the preview when the bridge is on another computer", () async {
    final outcome = await service(localBridgeId: "br_elsewhere").open(
      computer: const OnlyComputer(bridgeId: "br_here"),
      reference: _reference,
    );

    expect(outcome, isA<FileReferenceNeedsPreview>());
    verifyNever(() => launcher.launch(any(), mode: any(named: "mode")));
  });

  test("a file of another computer than the connected one is previewed from there", () async {
    final outcome = await service(localBridgeId: "br_here").open(
      computer: const OnlyComputer(bridgeId: "br_elsewhere"),
      reference: _reference,
    );

    expect(
      outcome,
      isA<FileReferenceNeedsPreview>().having((outcome) => outcome.computer.bridgeId, "computer", "br_elsewhere"),
    );
    verifyNever(() => launcher.launch(any(), mode: any(named: "mode")));
  });

  test("asks for the preview when the file's computer is not known", () async {
    final outcome = await service(localBridgeId: "br_here").open(
      computer: const OnlyComputer(bridgeId: null),
      reference: _reference,
    );

    expect(outcome, isA<FileReferenceNeedsPreview>());
  });

  test("falls back to the preview when the default app does not open", () async {
    when(() => launcher.launch(any(), mode: any(named: "mode"))).thenAnswer((_) async => false);

    expect(
      await service(localBridgeId: "br_here").open(
        computer: const OnlyComputer(bridgeId: "br_here"),
        reference: _reference,
      ),
      isA<FileReferenceNeedsPreview>(),
    );
  });

  test("falls back to the preview when the launcher throws", () async {
    when(() => launcher.launch(any(), mode: any(named: "mode"))).thenThrow(StateError("no handler"));

    expect(
      await service(localBridgeId: "br_here").open(
        computer: const OnlyComputer(bridgeId: "br_here"),
        reference: _reference,
      ),
      isA<FileReferenceNeedsPreview>(),
    );
  });
}
