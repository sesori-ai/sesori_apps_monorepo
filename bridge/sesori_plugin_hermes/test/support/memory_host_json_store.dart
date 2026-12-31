import "dart:async";

import "package:sesori_plugin_interface/sesori_plugin_interface.dart";

class MemoryHostJsonStore() implements HostJsonStore {
  final Map<String, String> files = {};
  final Map<String, MemoryHostJsonStore> scopes = {};

  @override
  HostJsonStore scope({required String directoryName}) => scopes.putIfAbsent(directoryName, MemoryHostJsonStore.new);

  @override
  Future<String?> readRestricted({required String name}) => read(name: name);

  @override
  Future<void> deleteRestricted({required String name}) => delete(name: name);

  @override
  Future<String?> read({required String name}) async => files[name];

  @override
  Future<void> writeRestricted({required String name, required String contents}) =>
      write(name: name, contents: contents);

  @override
  Future<void> write({required String name, required String contents}) async {
    files[name] = contents;
  }

  @override
  Future<void> delete({required String name}) async {
    files.remove(name);
  }

  @override
  Future<void> quarantine({
    required String name,
    required String quarantinedName,
  }) async {
    final contents = files.remove(name);
    if (contents != null) files[quarantinedName] = contents;
  }

  @override
  Future<String?> update({
    required String name,
    required FutureOr<String?> Function(String? current) transform,
  }) async {
    final contents = await transform(files[name]);
    if (contents == null) {
      files.remove(name);
    } else {
      files[name] = contents;
    }
    return contents;
  }
}
