import "dart:async";

import "package:flutter/foundation.dart" show visibleForTesting;
import "package:flutter/services.dart";
import "package:injectable/injectable.dart";
import "package:sesori_desktop_core/sesori_desktop_core.dart";

/// Dumb adapter for the macOS runner's Sparkle updater; see
/// `SparkleUpdater.swift`.
@LazySingleton(as: SparkleUpdateEngine)
class MethodChannelSparkleUpdateEngine.forTesting({required final MethodChannel _channel})
    implements SparkleUpdateEngine {
  new() : this.forTesting(channel: const MethodChannel("sesori/sparkle"));

  @visibleForTesting
  this;

  final StreamController<SparkleDownloadedUpdate> _downloads = StreamController<SparkleDownloadedUpdate>.broadcast(
    sync: true,
  );
  final StreamController<SparkleUpdateStage?> _stages = StreamController<SparkleUpdateStage?>.broadcast(sync: true);
  final StreamController<void> _restartRequests = StreamController<void>.broadcast(sync: true);
  final StreamController<void> _checkRequests = StreamController<void>.broadcast(sync: true);

  @override
  Stream<SparkleDownloadedUpdate> get downloadedUpdates => _downloads.stream;

  @override
  Stream<SparkleUpdateStage?> get stages => _stages.stream;

  @override
  Stream<void> get restartRequests => _restartRequests.stream;

  @override
  Stream<void> get checkRequests => _checkRequests.stream;

  @override
  Future<void> start({required Uri feedUri, required bool automaticChecks}) {
    _channel.setMethodCallHandler(_onRunnerCall);
    return _channel.invokeMethod<void>("start", <String, Object>{
      "feedUrl": feedUri.toString(),
      "automaticChecks": automaticChecks,
    });
  }

  @override
  Future<void> setAutomaticChecks({required bool enabled}) =>
      _channel.invokeMethod<void>("setAutomaticChecks", <String, Object>{"enabled": enabled});

  @override
  Future<void> checkNow({required bool userStarted}) async {
    try {
      await _channel.invokeMethod<void>("checkNow", <String, Object>{"userStarted": userStarted});
    } on PlatformException catch (error) {
      if (error.code == "cancelled") throw SparkleUpdateCancelledException(cause: error);
      if (error.code == "download-failed") throw SparkleUpdateDownloadException(cause: error);
      rethrow;
    }
  }

  @override
  Future<bool> installNeedsAuthorization() async =>
      await _channel.invokeMethod<bool>("installNeedsAuthorization") ?? true;

  @override
  Future<void> installAndRelaunch() => _channel.invokeMethod<void>("installAndRelaunch");

  Future<void> _onRunnerCall(MethodCall call) async {
    switch (call) {
      case MethodCall(
        method: "updateDownloaded",
        arguments: {"version": final String version, "build": final String build},
      ):
        _downloads.add(SparkleDownloadedUpdate(version: version, buildNumber: int.parse(build)));
      case MethodCall(
        method: "updateProgress",
        arguments: {
          "stage": "downloading",
          "version": final String version,
          "build": final String build,
          "received": final int received,
          "total": final int total,
        },
      ):
        _stages.add(
          SparkleUpdateDownloading(
            version: version,
            buildNumber: int.parse(build),
            bytes: (received: received, total: total),
          ),
        );
      case MethodCall(
        method: "updateProgress",
        arguments: {"stage": "downloading", "version": final String version, "build": final String build},
      ):
        _stages.add(
          SparkleUpdateDownloading(version: version, buildNumber: int.parse(build), bytes: null),
        );
      case MethodCall(
        method: "updateProgress",
        arguments: {"stage": "preparing", "version": final String version, "build": final String build},
      ):
        _stages.add(SparkleUpdatePreparing(version: version, buildNumber: int.parse(build)));
      case MethodCall(method: "updateProgressEnded"):
        _stages.add(null);
      case MethodCall(method: "checkRequested"):
        _checkRequests.add(null);
      case MethodCall(method: "restartRequested"):
        _restartRequests.add(null);
      default:
        throw MissingPluginException();
    }
  }
}
