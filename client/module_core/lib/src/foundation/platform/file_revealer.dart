/// How showing a file in this computer's file manager ended.
enum FileRevealOutcome() {
  shown,

  /// The file is not there, such as moved or deleted.
  missing,
  failed,
}

/// Shows files in this computer's file manager.
abstract interface class FileRevealer() {
  /// Selects the file at the absolute [path] in its folder, without opening it.
  Future<FileRevealOutcome> reveal({required String path});
}
