import "package:flutter/widgets.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";

/// Shows files in this computer's file manager. A shell on a computer provides
/// it once above its router; without it no file offers that.
class const FileRevealScope({
  super.key,

  /// Whether the connected bridge, and so its files, is on this computer.
  required final ValueGetter<bool> canReveal,

  /// Selects the file at the absolute [path] in its folder, without opening it.
  required final Future<FileRevealOutcome> Function({required String path}) reveal,
  required super.child,
}) extends InheritedWidget {
  static FileRevealScope? maybeRead(BuildContext context) => context.getInheritedWidgetOfExactType<FileRevealScope>();

  @override
  bool updateShouldNotify(FileRevealScope oldWidget) => canReveal != oldWidget.canReveal || reveal != oldWidget.reveal;
}
