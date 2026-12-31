import "dart:io";

import "package:path_provider/path_provider.dart" as path_provider;
import "package:sesori_dart_core/sesori_dart_core.dart";

/// Shared adapter for core's application cache folder lookup.
class PathProviderApplicationCacheDirectoryProvider() implements ApplicationCacheDirectoryProvider {
  @override
  Future<Directory> applicationCacheDirectory() => path_provider.getApplicationCacheDirectory();
}
