import "package:drift/drift.dart";
import "package:drift/isolate.dart" show DriftRemoteException;
import "package:drift/native.dart" show SqliteException;

/// Leaves the values out of SQLite's errors, whose text quotes a failed
/// statement's parameters, and so what the user wrote, wherever it is logged
/// or shown. Kept are the error's type, code, SQLite's fixed text for that
/// code, and the stack trace. SQLite's own message goes too: a search's can
/// quote the search.
class DatabaseErrorInterceptor() extends QueryInterceptor {
  @override
  Future<void> runBatched(QueryExecutor executor, BatchedStatements statements) =>
      _withoutValues(run: () => super.runBatched(executor, statements));

  @override
  Future<void> runCustom(QueryExecutor executor, String statement, List<Object?> args) =>
      _withoutValues(run: () => super.runCustom(executor, statement, args));

  @override
  Future<int> runInsert(QueryExecutor executor, String statement, List<Object?> args) =>
      _withoutValues(run: () => super.runInsert(executor, statement, args));

  @override
  Future<int> runDelete(QueryExecutor executor, String statement, List<Object?> args) =>
      _withoutValues(run: () => super.runDelete(executor, statement, args));

  @override
  Future<int> runUpdate(QueryExecutor executor, String statement, List<Object?> args) =>
      _withoutValues(run: () => super.runUpdate(executor, statement, args));

  @override
  Future<List<Map<String, Object?>>> runSelect(QueryExecutor executor, String statement, List<Object?> args) =>
      _withoutValues(run: () => super.runSelect(executor, statement, args));

  Future<T> _withoutValues<T>({required Future<T> Function() run}) async {
    try {
      return await run();
    } on Object catch (error, stackTrace) {
      final cause = error is DriftRemoteException ? error.remoteCause : error;
      if (cause is! SqliteException) rethrow;
      Error.throwWithStackTrace(
        SqliteException(
          extendedResultCode: cause.extendedResultCode,
          message: cause.explanation ?? "no explanation",
        ),
        stackTrace,
      );
    }
  }
}
