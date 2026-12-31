import "package:drift/drift.dart";

/// A set of texts as one line each. None may hold a newline.
class const TextLinesConverter() extends TypeConverter<Set<String>, String> {
  @override
  Set<String> fromSql(String fromDb) => {
    for (final line in fromDb.split("\n"))
      if (line.isNotEmpty) line,
  };

  @override
  String toSql(Set<String> value) => (value.toList()..sort()).join("\n");
}
