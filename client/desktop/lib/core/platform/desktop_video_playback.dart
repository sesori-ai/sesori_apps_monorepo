import "package:flutter/foundation.dart" show TargetPlatform, defaultTargetPlatform;
import "package:injectable/injectable.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";

/// Only macOS has a web view; Windows and Linux lack one.
@LazySingleton(as: VideoPlayback)
class const DesktopVideoPlayback() implements VideoPlayback {
  @override
  bool get isSupported => defaultTargetPlatform == TargetPlatform.macOS;
}
