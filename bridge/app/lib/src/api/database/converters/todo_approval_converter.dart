import "dart:convert";

import "package:drift/drift.dart";
import "package:sesori_shared/sesori_shared.dart";

class const TodoApprovalConverter() extends TypeConverter<SesoriInboxApproval, String> {
  @override
  SesoriInboxApproval fromSql(String fromDb) => SesoriInboxApproval.fromJson(jsonDecodeMap(fromDb));

  @override
  String toSql(SesoriInboxApproval value) => jsonEncode(value.toJson());
}
