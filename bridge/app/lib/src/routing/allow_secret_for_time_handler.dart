import "package:sesori_shared/sesori_shared.dart";

import "../services/secret_run_service.dart";
import "request_handler.dart";

/// Handles `POST /secrets/allow-for-time`: the user lets every agent that may
/// use a kept secret do so without asking for a time. Succeeds when it is
/// already gone.
class AllowSecretForTimeHandler({required final SecretRunService _runs})
    extends BodyRequestHandler<AllowSecretForTimeRequest, SuccessEmptyResponse> {
  this : super(method: HttpMethod.post, path: "/secrets/allow-for-time", fromJson: AllowSecretForTimeRequest.fromJson);

  @override
  Future<SuccessEmptyResponse> handle({
    required RelayRequest request,
    required AllowSecretForTimeRequest body,
  }) async {
    requireNonEmpty(request: request, value: body.secretId, label: "secret id");
    if (body.seconds < 1 || body.seconds > AllowSecretForTimeRequest.maxSeconds) {
      throw buildErrorResponse(request: request, status: 400, message: "invalid time");
    }
    await _runs.allowForTime(
      secretId: body.secretId,
      duration: Duration(seconds: body.seconds),
    );
    return const SuccessEmptyResponse();
  }
}
