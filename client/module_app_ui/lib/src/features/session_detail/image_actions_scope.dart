import "package:flutter/widgets.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";

/// What saving, copying and sharing an image needs. Each shell provides it once
/// above its router, so an image offers the same actions wherever it opens: from
/// a chat, a To-do or a question page.
class const ImageActionsScope({
  super.key,
  required final ValueGetter<ImageSaver> imageSaver,
  required final ValueGetter<ImageClipboard> imageClipboard,
  required final ValueGetter<ImageSharer> imageSharer,
  required final bool canShareImages,
  required super.child,
}) extends InheritedWidget {
  static ImageActionsScope read(BuildContext context) {
    final scope = context.getInheritedWidgetOfExactType<ImageActionsScope>();
    return scope ?? (throw StateError("ImageActionsScope was not found in the widget tree"));
  }

  @override
  bool updateShouldNotify(ImageActionsScope oldWidget) =>
      imageSaver != oldWidget.imageSaver ||
      imageClipboard != oldWidget.imageClipboard ||
      imageSharer != oldWidget.imageSharer ||
      canShareImages != oldWidget.canShareImages;
}
