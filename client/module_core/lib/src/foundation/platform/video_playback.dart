/// Whether this app can play a video in a file preview. Each shell knows if its
/// platforms have the web view that plays it.
abstract interface class VideoPlayback() {
  bool get isSupported;
}
