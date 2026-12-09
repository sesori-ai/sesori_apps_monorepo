/// Where a harness keeps its session history on this computer, so Sesori can
/// read past sessions on its first run, once the user agrees.
///
/// [path] is absolute: a directory or a database file. [layout] says, in a
/// short phrase for an agent reading the store, how sessions are kept under
/// it, such as "one JSONL transcript per session, in a folder per project".
final class const PluginSessionHistoryStore({required final String path, required final String layout});
