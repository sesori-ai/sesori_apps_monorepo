import "package:mocktail/mocktail.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_dart_core/src/api/filesystem_api.dart";
import "package:sesori_dart_core/src/capabilities/server_connection/request_computer.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../helpers/test_helpers.dart";

void main() {
  setUpAll(() => registerFallbackValue(const OnlyComputer(bridgeId: null)));

  late MockRelayHttpApiClient client;
  late FilesystemApi api;

  setUp(() {
    client = MockRelayHttpApiClient();
    api = FilesystemApi(client: client);
  });

  test("asks for a file preview that may be a PDF", () async {
    when(
      () => client.postDecodedInBackground<FilePreviewResponse>(
        path: "/filesystem/file",
        fromJson: any(named: "fromJson"),
        body: any(named: "body"),
        sensitiveResponse: true,
        timeout: const Duration(minutes: 2),
        computer: any(named: "computer"),
      ),
    ).thenAnswer((_) async => ApiResponse.success(const FilePreviewResponse.missing()));

    await api.readFilePreview(
      path: "/a/report.pdf",
      computer: const OnlyComputer(bridgeId: "bridge"),
    );

    verify(
      () => client.postDecodedInBackground<FilePreviewResponse>(
        path: "/filesystem/file",
        fromJson: any(named: "fromJson"),
        body: const FilePreviewRequest(path: "/a/report.pdf", acceptsPdf: true, acceptsVideo: true),
        sensitiveResponse: true,
        timeout: const Duration(minutes: 2),
        computer: any(named: "computer"),
      ),
    ).called(1);
  });
}
