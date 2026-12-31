import "package:flutter/services.dart";
import "package:injectable/injectable.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";

/// Asks iOS or Android for the free space, which Dart has no call for.
@LazySingleton(as: FreeDiskSpace)
class const ChannelFreeDiskSpace() implements FreeDiskSpace {
  static const _channel = MethodChannel("com.sesori.app/disk_space");

  @override
  Future<int> freeBytes({required String folder}) async {
    final bytes = await _channel.invokeMethod<int>("freeBytes", folder);
    if (bytes == null) throw const FormatException("No free space in the platform's answer");
    return bytes;
  }
}
