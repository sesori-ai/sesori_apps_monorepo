import "dart:io";

/// Platform lookup of this app's own cache folder. Unlike the temporary
/// directory, which Linux shares between all apps, nothing else writes there.
abstract interface class ApplicationCacheDirectoryProvider() {
  Future<Directory> applicationCacheDirectory();
}
