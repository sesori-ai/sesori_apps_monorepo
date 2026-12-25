import "package:flutter/services.dart";
import "package:sesori_dart_core/logging.dart";

/// The clipboard's text without the space around it, or null when it holds none
/// or can't be read.
Future<String?> readClipboardText() async {
  try {
    final text = (await Clipboard.getData(Clipboard.kTextPlain))?.text?.trim();
    return text == null || text.isEmpty ? null : text;
  } on Object catch (error, stackTrace) {
    logw("Failed to read the clipboard", error, stackTrace);
    return null;
  }
}

Future<bool> copyTextToClipboard({required String text, required String operation}) async {
  try {
    await Clipboard.setData(ClipboardData(text: text));
    return true;
  } on Object catch (error, stackTrace) {
    logw("Failed to copy $operation", error, stackTrace);
    return false;
  }
}
