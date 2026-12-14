import "package:sesori_shared/sesori_shared.dart";

import "../services/secret_run_service.dart";
import "request_handler.dart";

/// Handles `GET /secrets`: the secrets the bridge keeps, newest first,
/// without their values.
class GetSecretsHandler({required final SecretRunService _runs}) extends GetRequestHandler<SesoriSecretList> {
  this : super(path: "/secrets");

  @override
  Future<SesoriSecretList> handle({required RelayRequest request}) => _runs.list();
}
