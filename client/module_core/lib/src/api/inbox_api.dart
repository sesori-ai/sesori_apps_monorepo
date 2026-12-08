import "package:injectable/injectable.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_shared/sesori_shared.dart";

import "client/relay_http_client.dart";

/// The question pages and To-dos Sesori files for the user, per profile.
@lazySingleton
class InboxApi({required final RelayHttpApiClient _client}) {
  Future<ApiResponse<SesoriInbox>> getInbox({required String profileId}) =>
      _client.get("/inbox", fromJson: SesoriInbox.fromJson, queryParameters: {"profile": profileId});
}
