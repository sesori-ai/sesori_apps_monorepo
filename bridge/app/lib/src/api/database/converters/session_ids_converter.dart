import "package:drift/drift.dart";

/// A set of session ids as one line each. Session ids never hold a newline.
class const SessionIdsConverter() extends TypeConverter<Set<String>, String> {
  @override
  Set<String> fromSql(String fromDb) => {
    for (final id in fromDb.split("\n"))
      if (id.isNotEmpty) id,
  };

  @override
  String toSql(Set<String> value) => (value.toList()..sort()).join("\n");
}
