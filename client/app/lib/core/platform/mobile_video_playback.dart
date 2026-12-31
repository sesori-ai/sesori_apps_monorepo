import "package:injectable/injectable.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";

@LazySingleton(as: VideoPlayback)
class const MobileVideoPlayback() implements VideoPlayback {
  @override
  bool get isSupported => true;
}
