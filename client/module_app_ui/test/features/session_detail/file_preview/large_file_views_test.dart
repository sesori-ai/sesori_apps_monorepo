import "dart:async";

import "package:bloc_test/bloc_test.dart";
import "package:flutter/foundation.dart" show debugDefaultTargetPlatformOverride;
import "package:flutter_bloc/flutter_bloc.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:mocktail/mocktail.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_app_ui/src/features/session_detail/file_preview/file_preview_screen.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:theme_prego/components/buttons/prego_buttons_solid.dart";
import "package:theme_prego/module_prego.dart";

class _MockFilePreviewCubit() extends MockCubit<FilePreviewState> implements FilePreviewCubit;

const _megabyte = 1000 * 1000;

Future<_MockFilePreviewCubit> _pump(
  WidgetTester tester, {
  required String path,
  required FilePreviewState state,
}) async {
  final cubit = _MockFilePreviewCubit();
  whenListen(cubit, const Stream<FilePreviewState>.empty(), initialState: state);
  await _pumpCubit(tester, path: path, cubit: cubit);
  return cubit;
}

Future<void> _pumpCubit(WidgetTester tester, {required String path, required FilePreviewCubit cubit}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: ThemeData(extensions: [PregoDesignSystem.light]),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: BlocProvider<FilePreviewCubit>.value(
        value: cubit,
        child: FilePreviewScreen(
          reference: FileReference(absolutePath: path, line: null),
          openExternalLink: ({required url, required mode}) async => false,
          onClose: () {},
        ),
      ),
    ),
  );
  // A loading button never settles.
  await tester.pump(const Duration(seconds: 1));
}

void main() {
  for (final (name, state, texts, action, verifyAction) in [
    (
      "offers a file over the limit with its size",
      const FilePreviewOverLimit(byteLength: 68 * _megabyte, isVideo: false),
      ["tour.mp4 is 68 MB", "Files over 20 MB load only when you ask."],
      "Load anyway · 68 MB",
      (FilePreviewCubit cubit) => cubit.loadAnyway(),
    ),
    (
      "offers to play a video over the limit",
      const FilePreviewOverLimit(byteLength: 68 * _megabyte, isVideo: true),
      ["tour.mp4 is 68 MB", "Files over 20 MB load only when you ask."],
      "Play · 68 MB",
      (FilePreviewCubit cubit) => cubit.loadAnyway(),
    ),
    (
      "says how far it is loaded",
      const FilePreviewLoadingAnyway(
        loadedBytes: 24 * _megabyte + 900000,
        byteLength: 68 * _megabyte,
        waitsForConnection: false,
      ),
      ["24 of 68 MB"],
      "Cancel",
      (FilePreviewCubit cubit) => cubit.cancelLoading(),
    ),
    (
      "says that a lost connection needs nothing",
      const FilePreviewLoadingAnyway(
        loadedBytes: 1240 * _megabyte,
        byteLength: 2100 * _megabyte,
        waitsForConnection: true,
      ),
      ["1.2 of 2.1 GB", "Connection lost. It goes on by itself once it’s back."],
      "Cancel",
      (FilePreviewCubit cubit) => cubit.cancelLoading(),
    ),
    (
      "says that the file changed",
      const FilePreviewInterrupted(reason: FilePreviewInterruption.changed),
      ["Couldn’t load this file", "It changed on your computer while it was loading."],
      "Try again",
      (FilePreviewCubit cubit) => cubit.loadAnyway(),
    ),
    (
      "says that the file is on another computer",
      const FilePreviewInterrupted(reason: FilePreviewInterruption.otherComputer),
      ["Couldn’t load this file", "This file is on another computer."],
      "Try again",
      (FilePreviewCubit cubit) => cubit.loadAnyway(),
    ),
    (
      "says that the file does not fit on the device",
      const FilePreviewNeedsSpace(byteLength: 68 * _megabyte, freeBytes: 41 * _megabyte),
      ["tour.mp4 needs 68 MB, and 41 MB are free. Free up some space, then try again."],
      "Try again",
      (FilePreviewCubit cubit) => cubit.loadAnyway(),
    ),
  ]) {
    testWidgets("$name, also on a small phone with large text", (tester) async {
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = const Size(320, 568);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      final cubit = await _pump(tester, path: "/a/tour.mp4", state: state);

      for (final text in texts) {
        expect(find.text(text), findsOneWidget);
      }
      await tester.ensureVisible(find.text(action));
      await tester.tap(find.byType(PregoButtonsSolid));
      verify(() => verifyAction(cubit)).called(1);
    });
  }

  for (final (platform, title) in [
    (TargetPlatform.iOS, "Not enough free space on this phone"),
    (TargetPlatform.macOS, "Not enough free space on this computer"),
  ]) {
    testWidgets("names the device without space on $platform", (tester) async {
      debugDefaultTargetPlatformOverride = platform;
      await _pump(
        tester,
        path: "/a/tour.mp4",
        state: const FilePreviewNeedsSpace(byteLength: 68 * _megabyte, freeBytes: 41 * _megabyte),
      );
      expect(find.text(title), findsOneWidget);
      debugDefaultTargetPlatformOverride = null;
    });
  }

  group("a long text", () {
    FilePreviewShowsLongText text({required int loadedBytes, required LongTextMore more}) => FilePreviewShowsLongText(
      content: "alpha\nbeta",
      loadedBytes: loadedBytes,
      byteLength: 34 * _megabyte,
      more: more,
    );

    testWidgets("shows its first part and loads more", (tester) async {
      final cubit = await _pump(
        tester,
        path: "/a/orders.csv",
        state: text(loadedBytes: 1048576, more: const LongTextIdle()),
      );

      expect(find.textContaining("alpha", findRichText: true), findsWidgets);
      expect(find.text("First 1 of 34 MB"), findsOneWidget);
      await tester.tap(find.byType(PregoButtonsSolid));
      verify(cubit.loadMore).called(1);
    });

    testWidgets("tells a small first part of gigabytes in megabytes", (tester) async {
      await _pump(
        tester,
        path: "/a/server.log",
        state: const FilePreviewShowsLongText(
          content: "alpha",
          loadedBytes: 1048576,
          byteLength: 2100 * _megabyte,
          more: LongTextIdle(),
        ),
      );
      expect(find.text("First 1 MB of 2.1 GB"), findsOneWidget);
    });

    testWidgets("keeps showing it while the connection is lost, and once it changed", (tester) async {
      await _pump(
        tester,
        path: "/a/orders.csv",
        state: text(loadedBytes: 1048576, more: const LongTextLoading(waitsForConnection: true)),
      );
      expect(find.text("Connection lost. It goes on by itself once it’s back."), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      final cubit = await _pump(
        tester,
        path: "/a/orders.csv",
        state: text(
          loadedBytes: 1048576,
          more: const LongTextInterrupted(reason: FilePreviewInterruption.changed),
        ),
      );
      expect(find.textContaining("alpha", findRichText: true), findsWidgets);
      expect(find.text("It changed on your computer while it was loading."), findsOneWidget);
      await tester.tap(find.byType(PregoButtonsSolid));
      verify(cubit.loadMore).called(1);
    });

    testWidgets("stays where it was scrolled when more of it loads", (tester) async {
      final states = StreamController<FilePreviewState>();
      addTearDown(states.close);
      final cubit = _MockFilePreviewCubit();
      FilePreviewState lines({required int count}) => FilePreviewShowsLongText(
        content: [for (var line = 1; line <= count; line++) "line-$line"].join("\n"),
        loadedBytes: count,
        byteLength: 34 * _megabyte,
        more: const LongTextIdle(),
      );
      whenListen(cubit, states.stream, initialState: lines(count: 300));
      await _pumpCubit(tester, path: "/a/orders.csv", cubit: cubit);
      await tester.drag(find.byType(ListView), const Offset(0, -2000));
      await tester.pumpAndSettle();
      double offset() => tester
          .state<ScrollableState>(
            find.descendant(of: find.byType(ListView), matching: find.byType(Scrollable)),
          )
          .position
          .pixels;
      final before = offset();
      expect(before, greaterThan(1000));

      states.add(lines(count: 900));
      await tester.pumpAndSettle();

      expect(offset(), before);
    });

    testWidgets("still offers to try again when the file shrank below what is loaded", (tester) async {
      final cubit = await _pump(
        tester,
        path: "/a/orders.csv",
        state: text(
          loadedBytes: 40 * _megabyte,
          more: const LongTextInterrupted(reason: FilePreviewInterruption.changed),
        ),
      );
      expect(find.text("It changed on your computer while it was loading."), findsOneWidget);
      await tester.tap(find.byType(PregoButtonsSolid));
      verify(cubit.loadMore).called(1);
    });

    testWidgets("has no bar once it is complete", (tester) async {
      await _pump(
        tester,
        path: "/a/orders.csv",
        state: text(loadedBytes: 34 * _megabyte, more: const LongTextIdle()),
      );
      expect(find.text("Load more"), findsNothing);
    });
  });
}
