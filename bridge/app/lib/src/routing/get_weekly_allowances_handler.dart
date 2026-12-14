import "package:sesori_shared/sesori_shared.dart";

import "../repositories/weekly_allowance_repository.dart";
import "request_handler.dart";

class GetWeeklyAllowancesHandler({required final WeeklyAllowanceRepository _repository})
    extends GetRequestHandler<WeeklyAllowanceListResponse> {
  this : super(path: "/weekly-allowances");

  @override
  Future<WeeklyAllowanceListResponse> handle({required RelayRequest request}) async =>
      WeeklyAllowanceListResponse(allowances: await _repository.read());
}
