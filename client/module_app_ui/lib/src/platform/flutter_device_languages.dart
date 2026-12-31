import "package:flutter/widgets.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";

/// Shared adapter for core's device-language lookup. Reads them anew each time, so a changed setting counts at once.
class FlutterDeviceLanguages() implements DeviceLanguages {
  @override
  List<String> get languageCodes => [
    for (final locale in WidgetsBinding.instance.platformDispatcher.locales) locale.languageCode,
  ];
}
