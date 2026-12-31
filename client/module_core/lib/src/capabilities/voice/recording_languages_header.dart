import "../../foundation/platform/device_languages.dart";

const _maxLanguages = 5;

/// Tells the server which languages to expect in a recording. The server picks from them.
Map<String, String> recordingLanguagesHeader({required DeviceLanguages deviceLanguages}) => {
  "Accept-Language": deviceLanguages.languageCodes.toSet().take(_maxLanguages).join(","),
};
