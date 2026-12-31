import "dart:async";

import "package:bloc_test/bloc_test.dart";
import "package:flutter_bloc/flutter_bloc.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:mocktail/mocktail.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_app_ui/src/features/session_detail/file_preview/file_preview_screen.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:theme_prego/module_prego.dart";
import "package:webview_flutter/webview_flutter.dart" show WebViewWidget;
import "package:webview_flutter_platform_interface/webview_flutter_platform_interface.dart";

class _MockFilePreviewCubit() extends MockCubit<FilePreviewState> implements FilePreviewCubit;

class _FakeWebViewPlatform() extends WebViewPlatform {
  final controllers = <_FakeWebViewController>[];

  @override
  PlatformWebViewController createPlatformWebViewController(PlatformWebViewControllerCreationParams params) {
    final controller = _FakeWebViewController(params);
    controllers.add(controller);
    return controller;
  }

  @override
  PlatformWebViewWidget createPlatformWebViewWidget(PlatformWebViewWidgetCreationParams params) =>
      _FakeWebViewWidget(params);
}

/// Stands in for the native web view, recording what the page is asked to do.
class _FakeWebViewController(super.params) extends PlatformWebViewController {
  this : super.implementation();

  final loadedHtml = <String>[];
  final scripts = <String>[];
  JavaScriptChannelParams? channel;
  int cacheClears = 0;
  bool isPageGone = false;

  @override
  Future<void> setJavaScriptMode(JavaScriptMode javaScriptMode) async {}

  @override
  Future<void> addJavaScriptChannel(JavaScriptChannelParams javaScriptChannelParams) async =>
      channel = javaScriptChannelParams;

  @override
  Future<void> loadHtmlString(String html, {String? baseUrl}) async => loadedHtml.add(html);

  @override
  Future<void> runJavaScript(String javaScript) async {
    if (isPageGone) throw StateError("no page");
    scripts.add(javaScript);
  }

  @override
  Future<void> clearCache() async => cacheClears++;

  void say({required String message}) => channel?.onMessageReceived(JavaScriptMessage(message: message));
}

class _FakeWebViewWidget(super.params) extends PlatformWebViewWidget {
  this : super.implementation();

  @override
  Widget build(BuildContext context) => const SizedBox.expand();
}

void main() {
  final first = Uri.parse("http://127.0.0.1:1/a");
  final second = Uri.parse("http://127.0.0.1:2/b");
  const lost = "Connection lost. It goes on by itself once it’s back.";

  testWidgets("plays, says when it can't, moves to a new address and leaves no cache", (tester) async {
    final platform = WebViewPlatform.instance = _FakeWebViewPlatform();
    final cubit = _MockFilePreviewCubit();
    final states = StreamController<FilePreviewState>();
    addTearDown(states.close);
    whenListen(
      cubit,
      states.stream,
      initialState: FilePreviewStreamsVideo(address: first, waitsForConnection: false),
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(extensions: [PregoDesignSystem.light]),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: BlocProvider<FilePreviewCubit>.value(
          value: cubit,
          child: FilePreviewScreen(
            reference: const FileReference(absolutePath: "/a/tour.mp4", line: null),
            openExternalLink: ({required url, required mode}) async => false,
            onClose: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final page = platform.controllers.single;
    expect(page.loadedHtml.single, contains('src="http://127.0.0.1:1/a" controls playsinline autoplay'));

    // Low Power Mode may keep it paused, with the player's own Play button.
    await tester.pump(const Duration(minutes: 1));
    expect(find.byType(WebViewWidget), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    verifyNever(cubit.videoStarted);

    page.say(message: "playing");
    verify(cubit.videoStarted).called(1);

    states.add(FilePreviewStreamsVideo(address: first, waitsForConnection: true));
    await tester.pumpAndSettle();
    expect(find.text(lost), findsOneWidget);
    expect(page.scripts, isEmpty);

    states
      ..add(FilePreviewStreamsVideo(address: first, waitsForConnection: false))
      ..add(FilePreviewStreamsVideo(address: second, waitsForConnection: false));
    await tester.pumpAndSettle();
    expect(find.text(lost), findsNothing);
    expect(page.scripts, ["playFrom('http://127.0.0.1:2/b')"]);

    page
      ..say(message: "12.5")
      ..isPageGone = true;
    states.add(FilePreviewStreamsVideo(address: first, waitsForConnection: false));
    await tester.pumpAndSettle();
    expect(page.loadedHtml.last, allOf(contains('src="http://127.0.0.1:1/a"'), contains("let at = 12.5;")));

    page.say(message: "error");
    verify(cubit.videoFailed).called(1);

    await tester.pumpWidget(const SizedBox());
    expect(page.cacheClears, 1);
    expect(platform.controllers, hasLength(1));
  });
}
