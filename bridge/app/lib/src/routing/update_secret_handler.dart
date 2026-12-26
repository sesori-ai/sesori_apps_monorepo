import "package:sesori_shared/sesori_shared.dart";

import "../services/secret_label.dart";
import "../services/secret_run_service.dart";
import "request_handler.dart";

/// Handles `POST /secrets/update`: the user changes the name and note of a
/// kept secret. Succeeds when it is already gone.
class UpdateSecretHandler({required final SecretRunService _runs})
    extends BodyRequestHandler<UpdateSecretRequest, SuccessEmptyResponse> {
  this : super(method: HttpMethod.post, path: "/secrets/update", fromJson: UpdateSecretRequest.fromJson);

  @override
  Future<SuccessEmptyResponse> handle({
    required RelayRequest request,
    required UpdateSecretRequest body,
  }) async {
    requireNonEmpty(request: request, value: body.secretId, label: "secret id");
    try {
      await _runs.update(
        secretId: body.secretId,
        title: body.title,
        note: switch (body.note) {
          null => null,
          final note => (text: note.isEmpty ? null : note),
        },
      );
    } on SecretLabelRefusedException catch (error) {
      throw buildErrorResponse(request: request, status: 400, message: "invalid secret label: ${error.problem.name}");
    }
    return const SuccessEmptyResponse();
  }
}
