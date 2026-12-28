/// [error] without its message, which can quote the user's words.
String describeStorageError({required Object error}) {
  final code = RegExp(r"SqliteException\((\d+)\)").firstMatch(error.toString())?.group(1);
  return "${error.runtimeType.toString()}, SQLite code ${code ?? "none"}";
}
