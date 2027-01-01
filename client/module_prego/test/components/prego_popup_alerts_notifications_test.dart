import "package:flutter/gestures.dart";
import "package:flutter/services.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:theme_prego/components/navigation/prego_top_bar_inset.dart"
    show PregoRootTopBarInsetOwner, clearPregoRootTopBarInset, pregoRootTopBarInsetFor, publishPregoRootTopBarInset;
import "package:theme_prego/interactions/prego_tappable.dart";
import "package:theme_prego/module_prego.dart";

void main() {
  testWidgets("root top-bar inset retains and restores mounted scaffold order", (tester) async {
    late OverlayState overlay;
    await tester.pumpWidget(
      _harness(
        Builder(
          builder: (context) {
            overlay = Overlay.of(context, rootOverlay: true);
            return const SizedBox.expand();
          },
        ),
      ),
    );
    final underlying = PregoRootTopBarInsetOwner();
    final topmost = PregoRootTopBarInsetOwner();

    const noBanner = AlwaysStoppedAnimation<double>(0);
    publishPregoRootTopBarInset(overlay: overlay, owner: underlying, geometry: (baseInset: 70, bannerHeight: noBanner));
    publishPregoRootTopBarInset(overlay: overlay, owner: topmost, geometry: (baseInset: 90, bannerHeight: noBanner));
    publishPregoRootTopBarInset(overlay: overlay, owner: underlying, geometry: (baseInset: 80, bannerHeight: noBanner));
    expect(pregoRootTopBarInsetFor(overlay)?.baseInset, 90);

    clearPregoRootTopBarInset(overlay: overlay, owner: topmost);
    expect(pregoRootTopBarInsetFor(overlay)?.baseInset, 80);
    clearPregoRootTopBarInset(overlay: overlay, owner: underlying);
    expect(pregoRootTopBarInsetFor(overlay), isNull);
  });

  testWidgets("renders each visual variant and optional content", (tester) async {
    for (final variant in PregoPopupAlertsNotificationsVariant.values) {
      await tester.pumpWidget(
        _harness(
          PregoPopupAlertsNotifications(
            title: variant.name,
            message: "Supporting text",
            variant: variant,
            primaryAction: PregoPopupAlertsNotificationsAction(label: "Primary", onPressed: () {}),
            secondaryAction: PregoPopupAlertsNotificationsAction(label: "Secondary", onPressed: () {}),
            onClose: () {},
          ),
        ),
      );

      expect(find.text(variant.name), findsOneWidget);
      expect(find.text("Supporting text"), findsOneWidget);
      expect(find.text("Primary"), findsOneWidget);
      expect(find.text("Secondary"), findsOneWidget);
      expect(find.bySemanticsLabel("Close notification"), findsOneWidget);
    }
  });

  testWidgets("keeps text contrast on its dark surface in light appearance", (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(extensions: [PregoDesignSystem.light]),
        home: const Scaffold(
          body: PregoPopupAlertsNotifications(
            title: "Title",
            message: "Supporting text",
          ),
        ),
      ),
    );

    expect(tester.widget<Text>(find.text("Title")).style?.color, PregoDesignSystem.dark.colors.textPrimary);
    expect(
      tester.widget<Text>(find.text("Supporting text")).style?.color,
      PregoDesignSystem.dark.colors.textSecondary,
    );
  });

  testWidgets("keeps the close icon 16 pixels from the text and trailing edge", (tester) async {
    late PregoPopupAlertPresenter presenter;
    await tester.pumpWidget(
      _harness(
        Builder(
          builder: (context) {
            presenter = PregoPopupAlertPresenter.of(context);
            return const SizedBox.expand();
          },
        ),
      ),
    );
    presenter.show(title: "Sessions updated", duration: null);
    await tester.pumpAndSettle();

    final cardRight = tester.getTopRight(find.byType(PregoPopupAlertsNotifications)).dx;
    final textRight = tester.getTopRight(find.text("Sessions updated")).dx;
    final iconLeft = tester.getTopLeft(find.byIcon(TablerRegular.x)).dx;
    final iconRight = tester.getTopRight(find.byIcon(TablerRegular.x)).dx;

    expect(iconLeft - textRight, PregoSpacing.xl);
    expect(cardRight - iconRight, PregoSpacing.xl);
  });

  testWidgets("the close button lights up exactly where it takes taps", (tester) async {
    var closes = 0;
    await tester.pumpWidget(
      _harness(
        Center(
          child: PregoPopupAlertsNotifications(title: "Sessions updated", onClose: () => closes++),
        ),
      ),
    );
    final close = find.ancestor(of: find.byIcon(TablerRegular.x), matching: find.byType(PregoTappable));
    final hit = tester.getRect(close);
    // The glyph plus its padding on every side fills the 44pt minimum target.
    expect(hit.size, const Size.square(PregoTappable.minHitSize));

    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    addTearDown(mouse.removePointer);
    await mouse.addPointer(location: hit.center);
    await tester.pump();
    final ink = find.descendant(of: close, matching: find.byType(InkWell));
    final overlay = find.descendant(
      of: find.descendant(of: close, matching: find.byType(Positioned)),
      matching: find.byType(DecoratedBox),
    );
    expect(tester.getRect(ink.evaluate().isNotEmpty ? ink : overlay), hit);

    // Inside the tap target, well clear of the glyph.
    await tester.tapAt(hit.topCenter + const Offset(0, 3));
    expect(closes, 1);
  }, variant: const TargetPlatformVariant({TargetPlatform.macOS, TargetPlatform.android}));

  testWidgets("the icon alone carries the variant, with no glow behind the card", (tester) async {
    for (final mode in PregoInteractionMode.values) {
      for (final variant in PregoPopupAlertsNotificationsVariant.values) {
        await tester.pumpWidget(
          PregoInteractionScope(
            mode: mode,
            child: _harness(PregoPopupAlertsNotifications(title: variant.name, variant: variant)),
          ),
        );

        final gradients = tester
            .widgetList<DecoratedBox>(find.byType(DecoratedBox))
            .map((box) => box.decoration)
            .whereType<BoxDecoration>()
            .map((decoration) => decoration.gradient)
            .nonNulls;
        expect(gradients, isEmpty, reason: "$mode $variant");
      }
    }
  });

  testWidgets("presenter places the alert below navigation and auto dismisses", (tester) async {
    late PregoPopupAlertPresenter presenter;
    await tester.pumpWidget(
      _harness(
        Builder(
          builder: (context) {
            presenter = PregoPopupAlertPresenter.of(context);
            return const SizedBox.expand();
          },
        ),
      ),
    );

    presenter.show(title: "Copied");
    await tester.pumpAndSettle();

    expect(find.text("Copied"), findsOneWidget);
    expect(
      tester.getTopLeft(find.byType(PregoPopupAlertsNotifications)).dy,
      PregoTopNavigation.barHeight + PregoSpacing.xl,
    );

    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(find.text("Copied"), findsNothing);
  });

  testWidgets("under a pointer, centres the alert below navigation as a touch shell does", (tester) async {
    late PregoPopupAlertPresenter presenter;
    await tester.pumpWidget(
      PregoInteractionScope(
        mode: PregoInteractionMode.pointer,
        child: _harness(
          Builder(
            builder: (context) {
              presenter = PregoPopupAlertPresenter.of(context);
              return const SizedBox.expand();
            },
          ),
        ),
      ),
    );

    presenter.show(
      title: "Session archived",
      content: PregoPopupAlertContent(
        primaryAction: PregoPopupAlertsNotificationsAction(label: "Undo", onPressed: () {}),
      ),
      duration: null,
    );
    await tester.pumpAndSettle();

    final card = tester.getRect(find.byType(PregoPopupAlertsNotifications));
    expect(card.center.dx, moreOrLessEquals(400, epsilon: 0.01), reason: "not in a corner of the 800 px window");
    expect(card.top, PregoTopNavigation.barHeight + PregoSpacing.xl);

    const longTitle =
        "This popup has enough text to reach the available width and then continue naturally onto another line";
    presenter.show(
      title: longTitle,
      content: PregoPopupAlertContent(
        primaryAction: PregoPopupAlertsNotificationsAction(label: "Undo", onPressed: () {}),
      ),
      duration: null,
    );
    await tester.pumpAndSettle();
    expect(tester.getSize(find.byType(PregoPopupAlertsNotifications)).width, 800 - 2 * PregoSpacing.xl);
    expect(
      tester.getCenter(find.text("Undo")).dx,
      greaterThan(400),
      reason: "actions that wrap onto their own line keep to the trailing edge",
    );
  });

  testWidgets("swiping up dismisses the alert before its duration elapses", (tester) async {
    late PregoPopupAlertPresenter presenter;
    await tester.pumpWidget(
      _harness(
        Builder(
          builder: (context) {
            presenter = PregoPopupAlertPresenter.of(context);
            return const SizedBox.expand();
          },
        ),
      ),
    );

    presenter.show(title: "Session deleted");
    await tester.pumpAndSettle();

    await tester.fling(find.text("Session deleted"), const Offset(0, -200), 1000);
    await tester.pumpAndSettle();

    expect(find.text("Session deleted"), findsNothing);
  });

  testWidgets("enters from above and exits upward with a fast start", (tester) async {
    final presenter = await _pumpPresenter(tester: tester);
    presenter.show(title: "Motion", duration: null);
    await tester.pump();

    final card = find.byType(PregoPopupAlertsNotifications);
    final fade = tester.widget<FadeTransition>(find.ancestor(of: card, matching: find.byType(FadeTransition)).first);
    final scale = tester.widget<ScaleTransition>(find.ancestor(of: card, matching: find.byType(ScaleTransition)).first);
    const top = PregoTopNavigation.barHeight + PregoSpacing.xl;
    expect(fade.opacity.value, 0);
    expect(scale.scale.value, 0.96);
    expect(scale.alignment, Alignment.topCenter);
    expect(tester.getTopLeft(card).dy, lessThan(top));

    await tester.pump(const Duration(milliseconds: 50));
    expect(fade.opacity.value, inExclusiveRange(0.5, 1));
    expect(tester.getTopLeft(card).dy, lessThan(top));
    await tester.pump(const Duration(milliseconds: 170));
    expect(fade.opacity.value, 1);
    expect(scale.scale.value, 1);
    expect(tester.getTopLeft(card).dy, top);
    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);

    presenter.dismiss();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 40));
    expect(fade.opacity.value, inExclusiveRange(0, 0.5));
    expect(scale.scale.value, inExclusiveRange(0.96, 1));
    expect(tester.getTopLeft(card).dy, lessThan(top));
    await tester.pump(const Duration(milliseconds: 120));
    await tester.pumpAndSettle();
    expect(card, findsNothing);
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets("closing during entrance continues from the painted position", (tester) async {
    final presenter = await _pumpPresenter(tester: tester);
    presenter.show(title: "Interrupted", duration: null);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 25));

    final card = find.byType(PregoPopupAlertsNotifications);
    final fade = tester.widget<FadeTransition>(find.ancestor(of: card, matching: find.byType(FadeTransition)).first);
    final opacity = fade.opacity.value;
    final position = tester.getTopLeft(card);
    presenter.dismiss();
    await tester.pump();
    expect(fade.opacity.value, opacity);
    expect(tester.getTopLeft(card), position);

    await tester.pump(const Duration(milliseconds: 15));
    expect(fade.opacity.value, lessThan(opacity));
    expect(tester.getTopLeft(card).dy, lessThan(position.dy));
    await tester.pumpAndSettle();
    expect(card, findsNothing);
    expect(tester.takeException(), isNull);
  });

  for (final (name, feature) in [
    ("Android Remove animations", const FakeAccessibilityFeatures(disableAnimations: true)),
    ("iOS Reduce Motion", const FakeAccessibilityFeatures(reduceMotion: true)),
  ]) {
    testWidgets("$name fades without automatic movement and retains swipe dismissal", (
      tester,
    ) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue = feature;
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      final presenter = await _pumpPresenter(tester: tester);
      presenter.show(title: "Reduced motion", duration: null);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      final card = find.byType(PregoPopupAlertsNotifications);
      final fade = tester.widget<FadeTransition>(find.ancestor(of: card, matching: find.byType(FadeTransition)).first);
      final scale = tester.widget<ScaleTransition>(
        find.ancestor(of: card, matching: find.byType(ScaleTransition)).first,
      );
      const top = PregoTopNavigation.barHeight + PregoSpacing.xl;
      expect(fade.opacity.value, inExclusiveRange(0, 1));
      expect(scale.scale.value, 1);
      expect(tester.getTopLeft(card).dy, top);
      await tester.pumpAndSettle();

      await tester.tap(find.bySemanticsLabel("Close notification"));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 40));
      expect(fade.opacity.value, inExclusiveRange(0, 1));
      expect(tester.getTopLeft(card).dy, top);
      await tester.pumpAndSettle();
      expect(card, findsNothing);

      presenter.show(title: "Swipe only", duration: null, showCloseButton: false);
      await tester.pumpAndSettle();
      await tester.fling(find.text("Swipe only"), const Offset(0, -200), 1000);
      await tester.pumpAndSettle();
      expect(card, findsNothing);
    });
  }

  testWidgets("under a pointer it is solid while it slides, and with Reduce Motion fades as on the phone", (
    tester,
  ) async {
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    late PregoPopupAlertPresenter presenter;
    await tester.pumpWidget(
      PregoInteractionScope(
        mode: PregoInteractionMode.pointer,
        child: _harness(
          Builder(
            builder: (context) {
              presenter = PregoPopupAlertPresenter.of(context);
              return const SizedBox.expand();
            },
          ),
        ),
      ),
    );
    final card = find.byType(PregoPopupAlertsNotifications);
    double opacity() => tester
        .widget<FadeTransition>(find.ancestor(of: card, matching: find.byType(FadeTransition)).first)
        .opacity
        .value;

    presenter.show(title: "Moving", duration: null);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 20));
    expect(opacity(), 1, reason: "its words never sit over the page's while it slides");
    await tester.pumpAndSettle();
    presenter.dismiss();
    await tester.pumpAndSettle();
    expect(card, findsNothing);

    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(reduceMotion: true);
    presenter.show(title: "Still", duration: null);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 20));
    // The phone's fade, which reaches 0.9 at 80 ms.
    expect(opacity(), inExclusiveRange(0.2, 0.5));
    await tester.pump(const Duration(milliseconds: 60));
    expect(opacity(), moreOrLessEquals(0.9, epsilon: 0.02));
    await tester.pumpAndSettle();

    presenter.dismiss();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 20));
    expect(opacity(), inExclusiveRange(0.3, 0.7), reason: "it fades out from the start, as on the phone");
    await tester.pumpAndSettle();
    expect(card, findsNothing);
  });

  testWidgets("reacts to iOS Reduce Motion changing during entrance and exit", (tester) async {
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final presenter = await _pumpPresenter(tester: tester);
    presenter.show(title: "Preference change", duration: null);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 40));

    final card = find.byType(PregoPopupAlertsNotifications);
    const top = PregoTopNavigation.barHeight + PregoSpacing.xl;
    expect(tester.getTopLeft(card).dy, lessThan(top));
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(reduceMotion: true);
    await tester.pump();
    expect(tester.getTopLeft(card).dy, top);
    await tester.pumpAndSettle();

    presenter.dismiss();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 40));
    expect(tester.getTopLeft(card).dy, top);
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures();
    await tester.pump();
    expect(tester.getTopLeft(card).dy, lessThan(top));
    await tester.pumpAndSettle();
    expect(card, findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets("announces presented feedback as a live region", (tester) async {
    final semantics = tester.ensureSemantics();
    final presenter = await _pumpPresenter(tester: tester);
    presenter.show(title: "Feedback sent", duration: null);
    await tester.pumpAndSettle();

    expect(tester.getSemantics(find.text("Feedback sent")).flagsCollection.isLiveRegion, isTrue);
    expect(find.bySemanticsLabel("Close notification"), findsOneWidget);
    semantics.dispose();
  });

  testWidgets("sizes to short text and caps long text at 16 pixel side insets", (tester) async {
    late PregoPopupAlertPresenter presenter;
    await tester.pumpWidget(
      _harness(
        Builder(
          builder: (context) {
            presenter = PregoPopupAlertPresenter.of(context);
            return const SizedBox.expand();
          },
        ),
      ),
    );

    presenter.show(title: "Copied", duration: null);
    await tester.pumpAndSettle();
    final shortWidth = tester.getSize(find.byType(PregoPopupAlertsNotifications)).width;
    final shortTextHeight = tester.getSize(find.text("Copied")).height;

    const longTitle =
        "This popup has enough text to reach the available width and then continue naturally onto another line";
    presenter.show(title: longTitle, duration: null);
    await tester.pumpAndSettle();

    expect(shortWidth, lessThan(800 - 2 * PregoSpacing.xl));
    expect(tester.getSize(find.byType(PregoPopupAlertsNotifications)).width, 800 - 2 * PregoSpacing.xl);
    expect(tester.getSize(find.text(longTitle)).height, greaterThan(shortTextHeight));
  });

  testWidgets("keeps action-bearing alerts sized to their content", (tester) async {
    late PregoPopupAlertPresenter presenter;
    await tester.pumpWidget(
      _harness(
        Builder(
          builder: (context) {
            presenter = PregoPopupAlertPresenter.of(context);
            return const SizedBox.expand();
          },
        ),
      ),
    );

    presenter.show(
      title: "Saved",
      content: PregoPopupAlertContent(
        message: "Your changes were saved successfully",
        primaryAction: PregoPopupAlertsNotificationsAction(label: "Open", onPressed: () {}),
      ),
      duration: null,
    );
    await tester.pumpAndSettle();

    expect(
      tester.getSize(find.byType(PregoPopupAlertsNotifications)).width,
      lessThan(800 - 2 * PregoSpacing.xl),
    );
    final contentRight = tester.getTopRight(find.text("Your changes were saved successfully")).dx;
    final buttonRight = tester
        .getTopRight(find.ancestor(of: find.text("Open"), matching: find.byType(Semantics)).first)
        .dx;
    expect(buttonRight, contentRight);
  });

  testWidgets("keeps a title-only action alert on one row and wraps it at large text", (tester) async {
    tester.view.physicalSize = const Size(390, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    late PregoPopupAlertPresenter presenter;
    var textScale = 1.0;
    Future<void> show() async {
      await tester.pumpWidget(
        MediaQuery(
          data: MediaQueryData(size: const Size(390, 800), textScaler: TextScaler.linear(textScale)),
          child: _harness(
            Builder(
              builder: (context) {
                presenter = PregoPopupAlertPresenter.of(context);
                return const SizedBox.expand();
              },
            ),
          ),
        ),
      );
      presenter.show(
        title: "Archived",
        variant: PregoPopupAlertsNotificationsVariant.success,
        content: PregoPopupAlertContent(
          primaryAction: PregoPopupAlertsNotificationsAction(label: "Undo", onPressed: () {}),
        ),
        duration: null,
      );
      await tester.pumpAndSettle();
    }

    await show();
    expect(tester.getCenter(find.text("Undo")).dy, moreOrLessEquals(tester.getCenter(find.text("Archived")).dy));

    textScale = 3.2;
    await show();
    expect(tester.takeException(), isNull);
    expect(tester.getTopLeft(find.text("Undo")).dy, greaterThan(tester.getBottomLeft(find.text("Archived")).dy));
    expect(tester.getBottomLeft(find.text("Undo")).dy, lessThan(800));
  });

  group("in the app's font", () {
    // The test font's letters are far wider.
    setUpAll(() async {
      final font = FontLoader(PregoTextTheme.fontFamily);
      for (final weight in ["Regular", "Medium", "Bold"]) {
        font.addFont(rootBundle.load("assets/fonts/SatoshiPrego/SatoshiPrego-$weight.otf"));
      }
      await font.load();
    });

    testWidgets("puts two actions below each other when large text leaves no room beside", (tester) async {
      tester.view.physicalSize = const Size(600, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      Future<void> show({required double textScale, required double width, required String? message}) async {
        await tester.pumpWidget(
          MediaQuery(
            data: MediaQueryData(size: const Size(600, 800), textScaler: TextScaler.linear(textScale)),
            child: _harness(
              Center(
                child: SizedBox(
                  width: width,
                  child: PregoPopupAlertsNotifications(
                    title: "Recording saved",
                    message: message,
                    onClose: () {},
                    primaryAction: PregoPopupAlertsNotificationsAction(label: "Retry", onPressed: () {}),
                    secondaryAction: PregoPopupAlertsNotificationsAction(label: "Discard", onPressed: () {}),
                  ),
                ),
              ),
            ),
          ),
        );
        expect(tester.takeException(), isNull, reason: "$textScale $message");
      }

      for (final message in [null, "Kept."]) {
        await show(textScale: 1, width: 568, message: message);
        expect(tester.getCenter(find.text("Retry")).dy, tester.getCenter(find.text("Discard")).dy);
        await show(textScale: 3.12, width: 288, message: message);
        expect(tester.getTopLeft(find.text("Retry")).dy, greaterThan(tester.getBottomLeft(find.text("Discard")).dy));
      }
    });
  });

  testWidgets("uses overlay status-bar padding when a modal strips its top padding", (tester) async {
    late PregoPopupAlertPresenter presenter;
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(extensions: [PregoDesignSystem.dark]),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(padding: const EdgeInsets.only(top: 24)),
          child: child ?? fail("MaterialApp gave the builder no child"),
        ),
        home: Scaffold(
          body: Builder(
            builder: (context) => MediaQuery(
              data: MediaQuery.of(context).copyWith(padding: EdgeInsets.zero),
              child: Builder(
                builder: (modalContext) {
                  presenter = PregoPopupAlertPresenter.of(modalContext);
                  return const SizedBox.expand();
                },
              ),
            ),
          ),
        ),
      ),
    );

    presenter.show(title: "Modal alert", duration: null);
    await tester.pumpAndSettle();

    expect(
      tester.getTopLeft(find.byType(PregoPopupAlertsNotifications)).dy,
      24 + PregoTopNavigation.barHeight + PregoSpacing.xl,
    );
  });

  testWidgets("new alerts replace old alerts and close immediately on tap", (tester) async {
    late PregoPopupAlertPresenter presenter;
    await tester.pumpWidget(
      _harness(
        Builder(
          builder: (context) {
            presenter = PregoPopupAlertPresenter.of(context);
            return const SizedBox.expand();
          },
        ),
      ),
    );

    presenter.show(title: "First", duration: null);
    await tester.pumpAndSettle();
    presenter.show(title: "Second", duration: null);
    await tester.pumpAndSettle();

    expect(find.text("First"), findsNothing);
    expect(find.text("Second"), findsOneWidget);

    await tester.tap(find.bySemanticsLabel("Close notification"));
    await tester.pumpAndSettle();
    expect(find.text("Second"), findsNothing);
  });

  testWidgets("repeating the visible alert keeps it on screen and restarts its timer", (tester) async {
    late PregoPopupAlertPresenter presenter;
    await tester.pumpWidget(
      _harness(
        Builder(
          builder: (context) {
            presenter = PregoPopupAlertPresenter.of(context);
            return const SizedBox.expand();
          },
        ),
      ),
    );

    presenter.show(title: "Busy");
    await tester.pumpAndSettle();
    final card = find.text("Busy");
    final element = tester.element(card);

    await tester.pump(const Duration(seconds: 2));
    presenter.show(title: "Busy");
    await tester.pump();

    // The same card stays, fully shown, with no new entrance.
    expect(tester.element(card), same(element));
    expect(tester.hasRunningAnimations, isFalse);

    // The timer restarted: still up past the first alert's 3 seconds.
    await tester.pump(const Duration(seconds: 2));
    expect(card, findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(card, findsNothing);
  });

  testWidgets("replacement remains safe while the first alert is dismissing", (tester) async {
    late PregoPopupAlertPresenter presenter;
    await tester.pumpWidget(
      _harness(
        Builder(
          builder: (context) {
            presenter = PregoPopupAlertPresenter.of(context);
            return const SizedBox.expand();
          },
        ),
      ),
    );

    presenter.show(title: "First", duration: null);
    await tester.pumpAndSettle();
    presenter.dismiss();
    await tester.pump(const Duration(milliseconds: 40));
    presenter.show(title: "Second", duration: null);
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text("First"), findsNothing);
    expect(find.text("Second"), findsOneWidget);
  });

  testWidgets("tracks the live top-bar banner inset", (tester) async {
    late BuildContext presentationContext;
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(extensions: [PregoDesignSystem.dark]),
        home: PregoGlassScaffold(
          title: "Screen",
          banner: const SizedBox(height: 30),
          slivers: [
            SliverFillRemaining(
              child: Builder(
                builder: (context) {
                  presentationContext = context;
                  return const SizedBox.expand();
                },
              ),
            ),
          ],
          titleLeading: null,
          titleKeptSuffix: null,
        ),
      ),
    );
    await tester.pumpAndSettle();

    final presenter = PregoPopupAlertPresenter.of(presentationContext);
    presenter.show(title: "Below banner", duration: null);
    await tester.pumpAndSettle();

    expect(
      tester.getTopLeft(find.byType(PregoPopupAlertsNotifications)).dy,
      PregoTopNavigation.barHeight + 30 + PregoSpacing.xl,
    );
  });

  for (final source in _PresenterSource.values) {
    testWidgets("${source.name} presenter follows a banner that appears while the alert shows", (tester) async {
      final banner = ValueNotifier<Widget?>(null);
      addTearDown(banner.dispose);
      late BuildContext screenContext;
      late BuildContext presentationContext;
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(extensions: [PregoDesignSystem.dark]),
          home: ValueListenableBuilder<Widget?>(
            valueListenable: banner,
            builder: (context, banner, _) {
              screenContext = context;
              return PregoGlassScaffold(
                title: "Screen",
                banner: banner,
                slivers: [
                  SliverFillRemaining(
                    child: Builder(
                      builder: (context) {
                        presentationContext = context;
                        return const SizedBox.expand();
                      },
                    ),
                  ),
                ],
                titleLeading: null,
                titleKeptSuffix: null,
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      final presenter = switch (source) {
        _PresenterSource.insideScaffold => PregoPopupAlertPresenter.of(presentationContext),
        _PresenterSource.aboveScaffold => PregoPopupAlertPresenter.of(screenContext),
        _PresenterSource.explicitOverlay => PregoPopupAlertPresenter.fromOverlayState(
          tester.state<OverlayState>(find.byType(Overlay).first),
        ),
      };
      presenter.show(title: "Sent", duration: null);
      await tester.pumpAndSettle();
      expect(
        tester.getTopLeft(find.byType(PregoPopupAlertsNotifications)).dy,
        PregoTopNavigation.barHeight + PregoSpacing.xl,
      );

      banner.value = const SizedBox(height: 30);
      await tester.pumpAndSettle();
      expect(
        tester.getTopLeft(find.byType(PregoPopupAlertsNotifications)).dy,
        PregoTopNavigation.barHeight + 30 + PregoSpacing.xl,
      );

      banner.value = null;
      await tester.pumpAndSettle();
      expect(
        tester.getTopLeft(find.byType(PregoPopupAlertsNotifications)).dy,
        PregoTopNavigation.barHeight + PregoSpacing.xl,
      );
    });
  }

  testWidgets("presenter captured on a popped screen shows below the remaining screen", (tester) async {
    final navigatorKey = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: navigatorKey,
        theme: ThemeData(extensions: [PregoDesignSystem.dark]),
        home: const PregoGlassScaffold(
          title: "Home",
          slivers: [SliverFillRemaining(child: SizedBox.expand())],
          titleLeading: null,
          titleKeptSuffix: null,
        ),
      ),
    );
    late BuildContext poppedContext;
    navigatorKey.currentState?.push(
      MaterialPageRoute<void>(
        builder: (_) => PregoGlassScaffold(
          title: "Detail",
          banner: const SizedBox(height: 30),
          slivers: [
            SliverFillRemaining(
              child: Builder(
                builder: (context) {
                  poppedContext = context;
                  return const SizedBox.expand();
                },
              ),
            ),
          ],
          titleLeading: null,
          titleKeptSuffix: null,
        ),
      ),
    );
    await tester.pumpAndSettle();

    final presenter = PregoPopupAlertPresenter.of(poppedContext);
    navigatorKey.currentState?.pop();
    await tester.pumpAndSettle();

    presenter.show(title: "After pop", duration: null);
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(
      tester.getTopLeft(find.byType(PregoPopupAlertsNotifications)).dy,
      PregoTopNavigation.barHeight + PregoSpacing.xl,
    );
  });

  testWidgets("explicit-overlay presenter clears the active scaffold banner", (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(extensions: [PregoDesignSystem.dark]),
        home: const PregoGlassScaffold(
          title: "Screen",
          banner: SizedBox(height: 30),
          slivers: [SliverFillRemaining(child: SizedBox.expand())],
          titleLeading: null,
          titleKeptSuffix: null,
        ),
      ),
    );
    await tester.pumpAndSettle();

    final presenter = PregoPopupAlertPresenter.fromOverlayState(
      tester.state<OverlayState>(find.byType(Overlay).first),
    );
    presenter.show(title: "Below banner", duration: null);
    await tester.pumpAndSettle();

    expect(
      tester.getTopLeft(find.byType(PregoPopupAlertsNotifications)).dy,
      PregoTopNavigation.barHeight + 30 + PregoSpacing.xl,
    );
  });
}

enum _PresenterSource() {
  insideScaffold,
  aboveScaffold,
  explicitOverlay,
}

Widget _harness(Widget child) {
  return MaterialApp(
    theme: ThemeData(extensions: [PregoDesignSystem.dark]),
    home: Scaffold(body: child),
  );
}

Future<PregoPopupAlertPresenter> _pumpPresenter({required WidgetTester tester}) async {
  late PregoPopupAlertPresenter presenter;
  await tester.pumpWidget(
    _harness(
      Builder(
        builder: (context) {
          presenter = PregoPopupAlertPresenter.of(context);
          return const SizedBox.expand();
        },
      ),
    ),
  );
  return presenter;
}
