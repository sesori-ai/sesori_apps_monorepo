/// Whether a path can be read without the operating system asking the user.
///
/// On macOS without Full Disk Access, reading anything in Desktop, Documents,
/// Downloads or Library in the home folder, or on a removable or network
/// volume, even resolving a link there, raises a privacy prompt and holds the
/// reading process until it is answered. Work the user did not start, such as
/// a catalog import or a listing, must leave such a path as reported.
abstract class PathAccessGuard() {
  /// Whether [path], with every link in it followed, can be read without a
  /// prompt. Answering reads no gated folder.
  Future<bool> mayRead({required String path});
}
