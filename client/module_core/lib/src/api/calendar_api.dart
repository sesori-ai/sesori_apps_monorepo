import "package:injectable/injectable.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../capabilities/server_connection/request_computer.dart";
import "client/relay_http_client.dart";

/// The duties of a Sesori profile and when they fire next.
@lazySingleton
class CalendarApi({required final RelayHttpApiClient _client}) {
  Future<ApiResponse<SesoriCalendar>> getCalendar({required String profileId}) => _client.get(
    "/calendar",
    fromJson: SesoriCalendar.fromJson,
    queryParameters: {"profile": profileId},
    computer: const ConnectedComputer(),
  );
}
