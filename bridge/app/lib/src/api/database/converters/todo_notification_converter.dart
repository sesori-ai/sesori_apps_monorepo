import "dart:convert";

import "package:drift/drift.dart";
import "package:sesori_shared/sesori_shared.dart";

class const TodoNotificationConverter() extends TypeConverter<SesoriInboxTodoNotification, String> {
  @override
  SesoriInboxTodoNotification fromSql(String fromDb) => SesoriInboxTodoNotification.fromJson(jsonDecodeMap(fromDb));

  @override
  String toSql(SesoriInboxTodoNotification value) => jsonEncode(value.toJson());
}
