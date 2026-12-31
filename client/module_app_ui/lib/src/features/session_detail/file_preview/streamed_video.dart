import "dart:async";

import "package:material_ui/material_ui.dart";
import "package:sesori_dart_core/logging.dart";
import "package:theme_prego/module_prego.dart";
import "package:webview_flutter/webview_flutter.dart";
import "package:webview_flutter_android/webview_flutter_android.dart";
import "package:webview_flutter_wkwebview/webview_flutter_wkwebview.dart";

import "../../../extensions/build_context_x.dart";

const _changeDuration = Duration(milliseconds: 200);

/// A web view in which a video starts by itself, and in place.
WebViewController createVideoController() {
  final controller = WebViewController.fromPlatformCreationParams(
    WebViewPlatform.instance is WebKitWebViewPlatform
        ? WebKitWebViewControllerCreationParams(
            allowsInlineMediaPlayback: true,
            mediaTypesRequiringUserAction: const {},
          )
        : const PlatformWebViewControllerCreationParams(),
  );
  if (controller.platform case final AndroidWebViewController android) {
    unawaited(android.setMediaPlaybackRequiresUserGesture(false));
  }
  return controller;
}

/// A video that plays from [address] while it loads, with the platform's own
/// controls. A new address takes over where the one before was.
class const StreamedVideo({
  super.key,
  required final Uri address,
  required final bool waitsForConnection,
  required final VoidCallback onStarted,
  required final VoidCallback onFailed,
}) extends StatefulWidget {
  @override
  State<StreamedVideo> createState() => _StreamedVideoState();
}

class _StreamedVideoState() extends State<StreamedVideo> {
  final _controller = createVideoController();

  @override
  void initState() {
    super.initState();
    unawaited(_open());
  }

  Future<void> _open() async {
    await _controller.setJavaScriptMode(JavaScriptMode.unrestricted);
    await _controller.addJavaScriptChannel("Player", onMessageReceived: _onMessage);
    await _controller.loadHtmlString(_page(address: widget.address));
  }

  void _onMessage(JavaScriptMessage message) {
    if (!mounted) return;
    switch (message.message) {
      case "playing":
        widget.onStarted();
      case "error":
        widget.onFailed();
      case final unknown:
        loge("Unknown message from the video preview's page: $unknown");
    }
  }

  @override
  void didUpdateWidget(StreamedVideo oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.address == widget.address) return;
    unawaited(_controller.runJavaScript("playFrom('${widget.address.toString()}')"));
  }

  @override
  void dispose() {
    unawaited(_controller.clearCache());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final duration = context.isReducedMotion ? Duration.zero : _changeDuration;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: ColoredBox(
            color: Colors.black,
            child: WebViewWidget(controller: _controller),
          ),
        ),
        AnimatedSize(
          duration: duration,
          alignment: Alignment.topCenter,
          child: widget.waitsForConnection
              ? Padding(
                  padding: EdgeInsetsDirectional.fromSTEB(
                    PregoSpacing.xl,
                    PregoSpacing.lg,
                    PregoSpacing.xl,
                    PregoSpacing.lg + MediaQuery.paddingOf(context).bottom,
                  ),
                  child: Text(
                    context.loc.filePreviewConnectionLost,
                    textAlign: TextAlign.center,
                    style: prego.textTheme.textSm.regular.copyWith(color: prego.colors.textSecondary),
                  ),
                )
              : const SizedBox(width: double.infinity),
        ),
      ],
    );
  }
}

/// A page that plays the video at [address], fitted to the view, and says when
/// it plays and when it can't.
String _page({required Uri address}) =>
    """
<!doctype html>
<html>
<head>
<meta name="viewport" content="width=device-width,initial-scale=1">
<style>html,body{margin:0;height:100%;background:#000}canvas,video{position:absolute;width:100%;height:100%;object-fit:contain}</style>
</head>
<body><canvas></canvas><video src="${address.toString()}" controls playsinline autoplay></video>
<script>
const video = document.querySelector("video");
const still = document.querySelector("canvas");
video.addEventListener("playing", () => Player.postMessage("playing"));
video.addEventListener("error", () => Player.postMessage("error"));
// The picture it stopped at stays behind the player until it has the next.
function playFrom(address) {
  still.width = video.videoWidth;
  still.height = video.videoHeight;
  still.getContext("2d").drawImage(video, 0, 0);
  const at = video.currentTime;
  video.autoplay = !video.paused;
  video.src = address;
  video.currentTime = at;
}
</script></body>
</html>
""";
