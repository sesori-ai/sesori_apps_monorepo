import "package:drift/drift.dart";
import "package:drift/isolate.dart" show DriftRemoteException;
import "package:drift/native.dart" show SqliteException;

/// Leaves the values out of SQLite's errors, whose text quotes a failed
/// statement's parameters, and so what the user wrote, wherever it is logged
/// or shown. Kept are the error's type, code, SQLite's fixed text for that
/// code, and the stack trace. SQLite's own message goes too: a search's can
/// quote the search. Of any other failure of a statement only the type is kept,
/// since drift quotes the values too, such as when the database is closed.
class DatabaseErrorInterceptor() extends QueryInterceptor {
  /// Creating, migrating and preparing the database run on the inner executor,
  /// so their statements pass here only.
  @override
  Future<bool> ensureOpen(QueryExecutor executor, QueryExecutorUser user) async {
    try {
      return await super.ensureOpen(executor, user);
    } on Object catch (error, stackTrace) {
      // Any other error here is a migration's own, which says what to do.
      final cause = _causeOf(error: error);
      if (cause is! SqliteException) rethrow;
      Error.throwWithStackTrace(_explained(error: cause), stackTrace);
    }
  }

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
    } on CancellationException {
      rethrow;
    } on Object catch (error, stackTrace) {
      final cause = _causeOf(error: error);
      Error.throwWithStackTrace(
        cause is SqliteException
            ? _explained(error: cause)
            : StateError("Database statement failed (${cause.runtimeType.toString()})"),
        stackTrace,
      );
    }
  }

  /// A failure while opening crosses to drift's isolate and back, so it is wrapped twice.
  static Object _causeOf({required Object error}) =>
      error is DriftRemoteException ? _causeOf(error: error.remoteCause) : error;

  static SqliteException _explained({required SqliteException error}) => SqliteException(
    extendedResultCode: error.extendedResultCode,
    message: error.explanation ?? "no explanation",
  );
}
