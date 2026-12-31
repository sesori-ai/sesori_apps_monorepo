/// Reads how much of this device's storage is free.
abstract interface class FreeDiskSpace() {
  /// The bytes the app can still write under [folder]. Throws when the platform
  /// does not say.
  Future<int> freeBytes({required String folder});
}
