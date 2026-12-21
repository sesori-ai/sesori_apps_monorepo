import "package:http/http.dart" as http;
import "package:sesori_bridge/src/api/models/app_client_status_response.dart";
import "package:sesori_bridge/src/api/models/generate_session_metadata_response.dart";
import "package:sesori_bridge/src/api/models/product_analytics_preference_response.dart";
import "package:sesori_bridge/src/api/models/project_glossary_response.dart";
import "package:sesori_bridge/src/api/models/record_first_session_request.dart";
import "package:sesori_bridge/src/api/models/record_harness_turn_usage_request.dart";
import "package:sesori_bridge/src/api/sesori_server_api.dart";
import "package:sesori_bridge/src/auth/bridge_id_provider.dart";
import "package:sesori_bridge/src/foundation/abortable_request.dart";
import "package:sesori_bridge/src/repositories/session_metadata_repository.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

void main() {
  group("SessionMetadataRepository", () {
    test("passes messages through unchanged up to 500 characters", () async {
      final api = _FakeSesoriServerApi();
      final repository = SessionMetadataRepository(api: api, bridgeIdProvider: const _BridgeIdProvider("br_test0001"));
      final message = "x" * 500;

      final metadata = await repository.generateMetadata(firstMessage: message);

      expect(metadata, (title: "Generated title"));
      expect(
        api.requests.single,
        equals(GenerateSessionMetadataRequest(firstMessage: message, bridgeId: "br_test0001")),
      );
      expect(api.abortSignals.single.isAborted, isFalse);
    });

    test("truncates messages longer than 500 characters", () async {
      final api = _FakeSesoriServerApi();
      final repository = SessionMetadataRepository(api: api, bridgeIdProvider: const _BridgeIdProvider("br_test0001"));

      await repository.generateMetadata(firstMessage: "x" * 501);

      expect(api.requests.single.firstMessage, equals("x" * 500));
    });

    test("does not split a surrogate pair at the 500-code-unit boundary", () async {
      final api = _FakeSesoriServerApi();
      final repository = SessionMetadataRepository(api: api, bridgeIdProvider: const _BridgeIdProvider("br_test0001"));

      await repository.generateMetadata(firstMessage: "${"x" * 499}😀tail");

      expect(api.requests.single.firstMessage, equals("x" * 499));
    });

    test("translates HTTP aborts at the repository boundary", () async {
      final abort = http.RequestAbortedException(Uri.parse("https://auth.example.test/metadata"));
      final repository = SessionMetadataRepository(
        api: _FakeSesoriServerApi(failure: abort),
        bridgeIdProvider: const _BridgeIdProvider("br_test0001"),
      );

      await expectLater(
        repository.generateMetadata(firstMessage: "message"),
        throwsA(
          isA<SessionMetadataRequestAbortedException>().having(
            (error) => error.innerError,
            "innerError",
            same(abort),
          ),
        ),
      );
    });

    test("translates invalid API responses while preserving their cause", () async {
      const innerError = FormatException("invalid metadata response");
      final innerStackTrace = StackTrace.fromString("inner metadata response stack");
      final apiError = SesoriServerApiResponseException(
        method: "POST",
        uri: Uri.parse("https://auth.example.test/metadata"),
        innerError: innerError,
        innerStackTrace: innerStackTrace,
      );
      final repository = SessionMetadataRepository(
        api: _FakeSesoriServerApi(failure: apiError),
        bridgeIdProvider: const _BridgeIdProvider("br_test0001"),
      );

      await expectLater(
        repository.generateMetadata(firstMessage: "message"),
        throwsA(
          isA<SessionMetadataInvalidResponseException>()
              .having((error) => error.cause, "cause", same(apiError))
              .having((error) => error.causeStackTrace, "causeStackTrace", isNot(StackTrace.empty))
              .having((error) => error.innerError, "innerError", same(innerError))
              .having((error) => error.innerStackTrace, "innerStackTrace", same(innerStackTrace)),
        ),
      );
    });

    test("surfaces API failure unchanged", () async {
      const error = FormatException("invalid response");
      final repository = SessionMetadataRepository(
        api: _FakeSesoriServerApi(failure: error),
        bridgeIdProvider: const _BridgeIdProvider("br_test0001"),
      );

      await expectLater(
        repository.generateMetadata(firstMessage: "message"),
        throwsA(same(error)),
      );
    });

    test("aborts pending API requests when shutdown begins", () async {
      final api = _FakeSesoriServerApi();
      final repository = SessionMetadataRepository(api: api, bridgeIdProvider: const _BridgeIdProvider("br_test0001"));

      await repository.generateMetadata(firstMessage: "message");
      repository.beginShutdown();

      expect(api.abortSignals.single.isAborted, isTrue);
    });
  });
}

class _FakeSesoriServerApi({final Object? failure}) implements SesoriServerApi {
  final Object? error = failure;

  final List<GenerateSessionMetadataRequest> requests = [];
  final List<AbortSignal> abortSignals = [];

  @override
  Future<GenerateSessionMetadataResponse> generateSessionMetadata({
    required GenerateSessionMetadataRequest request,
    required AbortSignal abortSignal,
  }) async {
    requests.add(request);
    abortSignals.add(abortSignal);
    if (error case final error?) throw error;
    return const GenerateSessionMetadataResponse(title: "Generated title");
  }

  @override
  Future<AppClientStatusResponse> getAppClientStatus({required String accessToken}) => throw UnimplementedError();

  @override
  Future<ProjectGlossaryWordsResponse> getProjectGlossary({
    required ProjectGlossaryKey projectKey,
    required AbortSignal abortSignal,
  }) => throw UnimplementedError();

  @override
  Future<ProjectGlossaryAddedWordsResponse> addProjectGlossaryWords({
    required ProjectGlossaryWordsRequest request,
    required AbortSignal abortSignal,
  }) => throw UnimplementedError();

  @override
  Future<ProjectGlossaryRemovedWordsResponse> removeProjectGlossaryWords({
    required ProjectGlossaryWordsRequest request,
    required AbortSignal abortSignal,
  }) => throw UnimplementedError();

  @override
  Future<void> recordFirstSession({
    required RecordFirstSessionRequest request,
    required String accessToken,
    required AbortSignal abortSignal,
  }) => throw UnimplementedError();

  @override
  Future<ProductAnalyticsPreferenceResponse> getProductAnalyticsPreference({
    required String accessToken,
    required AbortSignal abortSignal,
  }) => throw UnimplementedError();

  @override
  Future<void> recordProductEvent({
    required RecordHarnessTurnUsageRequest request,
    required String accessToken,
    required AbortSignal abortSignal,
  }) => throw UnimplementedError();

  @override
  Future<GenerateVoiceSummaryResponse> generateVoiceSummary({
    required GenerateVoiceSummaryRequest request,
    required AbortSignal abortSignal,
  }) => throw UnimplementedError();
}

class const _BridgeIdProvider(@override final String? bridgeId) implements BridgeIdProvider;
