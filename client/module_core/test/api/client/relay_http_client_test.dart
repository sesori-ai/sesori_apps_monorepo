import "dart:async";

import "package:mocktail/mocktail.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_dart_core/src/api/client/relay_http_client.dart";
import "package:sesori_dart_core/src/capabilities/server_connection/request_computer.dart";
import "package:sesori_dart_core/testing.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

/// Counts the decodes [_countedValue] ran on whichever isolate reads it.
var _decodesOnThisIsolate = 0;

String _countedValue(Map<String, dynamic> json) {
  _decodesOnThisIsolate++;
  return json["value"] as String;
}

void main() {
  setUpAll(() {
    registerCoreFallbackValues();
    registerFallbackValue(
      const RelayRequest(id: "fake-id", method: "GET", path: "/", headers: {}, body: null),
    );
  });

  group("RelayHttpApiClient", () {
    late MockConnectionService mockConnectionService;
    late MockRelayClient mockRelayClient;
    late RelayHttpApiClient client;

    setUp(() {
      mockConnectionService = MockConnectionService();
      mockRelayClient = MockRelayClient();
      client = RelayHttpApiClient(mockConnectionService);
    });

    // ---------------------------------------------------------------------------
    // relay connected
    // ---------------------------------------------------------------------------

    group("relay connected", () {
      setUp(() {
        when(() => mockConnectionService.relayClient).thenReturn(mockRelayClient);
        when(() => mockRelayClient.isConnected).thenReturn(true);
      });

      test("GET sends request via relay and returns parsed response", () async {
        // Arrange
        when(
          () => mockRelayClient.sendRequest(
            request: any(named: "request"),
            timeout: any(named: "timeout"),
          ),
        ).thenAnswer(
          (_) async => const RelayResponse(
            id: "req-1",
            status: 200,
            headers: {},
            body: '{"value":"relay-result"}',
          ),
        );

        // Act
        final result = await client.get<String>(
          "/session",
          fromJson: (json) => json["value"] as String,
          computer: const ConnectedComputer(),
        );

        // Assert
        expect(result, isA<SuccessResponse<String>>());
        expect((result as SuccessResponse<String>).data, equals("relay-result"));
        final captured = verify(
          () => mockRelayClient.sendRequest(
            request: captureAny(named: "request"),
            timeout: const Duration(seconds: 30),
          ),
        ).captured;
        final request = captured.first as RelayRequest;
        expect(request.method, equals("GET"));
        expect(request.path, contains("/session"));
        expect(request.acceptsDeflatedResponse, isTrue);
      });

      test("POST sends request via relay and returns parsed response", () async {
        // Arrange
        when(
          () => mockRelayClient.sendRequest(
            request: any(named: "request"),
            timeout: any(named: "timeout"),
          ),
        ).thenAnswer(
          (_) async => const RelayResponse(
            id: "req-1",
            status: 200,
            headers: {},
            body: '{"value":"ok"}',
          ),
        );

        // Act
        final result = await client.post<String>(
          "/session",
          fromJson: (json) => json["value"] as String,
          body: {"key": "value"},
          computer: const ConnectedComputer(),
        );

        // Assert
        expect(result, isA<SuccessResponse<String>>());
        final captured = verify(
          () => mockRelayClient.sendRequest(
            request: captureAny(named: "request"),
            timeout: const Duration(seconds: 30),
          ),
        ).captured;
        final request = captured.first as RelayRequest;
        expect(request.method, equals("POST"));
        expect(request.path, contains("/session"));
        expect(request.acceptsDeflatedResponse, isTrue);
      });

      test("a background-decoded POST parses off this isolate and still reports bad JSON", () async {
        final bodies = ['{"value":"ok"}', '{"value":'];
        when(
          () => mockRelayClient.sendRequest(
            request: any(named: "request"),
            timeout: any(named: "timeout"),
          ),
        ).thenAnswer((_) async => RelayResponse(id: "req", status: 200, headers: const {}, body: bodies.removeAt(0)));

        final decoded = await client.postDecodedInBackground<String>(
          path: "/session/messages/through",
          fromJson: _countedValue,
          body: {"key": "value"},
          sensitiveResponse: false,
          timeout: RelayHttpApiClient.defaultRequestTimeout,
          computer: const ConnectedComputer(),
        );
        final malformed = await client.postDecodedInBackground<String>(
          path: "/session/messages/through",
          fromJson: _countedValue,
          body: {"key": "value"},
          sensitiveResponse: false,
          timeout: RelayHttpApiClient.defaultRequestTimeout,
          computer: const ConnectedComputer(),
        );

        expect(decoded, isA<SuccessResponse<String>>().having((response) => response.data, "data", "ok"));
        expect(_decodesOnThisIsolate, 0, reason: "the decode ran on another isolate");
        expect(
          malformed,
          isA<ErrorResponse<String>>().having((response) => response.error, "error", isA<JsonParsingError>()),
        );
      });

      test("a background-decoded GET parses off this isolate", () async {
        when(
          () => mockRelayClient.sendRequest(
            request: any(named: "request"),
            timeout: any(named: "timeout"),
          ),
        ).thenAnswer((_) async => const RelayResponse(id: "req", status: 200, headers: {}, body: '{"value":"ok"}'));

        final decodesBefore = _decodesOnThisIsolate;
        final decoded = await client.getDecodedInBackground<String>(
          path: "/projects",
          fromJson: _countedValue,
          computer: const ConnectedComputer(),
        );

        expect(decoded, isA<SuccessResponse<String>>().having((response) => response.data, "data", "ok"));
        expect(_decodesOnThisIsolate, decodesBefore, reason: "the decode ran on another isolate");
        final request =
            verify(
                  () => mockRelayClient.sendRequest(
                    request: captureAny(named: "request"),
                    timeout: const Duration(seconds: 30),
                  ),
                ).captured.single
                as RelayRequest;
        expect(request.method, equals("GET"));
        expect(request.acceptsDeflatedResponse, isTrue);
      });

      test("attachment POST uses its longer timeout and asks for a plain response", () async {
        const timeout = Duration(minutes: 2);
        when(
          () => mockRelayClient.sendRequest(
            request: any(named: "request"),
            timeout: any(named: "timeout"),
          ),
        ).thenAnswer(
          (_) async => const RelayResponse(
            id: "req-1",
            status: 200,
            headers: {},
            body: '{"mime":"image/png","base64":"AQID","byteLength":3}',
          ),
        );

        final result = await client.postWithTimeout<SessionAttachmentResponse>(
          "/session/attachment",
          fromJson: SessionAttachmentResponse.fromJson,
          body: const SessionAttachmentRequest(
            sessionId: "session-1",
            attachmentId: "attachment-1",
            rendition: SessionAttachmentRendition.original,
          ),
          timeout: timeout,
          computer: const ConnectedComputer(),
        );

        expect(result, isA<SuccessResponse<SessionAttachmentResponse>>());
        final verification = verify(
          () => mockRelayClient.sendRequest(
            request: captureAny(named: "request"),
            timeout: timeout,
          ),
        )..called(1);
        final request = verification.captured.single as RelayRequest;
        expect(request.path, "/session/attachment");
        expect(request.acceptsDeflatedResponse, isFalse);
        expect(
          SessionAttachmentRequest.fromJson(jsonDecodeMap(request.body ?? fail("no request body"))),
          const SessionAttachmentRequest(
            sessionId: "session-1",
            attachmentId: "attachment-1",
            rendition: SessionAttachmentRendition.original,
          ),
        );
      });

      for (final malformedJson in [true, false]) {
        test("ordinary parsing diagnostics omit session content (syntax=$malformedJson)", () async {
          const secret = "private-conversation-text";
          final body = malformedJson ? '{"value":"$secret", !}' : '{"value":"$secret"}';
          final logs = <String>[];
          when(
            () => mockRelayClient.sendRequest(
              request: any(named: "request"),
              timeout: any(named: "timeout"),
            ),
          ).thenAnswer((_) async => RelayResponse(id: "req", status: 200, headers: const {}, body: body));
          final result = await runZoned(
            () => client.get<int>(
              "/session/messages",
              fromJson: (json) => json["value"] as int,
              computer: const ConnectedComputer(),
            ),
            zoneSpecification: ZoneSpecification(print: (_, _, _, line) => logs.add(line)),
          );
          final error = (result as ErrorResponse<int>).error as JsonParsingError;
          expect(error.jsonString, body);
          expect(error.toString(), isNot(contains(secret)));
          expect(logs.join("\n"), isNot(contains(secret)));
          expect(error.innerError, malformedJson ? isA<FormatException>() : isA<TypeError>());
          expect(logs.join("\n"), contains(malformedJson ? "offset=" : "not a subtype"));
          expect(logs.join("\n"), contains("relay_http_client.dart"));
        });
      }

      test("malformed attachment response redacts decrypted content", () async {
        const secret = "secret-attachment-base64";
        final logs = <String>[];
        when(
          () => mockRelayClient.sendRequest(
            request: any(named: "request"),
            timeout: any(named: "timeout"),
          ),
        ).thenAnswer(
          (_) async => const RelayResponse(
            id: "req-1",
            status: 200,
            headers: {},
            body: '{"mime":"image/png","base64":"secret-attachment-base64","byteLength":"invalid"}',
          ),
        );

        final result = await runZoned(
          () => client.postWithTimeout<SessionAttachmentResponse>(
            "/session/attachment",
            fromJson: SessionAttachmentResponse.fromJson,
            body: const SessionAttachmentRequest(
              sessionId: "session-1",
              attachmentId: "attachment-1",
              rendition: SessionAttachmentRendition.thumbnail,
            ),
            timeout: const Duration(minutes: 2),
            computer: const ConnectedComputer(),
          ),
          zoneSpecification: ZoneSpecification(
            print: (_, _, _, line) => logs.add(line),
          ),
        );

        final error = (result as ErrorResponse<SessionAttachmentResponse>).error as JsonParsingError;
        expect(error.jsonString, "Sensitive response omitted");
        expect(error.innerError, isA<TypeError>());
        expect(error.jsonString, isNot(contains(secret)));
        expect(logs.join("\n"), isNot(contains(secret)));
        expect(error.toString(), isNot(contains(secret)));
      });

      test("attachment error response redacts decrypted content", () async {
        const secret = "secret-attachment-error";
        when(
          () => mockRelayClient.sendRequest(
            request: any(named: "request"),
            timeout: any(named: "timeout"),
          ),
        ).thenAnswer(
          (_) async => const RelayResponse(id: "req-1", status: 404, headers: {}, body: secret),
        );

        final result = await client.postWithTimeout<SessionAttachmentResponse>(
          "/session/attachment",
          fromJson: SessionAttachmentResponse.fromJson,
          body: const SessionAttachmentRequest(
            sessionId: "session-1",
            attachmentId: "attachment-1",
            rendition: SessionAttachmentRendition.thumbnail,
          ),
          timeout: const Duration(minutes: 2),
          computer: const ConnectedComputer(),
        );

        final error = (result as ErrorResponse<SessionAttachmentResponse>).error as NonSuccessCodeError;
        expect(error.rawErrorString, isNull);
        expect(error.toString(), isNot(contains(secret)));
      });

      test("PATCH sends request via relay and returns parsed response", () async {
        // Arrange
        when(
          () => mockRelayClient.sendRequest(
            request: any(named: "request"),
            timeout: any(named: "timeout"),
          ),
        ).thenAnswer(
          (_) async => const RelayResponse(
            id: "req-1",
            status: 200,
            headers: {},
            body: '{"value":"ok"}',
          ),
        );

        // Act
        final result = await client.patch<String>(
          "/session/1",
          fromJson: (json) => json["value"] as String,
          body: {"key": "value"},
          computer: const ConnectedComputer(),
        );

        // Assert
        expect(result, isA<SuccessResponse<String>>());
        final captured = verify(
          () => mockRelayClient.sendRequest(
            request: captureAny(named: "request"),
            timeout: const Duration(seconds: 30),
          ),
        ).captured;
        final request = captured.first as RelayRequest;
        expect(request.method, equals("PATCH"));
        expect(request.path, contains("/session/1"));
        expect(request.acceptsDeflatedResponse, isTrue);
      });

      test("DELETE sends request via relay and returns parsed response", () async {
        // Arrange
        when(
          () => mockRelayClient.sendRequest(
            request: any(named: "request"),
            timeout: any(named: "timeout"),
          ),
        ).thenAnswer(
          (_) async => const RelayResponse(
            id: "req-1",
            status: 200,
            headers: {},
            body: "{}",
          ),
        );

        // Act
        final result = await client.delete<String>(
          "/session/1",
          fromJson: (json) => json.toString(),
          computer: const ConnectedComputer(),
        );

        // Assert
        expect(result, isA<SuccessResponse<String>>());
        final captured = verify(
          () => mockRelayClient.sendRequest(
            request: captureAny(named: "request"),
            timeout: const Duration(seconds: 30),
          ),
        ).captured;
        final request = captured.first as RelayRequest;
        expect(request.method, equals("DELETE"));
        expect(request.path, contains("/session/1"));
        expect(request.acceptsDeflatedResponse, isTrue);
      });

      test("relay exception is mapped to GenericError", () async {
        // Arrange
        when(
          () => mockRelayClient.sendRequest(
            request: any(named: "request"),
            timeout: any(named: "timeout"),
          ),
        ).thenThrow(Exception("Relay transport failed"));

        // Act
        final result = await client.get<String>(
          "/session",
          fromJson: (json) => json.toString(),
          computer: const ConnectedComputer(),
        );

        // Assert
        expect(result, isA<ErrorResponse<String>>());
        final error = (result as ErrorResponse<String>).error;
        expect(error, isA<GenericError>());
      });

      test("appends query parameters to the relay request path", () async {
        // Arrange
        when(
          () => mockRelayClient.sendRequest(
            request: any(named: "request"),
            timeout: any(named: "timeout"),
          ),
        ).thenAnswer(
          (_) async => const RelayResponse(id: "req-3", status: 200, headers: {}, body: "{}"),
        );

        // Act
        await client.get<String>(
          "/search",
          fromJson: (json) => json.toString(),
          queryParameters: {"q": "flutter", "limit": "10"},
          computer: const ConnectedComputer(),
        );

        // Assert
        final captured = verify(
          () => mockRelayClient.sendRequest(
            request: captureAny(named: "request"),
            timeout: const Duration(seconds: 30),
          ),
        ).captured;
        final request = captured.first as RelayRequest;
        final uri = Uri.parse(request.path);
        expect(uri.queryParameters["q"], equals("flutter"));
        expect(uri.queryParameters["limit"], equals("10"));
      });

      test("merges custom headers with request headers", () async {
        // Arrange
        when(
          () => mockRelayClient.sendRequest(
            request: any(named: "request"),
            timeout: any(named: "timeout"),
          ),
        ).thenAnswer(
          (_) async => const RelayResponse(id: "req-4", status: 200, headers: {}, body: "{}"),
        );

        // Act
        await client.get<String>(
          "/session",
          fromJson: (json) => json.toString(),
          headers: {"x-project-id": "/home/user/project"},
          computer: const ConnectedComputer(),
        );

        // Assert
        final captured = verify(
          () => mockRelayClient.sendRequest(
            request: captureAny(named: "request"),
            timeout: const Duration(seconds: 30),
          ),
        ).captured;
        final request = captured.first as RelayRequest;
        expect(request.headers["x-project-id"], equals("/home/user/project"));
      });

      test("merges custom headers with content-type header for POST", () async {
        // Arrange
        when(
          () => mockRelayClient.sendRequest(
            request: any(named: "request"),
            timeout: any(named: "timeout"),
          ),
        ).thenAnswer(
          (_) async => const RelayResponse(id: "req-5", status: 200, headers: {}, body: "{}"),
        );

        // Act
        await client.post<String>(
          "/session",
          fromJson: (json) => json.toString(),
          body: {"key": "value"},
          headers: {"x-project-id": "/home/user/project"},
          computer: const ConnectedComputer(),
        );

        // Assert
        final captured = verify(
          () => mockRelayClient.sendRequest(
            request: captureAny(named: "request"),
            timeout: const Duration(seconds: 30),
          ),
        ).captured;
        final request = captured.first as RelayRequest;
        expect(request.headers["x-project-id"], equals("/home/user/project"));
        expect(request.headers["content-type"], equals("application/json"));
      });
    });

    // ---------------------------------------------------------------------------
    // relay disconnected
    // ---------------------------------------------------------------------------

    group("relay disconnected", () {
      test("GET returns DartHttpClientError when relayClient is null", () async {
        // Arrange
        when(() => mockConnectionService.relayClient).thenReturn(null);

        // Act
        final result = await client.get<String>(
          "/health",
          fromJson: (json) => json.toString(),
          computer: const ConnectedComputer(),
        );

        // Assert
        expect(result, isA<ErrorResponse<String>>());
        final error = (result as ErrorResponse<String>).error;
        expect(error, isA<DartHttpClientError>());
      });

      test("GET returns DartHttpClientError when relay isConnected is false", () async {
        // Arrange
        when(() => mockConnectionService.relayClient).thenReturn(mockRelayClient);
        when(() => mockRelayClient.isConnected).thenReturn(false);

        // Act
        final result = await client.get<String>(
          "/health",
          fromJson: (json) => json.toString(),
          computer: const ConnectedComputer(),
        );

        // Assert
        expect(result, isA<ErrorResponse<String>>());
        final error = (result as ErrorResponse<String>).error;
        expect(error, isA<DartHttpClientError>());
      });

      test("POST returns DartHttpClientError when relay is not connected", () async {
        // Arrange
        when(() => mockConnectionService.relayClient).thenReturn(null);

        // Act
        final result = await client.post<String>(
          "/session",
          fromJson: (json) => json.toString(),
          body: null,
          computer: const ConnectedComputer(),
        );

        // Assert
        expect(result, isA<ErrorResponse<String>>());
        final error = (result as ErrorResponse<String>).error;
        expect(error, isA<DartHttpClientError>());
      });

      test("PATCH returns DartHttpClientError when relay is not connected", () async {
        // Arrange
        when(() => mockConnectionService.relayClient).thenReturn(null);

        // Act
        final result = await client.patch<String>(
          "/session/1",
          fromJson: (json) => json.toString(),
          body: null,
          computer: const ConnectedComputer(),
        );

        // Assert
        expect(result, isA<ErrorResponse<String>>());
        final error = (result as ErrorResponse<String>).error;
        expect(error, isA<DartHttpClientError>());
      });

      test("DELETE returns DartHttpClientError when relay is not connected", () async {
        // Arrange
        when(() => mockConnectionService.relayClient).thenReturn(null);

        // Act
        final result = await client.delete<String>(
          "/session/1",
          fromJson: (json) => json.toString(),
          computer: const ConnectedComputer(),
        );

        // Assert
        expect(result, isA<ErrorResponse<String>>());
        final error = (result as ErrorResponse<String>).error;
        expect(error, isA<DartHttpClientError>());
      });
    });

    // ---------------------------------------------------------------------------
    // auth error mapping
    // ---------------------------------------------------------------------------

    group("auth error mapping", () {
      test("401 relay response is mapped to NotAuthenticatedError", () async {
        // Arrange
        when(() => mockConnectionService.relayClient).thenReturn(mockRelayClient);
        when(() => mockRelayClient.isConnected).thenReturn(true);
        when(
          () => mockRelayClient.sendRequest(
            request: any(named: "request"),
            timeout: any(named: "timeout"),
          ),
        ).thenAnswer(
          (_) async => const RelayResponse(
            id: "req-1",
            status: 401,
            headers: {},
            body: "Unauthorized",
          ),
        );

        // Act
        final result = await client.get<String>(
          "/protected",
          fromJson: (json) => json.toString(),
          computer: const ConnectedComputer(),
        );

        // Assert: 401 should be re-mapped to NotAuthenticatedError
        expect(result, isA<ErrorResponse<String>>());
        final error = (result as ErrorResponse<String>).error;
        expect(error, isA<NotAuthenticatedError>());
      });
    });
  });
}
