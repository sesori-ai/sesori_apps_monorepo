import "package:sesori_shared/sesori_shared.dart";

import "../services/secret_run_service.dart";
import "request_handler.dart";

/// Handles `POST /secrets/always-allow`: the user sets whether runs with a
/// kept secret skip approval. Succeeds when it is already gone.
class SetSecretAlwaysAllowedHandler({required final SecretRunService _runs})
    extends BodyRequestHandler<SetSecretAlwaysAllowedRequest, SuccessEmptyResponse> {
  this
    : super(
        method: HttpMethod.post,
        path: "/secrets/always-allow",
        fromJson: SetSecretAlwaysAllowedRequest.fromJson,
      );

  @override
  Future<SuccessEmptyResponse> handle({
    required RelayRequest request,
    required SetSecretAlwaysAllowedRequest body,
  }) async {
    requireNonEmpty(request: request, value: body.secretId, label: "secret id");
    await _runs.setAlwaysAllowed(secretId: body.secretId, alwaysAllowed: body.alwaysAllowed);
    return const SuccessEmptyResponse();
  }
}
