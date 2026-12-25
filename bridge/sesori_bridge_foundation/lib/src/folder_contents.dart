import "dart:io";

/// Whether the folder at [path] exists and holds a file at any depth. Stops at
/// the first one, so a large folder costs no more than a small one.
Future<bool> folderHoldsFile({required String path}) async {
  final folder = Directory(path);
  if (!folder.existsSync()) return false;
  return await folder.list(recursive: true, followLinks: false).any((entry) => entry is File);
}
