import "package:injectable/injectable.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../api/calendar_api.dart";

/// The duties of Sesori's profiles on the connected computer.
@lazySingleton
class CalendarRepository({required final CalendarApi _api}) {
  /// [profileId]'s duties and every time they fire in the next 14 days.
  Future<ApiResponse<SesoriCalendar>> loadCalendar({required String profileId}) =>
      _api.getCalendar(profileId: profileId);
}
