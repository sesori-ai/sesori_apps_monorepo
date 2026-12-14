import "package:sesori_shared/sesori_shared.dart";

import "../services/secret_run_service.dart";
import "request_handler.dart";

/// Handles `POST /secrets/remove`: the user deletes a kept secret, which
/// withdraws its runs still waiting for approval. Succeeds when it is
/// already gone.
class RemoveSecretHandler({required final SecretRunService _runs})
    extends BodyRequestHandler<RemoveSecretRequest, SuccessEmptyResponse> {
  this
    : super(
        method: HttpMethod.post,
        path: "/secrets/remove",
        fromJson: RemoveSecretRequest.fromJson,
      );

  @override
  Future<SuccessEmptyResponse> handle({required RelayRequest request, required RemoveSecretRequest body}) async {
    requireNonEmpty(request: request, value: body.secretId, label: "secret id");
    await _runs.remove(secretId: body.secretId);
    return const SuccessEmptyResponse();
  }
}
