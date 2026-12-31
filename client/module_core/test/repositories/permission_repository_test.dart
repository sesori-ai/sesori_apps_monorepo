import "package:mocktail/mocktail.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_dart_core/src/api/permission_api.dart";
import "package:sesori_dart_core/src/capabilities/server_connection/request_computer.dart";
import "package:sesori_dart_core/src/repositories/models/permission_reply_result.dart";
import "package:sesori_dart_core/src/repositories/permission_repository.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

class _MockPermissionApi() extends Mock implements PermissionApi;

void main() {
  setUpAll(() => registerFallbackValue(const OnlyComputer(bridgeId: null)));

  late _MockPermissionApi api;
  late PermissionRepository repository;

  setUpAll(() {
    registerFallbackValue(PermissionReply.once);
    registerFallbackValue(const OnlyComputer(bridgeId: null));
  });

  setUp(() {
    api = _MockPermissionApi();
    repository = PermissionRepository(api: api);
  });

  void stubReply(ApiResponse<void> response) => when(
    () => api.replyToPermission(
      computer: any(named: "computer"),
      requestId: any(named: "requestId"),
      sessionId: any(named: "sessionId"),
      reply: any(named: "reply"),
    ),
  ).thenAnswer((_) async => response);

  Future<ApiResponse<PermissionReplyResult>> reply() => repository.replyToPermission(
    computer: const OnlyComputer(bridgeId: "bridge-a"),
    requestId: "perm-1",
    sessionId: "session-1",
    reply: PermissionReply.once,
  );

  Matcher settledAs(PermissionReplyResult result) =>
      isA<SuccessResponse<PermissionReplyResult>>().having((response) => response.data, "data", result);

  test("a reply the bridge took is settled", () async {
    stubReply(ApiResponse.success(null));

    expect(await reply(), settledAs(PermissionReplyResult.settled));
  });

  test("a 409 that names how the request ended says so, and any other body does not", () async {
    for (final (body, expected) in [
      ('{"code":"unanswered"}', PermissionReplyResult.unanswered),
      ('{"code":"refusedOrUnanswered"}', PermissionReplyResult.refusedOrUnanswered),
      ('{"code":"alreadyAnswered"}', PermissionReplyResult.alreadyAnswered),
      ('{"code":"a newer reason"}', PermissionReplyResult.settled),
      ('{"sessionId":"session-1","reason":"archivedReadOnly"}', PermissionReplyResult.settled),
      (null, PermissionReplyResult.settled),
    ]) {
      stubReply(ApiResponse.error(ApiError.nonSuccessCode(errorCode: 409, rawErrorString: body)));

      expect(await reply(), settledAs(expected), reason: body);
    }
  });

  test("a 409 is an answered request the bridge could not apply, not a failure", () async {
    stubReply(
      ApiResponse.error(
        ApiError.nonSuccessCode(
          errorCode: 409,
          rawErrorString: "The task changed since this was proposed, so nothing was applied.",
        ),
      ),
    );

    expect(await reply(), settledAs(PermissionReplyResult.settled));
  });

  test("a 404 is a request no longer pending, for example answered elsewhere, not a failure", () async {
    stubReply(ApiResponse.error(ApiError.nonSuccessCode(errorCode: 404, rawErrorString: "Permission not found")));

    expect(await reply(), settledAs(PermissionReplyResult.settled));
  });

  test("any other error stays a failure", () async {
    final error = ApiError.nonSuccessCode(errorCode: 500, rawErrorString: null);
    stubReply(ApiResponse.error(error));

    expect(
      await reply(),
      isA<ErrorResponse<PermissionReplyResult>>().having((response) => response.error, "error", error),
    );
  });
}
