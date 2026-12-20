import "dart:convert";

import "package:injectable/injectable.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_shared/sesori_shared.dart";

/// The auth server's Omnio voice test endpoints. The auth server holds the
/// Soniox key and the Omnio configuration; the phone gets only a single-use key
/// for one interaction.
@lazySingleton
class OmnioApi({required final AuthenticatedHttpApiClient _client}) {
  Future<ApiResponse<OmnioAccessResponse>> access() => _client.get(
    Uri.parse("$authBaseUrl/voice/omnio/access"),
    fromJson: (dynamic json) => OmnioAccessResponse.fromJson(jsonCastMap(json)),
  );

  Future<ApiResponse<OmnioInteractionResponse>> createInteraction({required OmnioInteractionRequest request}) =>
      _client.post(
        Uri.parse("$authBaseUrl/voice/omnio/interactions"),
        fromJson: (dynamic json) => OmnioInteractionResponse.fromJson(jsonCastMap(json)),
        body: jsonEncode(request.toJson()),
      );
}
