import "dart:convert";

import "package:drift/drift.dart";
import "package:sesori_shared/sesori_shared.dart";

class const SendPromptRequestConverter() extends TypeConverter<SendPromptRequest, String> {
  @override
  SendPromptRequest fromSql(String fromDb) => SendPromptRequest.fromJson(jsonDecodeMap(fromDb));

  @override
  String toSql(SendPromptRequest value) => jsonEncode(value.toJson());
}
