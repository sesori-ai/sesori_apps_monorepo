import "dart:convert";

import "package:path/path.dart" as p;
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../foundation/session_archived_read_only_exception.dart";
import "../repositories/models/project_not_found_exception.dart";
import "../services/harness_account_not_found_exception.dart";
import "../services/plugin_authentication_conflict_exception.dart";
import "../services/plugin_management_plugin_not_found_exception.dart";
import "../services/scheduled_task_request_exception.dart";
import "../services/session_branch_refused_exception.dart";
import "../services/session_prompt_refused_exception.dart";
import "../services/stale_session_prompt_options_exception.dart";
import "http_method.dart";

export "http_method.dart";

abstract class GetRequestHandler<RES extends Object>({
  required super.path,
}) extends RequestHandlerBase {
  this : super(method: HttpMethod.get);

  Future<RES> handle({
    required RelayRequest request,
  });

  @override
  Future<RelayResponse> handleInternal({
    required RelayRequest request,
    required RequestTargetParams targetParams,
  }) async {
    final result = await handle(request: request);
    return buildOkJsonResponse(request: request, body: result);
  }
}

abstract class _BodyRequestHandlerBase<REQ, RES extends Object>({
  required super.method,
  required super.path,
  required final REQ Function(Map<String, dynamic> json) _fromJson,
}) extends RequestHandlerBase {
  @override
  Future<RelayResponse> handleInternal({
    required RelayRequest request,
    required RequestTargetParams targetParams,
  }) async {
    final body = request.body;
    if (body == null) {
      return buildErrorResponse(request: request, status: 400, message: "Bad Request: missing JSON body");
    }
    final Map<String, dynamic>? decoded;
    try {
      decoded = jsonDecodeMap(body);
    } catch (_) {
      return buildErrorResponse(request: request, status: 400, message: "Bad Request: malformed JSON");
    }
    final REQ bodyParsed;
    try {
      bodyParsed = _fromJson(decoded);
    } catch (error, stackTrace) {
      // A type error names only the expected and the found type. Any other
      // error can quote what the body holds, so its type alone is logged.
      final cause = error is TypeError ? error : error.runtimeType;
      Log.w("${request.method} ${request.path}: invalid JSON body", cause, stackTrace);
      return buildErrorResponse(
        request: request,
        status: 400,
        message: "Bad Request: invalid JSON body (${error.runtimeType.toString()})",
      );
    }
    final result = await handleParsed(request: request, body: bodyParsed, targetParams: targetParams);
    return buildOkJsonResponse(request: request, body: result);
  }

  Future<RES> handleParsed({
    required RelayRequest request,
    required REQ body,
    required RequestTargetParams targetParams,
  });
}

abstract class BodyRequestHandler<REQ, RES extends Object>({
  required super.method,
  required super.path,
  required super.fromJson,
}) extends _BodyRequestHandlerBase<REQ, RES> {
  @override
  Future<RES> handleParsed({
    required RelayRequest request,
    required REQ body,
    required RequestTargetParams targetParams,
  }) => handle(request: request, body: body);

  Future<RES> handle({
    required RelayRequest request,
    required REQ body,
  });
}

abstract class TargetBodyRequestHandler<REQ, RES extends Object>({
  required super.method,
  required super.path,
  required super.fromJson,
}) extends _BodyRequestHandlerBase<REQ, RES> {
  @override
  Future<RES> handleParsed({
    required RelayRequest request,
    required REQ body,
    required RequestTargetParams targetParams,
  }) => handle(
    request: request,
    body: body,
    pathParams: targetParams.pathParams,
  );

  Future<RES> handle({
    required RelayRequest request,
    required REQ body,
    required Map<String, String> pathParams,
  });
}

typedef RequestTargetParams = ({Map<String, String> pathParams, Map<String, String> queryParams});

/// A single interceptor in the request routing chain.
///
/// Subclasses declare their [method] and [path] pattern in the constructor.
/// [RequestRouter] compares the parsed request method and target against
/// [method] and [path], resolving `:param` placeholders automatically.
///
/// Example:
/// ```dart
/// class GetSessionMessagesHandler({required final SessionRepository _repository})
///     extends RequestHandlerBase {
///   this : super(method: HttpMethod.get, path: "/session/:id/message");
/// }
/// ```
abstract class const RequestHandlerBase({
  /// HTTP method this handler responds to.
  required final HttpMethod method,

  /// URL path pattern, optionally containing `:param` placeholders.
  /// Use `"*"` to match any path (catch-all).
  ///
  /// Examples: `"/project"`, `"/session/:id/message"`.
  required final String path,
}) {
  String get diagnosticLabel => "${method.diagnosticLabel} $path";

  // ── Matching ────────────────────────────────────────────────────────────────

  /// Matches the router's parsed method and target against this declaration.
  bool matches({required HttpMethod requestMethod, required Uri target}) {
    if (!method.matches(requestMethod: requestMethod)) return false;
    if (path == "*") return true;
    return _matchPathParams(requestPath: target.path, pattern: path) != null;
  }

  /// Extracts route values from the target parsed once by [RequestRouter].
  ({
    Map<String, String> pathParams,
    Map<String, String> queryParams,
  })
  extractTargetParams({required Uri target}) {
    final uri = target;
    final pathParams = path == "*"
        ? <String, String>{}
        : (_matchPathParams(requestPath: uri.path, pattern: path) ?? {});
    final queryParams = Map<String, String>.from(uri.queryParameters);
    return (pathParams: pathParams, queryParams: queryParams);
  }

  // ── Handler contract ────────────────────────────────────────────────────────

  /// Produces a [RelayResponse] for [request].
  ///
  /// Only called when [matches] returned `true` for the same request.
  ///
  /// [targetParams] contains values extracted from `:param` placeholders in
  /// [path] and key/value pairs from the query string.
  Future<RelayResponse> handleInternal({
    required RelayRequest request,
    required RequestTargetParams targetParams,
  });

  /// Runs [handleInternal] and maps the shared handler failures to responses.
  Future<RelayResponse> routeInternal({
    required RelayRequest request,
    required RequestTargetParams targetParams,
  }) async {
    try {
      return await handleInternal(request: request, targetParams: targetParams);
    } on ProjectNotFoundException {
      return buildErrorResponse(request: request, status: 404, message: "project not found");
    } on HarnessAccountNotFoundException {
      return buildErrorResponse(request: request, status: 404, message: "account not found");
    } on PluginManagementPluginNotFoundException {
      return buildErrorResponse(request: request, status: 404, message: "plugin not found");
    } on PluginAuthenticationConflictException catch (error) {
      return buildJsonErrorResponse(request: request, status: 409, body: error.conflict.toJson());
    } on SessionArchivedReadOnlyException catch (error) {
      return buildArchivedRejectionResponse(request: request, rejection: error.rejection);
    } on StaleSessionPromptOptionsException catch (error) {
      Log.w("${request.method} ${request.path}: stale session options", error, error.causeStackTrace);
      return buildStaleOptionsRejectionResponse(request: request, message: error.message);
    } on SessionPromptRefusedException catch (error) {
      Log.w("${request.method} ${request.path}: prompt refused", error.cause, error.causeStackTrace);
      return buildJsonErrorResponse(
        request: request,
        status: 409,
        body: SendPromptErrorResponse(
          code: SendPromptErrorCode.refused,
          message: error.userFacingReason,
          refusalReason: error.refusalReason,
        ).toJson(),
      );
    } on SessionBranchRefusedException catch (error) {
      Log.w("${request.method} ${request.path}: refused (${error.code.name})", error.cause, error.causeStackTrace);
      return buildJsonErrorResponse(
        request: request,
        status: 409,
        body: SessionBranchErrorResponse(code: error.code, message: error.message).toJson(),
      );
    } on ScheduledTaskRequestException catch (error) {
      return buildJsonErrorResponse(
        request: request,
        status: switch (error.code) {
          ScheduledTaskErrorCode.taskNotFound => 404,
          ScheduledTaskErrorCode.previousRunActive => 409,
          ScheduledTaskErrorCode.emptyName ||
          ScheduledTaskErrorCode.emptyPrompt ||
          ScheduledTaskErrorCode.unknownProject ||
          ScheduledTaskErrorCode.unknownHarness ||
          ScheduledTaskErrorCode.unknownTimeZone ||
          ScheduledTaskErrorCode.invalidSchedule ||
          ScheduledTaskErrorCode.hoursOutOfRange ||
          ScheduledTaskErrorCode.onceTimeInPast ||
          ScheduledTaskErrorCode.unsupportedByBridge ||
          ScheduledTaskErrorCode.unknown => 400,
        },
        body: ScheduledTaskErrorResponse(code: error.code).toJson(),
      );
    } on PluginPermissionEndedException catch (error) {
      return buildJsonErrorResponse(
        request: request,
        status: 409,
        body: PermissionReplyErrorResponse(
          code: switch (error.end) {
            PluginPermissionEnd.unanswered => PermissionReplyErrorCode.unanswered,
            PluginPermissionEnd.refusedOrUnanswered => PermissionReplyErrorCode.refusedOrUnanswered,
            PluginPermissionEnd.refusedInSesori ||
            PluginPermissionEnd.answeredElsewhere => PermissionReplyErrorCode.alreadyAnswered,
          },
        ).toJson(),
      );
    } on PluginOperationException catch (error, stackTrace) {
      Log.w("${request.method} ${request.path}: upstream failure", error, stackTrace);
      return buildErrorResponse(
        request: request,
        status: error.statusCode ?? 502,
        message: "Upstream failure (${error.runtimeType.toString()})",
      );
    } on RelayResponse catch (error, stackTrace) {
      if (error.status < 200 || error.status >= 300) return error;
      Log.w("${request.method} ${request.path}: handler threw success response", error, stackTrace);
      return buildErrorResponse(
        request: request,
        status: 500,
        message: "Internal Server Error: threw success response",
      );
    } on Object catch (error, stackTrace) {
      Log.w("${request.method} ${request.path}: handler failed", error, stackTrace);
      return buildErrorResponse(
        request: request,
        status: 500,
        message: "Internal Server Error (${error.runtimeType.toString()})",
      );
    }
  }

  // ── Shared helpers ──────────────────────────────────────────────────────────

  /// Builds a 200 JSON response.
  RelayResponse buildOkJsonResponse({required RelayRequest request, required Object body}) => RelayResponse(
    id: request.id,
    status: 200,
    headers: {"content-type": "application/json"},
    body: jsonEncode(body),
  );

  RelayResponse buildJsonErrorResponse({required RelayRequest request, required int status, required Object body}) =>
      RelayResponse(
        id: request.id,
        status: status,
        headers: {"content-type": "application/json"},
        body: jsonEncode(body),
      );

  /// Builds the 409 response every archived-session refusal shares.
  RelayResponse buildArchivedRejectionResponse({
    required RelayRequest request,
    required SessionArchivedRejection rejection,
  }) => buildJsonErrorResponse(request: request, status: 409, body: rejection.toJson());

  /// Builds the 409 response telling the client its session options selection
  /// (agent, model, or variant) is no longer offered and must be refreshed
  /// before resending.
  RelayResponse buildStaleOptionsRejectionResponse({required RelayRequest request, required String? message}) =>
      buildJsonErrorResponse(
        request: request,
        status: 409,
        body: SendPromptErrorResponse(
          code: SendPromptErrorCode.staleSessionOptions,
          message: message,
          refusalReason: null,
        ).toJson(),
      );

  String requireNonEmpty({required RelayRequest request, required String value, required String label}) {
    if (value.isEmpty) throw buildErrorResponse(request: request, status: 400, message: "empty $label");
    return value;
  }

  /// The path a file preview may read: [path] when it is absolute and has no
  /// `..` segment. Anything else is a client bug and gets a 400.
  String requirePreviewPath({required RelayRequest request, required String path}) {
    if (!p.isAbsolute(path)) {
      throw buildErrorResponse(request: request, status: 400, message: "path must be absolute");
    }
    if (p.split(path).contains("..")) {
      throw buildErrorResponse(request: request, status: 400, message: "path traversal not allowed");
    }
    return path;
  }

  /// Builds an error response with the given [status] and plain-text [message].
  RelayResponse buildErrorResponse({
    required RelayRequest request,
    required int status,
    required String message,
  }) => RelayResponse(
    id: request.id,
    status: status,
    headers: {},
    body: message,
  );

  // ── Path matching internals ─────────────────────────────────────────────────

  /// Matches [requestPath] against [pattern], returning extracted params or
  /// `null` when there is no match.
  ///
  /// Pattern segments starting with `:` are named placeholders that match any
  /// single path segment and capture its value.
  ///
  /// Example: `_matchPathParams(requestPath: "/session/abc/message", pattern: "/session/:id/message")`
  /// → `{"id": "abc"}`.
  static Map<String, String>? _matchPathParams({
    required String requestPath,
    required String pattern,
  }) {
    final patternSegs = pattern.split("/").where((s) => s.isNotEmpty).toList();
    final requestSegs = requestPath.split("/").where((s) => s.isNotEmpty).toList();

    if (patternSegs.length != requestSegs.length) return null;

    final params = <String, String>{};
    for (var i = 0; i < patternSegs.length; i++) {
      final pSeg = patternSegs[i];
      final rSeg = requestSegs[i];
      if (pSeg.startsWith(":")) {
        // Clients percent-encode ids (e.g. the "==" of an account id); Uri.path keeps that encoding.
        params[pSeg.substring(1)] = Uri.decodeComponent(rSeg);
      } else if (pSeg != rSeg) {
        return null;
      }
    }
    return params;
  }
}
