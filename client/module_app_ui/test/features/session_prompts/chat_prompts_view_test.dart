import "dart:async";
import "dart:ui";

import "package:flutter/services.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:mocktail/mocktail.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_app_ui/src/features/session_prompts/chat_prompts_view.dart";
import "package:sesori_app_ui/src/widgets/list_search_field.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/module_prego.dart";

class _MockSessionRepository() extends Mock implements SessionRepository;

final DateTime _now = DateTime.now();

/// 300 prompts, ten a day, the newest today. Prompt n has seq n * 10.
const _total = 300;
DateTime _dayOf({required int number}) => DateTime(_now.year, _now.month, _now.day - (_total - number) ~/ 10);

SessionPromptIndexEntry _entry({required int number}) => SessionPromptIndexEntry.opener(
  messageId: "p$number",
  seq: number * 10,
  number: number,
  createdAt: _dayOf(number: number).add(Duration(hours: 8, minutes: number % 10)).millisecondsSinceEpoch,
  preview: "Prompt number $number",
  invocation: null,
);

SessionPromptPageAvailable _page({required int from, required int to}) => SessionPromptPageAvailable(
  entries: [for (var number = from; number <= to; number++) _entry(number: number)],
  olderCursor: from == 1 ? null : from * 10,
  newerCursor: to == _total ? null : to * 10,
  total: _total,
);

/// The bridge's answer over the 300 prompts.
SessionPromptPageAvailable _pageAt({required SessionPromptPagePosition position}) {
  final from = switch (position) {
    SessionPromptPageNewest() => _total - 49,
    SessionPromptPageBefore(:final seq) => seq ~/ 10 - 50,
    SessionPromptPageAfter(:final seq) => seq ~/ 10 + 1,
    SessionPromptPageDate(:final at) => [
      for (var number = 1; number <= _total; number++)
        if (_dayOf(number: number).millisecondsSinceEpoch >= at) number,
    ].first,
  };
  final to = position is SessionPromptPageBefore ? position.seq ~/ 10 - 1 : from + 49;
  return _page(from: from.clamp(1, _total), to: to.clamp(1, _total));
}

SessionSearchMatch _match({required int number}) => SessionSearchMatch(
  messageId: "p$number",
  seq: number * 10,
  createdAt: _entry(number: number).createdAt,
  author: SessionSearchAuthor.user,
  excerpt: SessionPromptExcerpt(before: "…about the ", match: "cake", after: " $number"),
);

Finder _row({required int number}) => find.byKey(ValueKey("p$number"));

void main() {
  late _MockSessionRepository repository;
  late List<String> landed;
  late List<String> opened;
  late LoadThroughOutcome outcome;
  late bool isPageHeld;
  late List<Completer<void>> held;

  setUpAll(() async {
    registerFallbackValue(const SessionPromptPagePosition.newest());
    // The test font is twice as wide, too wide for a row at the largest text size.
    final font = FontLoader(PregoTextTheme.fontFamily);
    for (final weight in ["Regular", "Medium"]) {
      font.addFont(rootBundle.load("packages/theme_prego/assets/fonts/SatoshiPrego/SatoshiPrego-$weight.otf"));
    }
    await font.load();
  });

  setUp(() {
    repository = _MockSessionRepository();
    landed = [];
    opened = [];
    outcome = const LoadThroughLoaded();
    isPageHeld = false;
    held = [];
    when(
      () => repository.getPromptPage(
        sessionId: "s1",
        position: any(named: "position"),
        limit: PromptPagesCubit.pageSize,
      ),
    ).thenAnswer((call) async {
      final position = call.namedArguments[#position];
      if (position is! SessionPromptPagePosition) throw StateError("no position");
      if (isPageHeld) {
        final hold = Completer<void>();
        held.add(hold);
        await hold.future;
      }
      return _pageAt(position: position);
    });
  });

  void searchFinds({required String query, required List<int> numbers}) =>
      when(
        () => repository.searchSession(
          sessionId: "s1",
          query: query,
          author: null,
          limit: MessageSearchCubit.pageSize,
          before: null,
        ),
      ).thenAnswer(
        (_) async => SessionSearchAvailable(
          matches: [for (final number in numbers) _match(number: number)],
          nextCursor: null,
          total: numbers.length,
        ),
      );

  void searchFails() => when(
    () => repository.searchSession(
      sessionId: "s1",
      query: any(named: "query"),
      author: null,
      limit: MessageSearchCubit.pageSize,
      before: null,
    ),
  ).thenAnswer((_) async => SessionSearchFailure(error: ApiError.generic()));

  Future<void> pump({
    required WidgetTester tester,
    required String? anchor,
    required double textScale,
    bool autofocusSearch = false,
  }) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(extensions: [PregoDesignSystem.light]),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
          child: child ?? const SizedBox.shrink(),
        ),
        home: SessionDetailPresentationScope(
          messageImageRepository: () => throw StateError("Unused"),
          sessionRepository: () => repository,
          createPendingPageCubit: ({required requestId, required sessionId}) => throw StateError("Unused"),
          createPendingFormCubit: ({required requestId, required sessionId}) => throw StateError("Unused"),
          createFilePreviewCubit: ({required reference}) => throw StateError("Unused"),
          createExternalActionCubit: ({required requestId, required sessionId}) => throw StateError("Unused"),
          openExternalLink: ({required url, required mode}) => throw StateError("Unused"),
          openSession: ({required projectId, required sessionId, required sessionTitle, required readOnly}) {},
          returnToSession: ({required projectId, required sessionId, required sessionTitle, required readOnly}) {},
          openHarnessSettings: () {},
          openBridgeSettings: () {},
          openSideChat: null,
          child: ChatPromptsView(
            sessionId: "s1",
            anchorMessageId: anchor,
            maxWidth: null,
            filterChipSize: PregoFilterChipSize.regular,
            autofocusSearch: autofocusSearch,
            onLoadThrough: ({required messageId, required seq}) async {
              opened.add("$messageId@$seq");
              return outcome;
            },
            onMessageTap: ({required messageId}) => landed.add(messageId),
            onClose: () => landed.add("closed"),
            onUnsupported: () => landed.add("unsupported"),
            fullListBuilder: (_) => const Text("Every prompt"),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets("opens at the newest prompts and pages older ones in without moving the reader's row", (tester) async {
    tester.view.physicalSize = const Size(390, 800);
    await pump(tester: tester, anchor: null, textScale: 1);
    expect(_row(number: 300).hitTestable(), findsOneWidget);
    expect(find.text("300 prompts"), findsOneWidget);

    isPageHeld = true;
    // Up to near the first of the fifty, which asks for the ones above.
    await tester.drag(find.byType(CustomScrollView), const Offset(0, 1000));
    await tester.pump(const Duration(seconds: 1));
    expect(held, hasLength(1));
    final reader = _row(number: 270).hitTestable();
    final before = tester.getTopLeft(reader).dy;
    held.single.complete();
    isPageHeld = false;
    await tester.pump();
    await tester.pump();
    expect(tester.getTopLeft(reader).dy, before);
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(reader).dy, before);

    await tester.drag(find.byType(CustomScrollView), const Offset(0, 1500));
    await tester.pumpAndSettle();
    expect(_row(number: 230).hitTestable(), findsOneWidget);
  });

  testWidgets("a fling goes on through a page that joins above it", (tester) async {
    tester.view.physicalSize = const Size(390, 800);
    await pump(tester: tester, anchor: null, textScale: 1);
    isPageHeld = true;
    await tester.fling(find.byType(CustomScrollView), const Offset(0, 300), 3000);
    await tester.pump(const Duration(milliseconds: 50));
    while (held.isEmpty) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    final position = tester.state<ScrollableState>(find.byType(Scrollable).last).position;
    final offsetBefore = position.pixels;
    held.single.complete();
    isPageHeld = false;
    // Two frames: one brings the page in, the next moves the fling on.
    await tester.pump(const Duration(milliseconds: 16));
    await tester.pump(const Duration(milliseconds: 16));
    // Fifty rows and their headings joined above, so the offset grew by them.
    expect(position.pixels, greaterThan(offsetBefore + 1500));
    expect(position.isScrollingNotifier.value, isTrue);
    final during = position.pixels;
    await tester.pump(const Duration(milliseconds: 100));
    expect(position.pixels, lessThan(during));
    expect(during - position.pixels, lessThan(400));
    await tester.pumpAndSettle();
  });

  testWidgets("goes to a date, pages on from there, and jumps back to the latest", (tester) async {
    tester.view.physicalSize = const Size(390, 800);
    await pump(tester: tester, anchor: null, textScale: 1);
    await tester.tap(find.byKey(const Key("session-prompts-date")));
    await tester.pumpAndSettle();
    expect(find.text("Go to a date"), findsOneWidget);
    final day = _dayOf(number: 105);
    tester.widget<PregoDateTimeWheel>(find.byType(PregoDateTimeWheel)).onChanged(day);
    await tester.tap(find.byKey(const Key("session-prompts-date-go")));
    await tester.pumpAndSettle();

    // The day's first prompt lies right under its heading, below the header.
    final first = _row(number: 101).hitTestable();
    expect(first, findsOneWidget);
    expect(tester.getTopLeft(first).dy, lessThan(110));
    // The pages on both sides are already there.
    await tester.drag(find.byType(CustomScrollView), const Offset(0, 200));
    await tester.pumpAndSettle();
    expect(_row(number: 98).hitTestable(), findsOneWidget);

    await tester.tap(find.text("Jump to latest"));
    await tester.pumpAndSettle();
    expect(_row(number: 300).hitTestable(), findsOneWidget);
    expect(find.text("Jump to latest").hitTestable(), findsNothing);
  });

  testWidgets("jumps back to the latest, not to the prompt the reader came from", (tester) async {
    tester.view.physicalSize = const Size(390, 800);
    await pump(tester: tester, anchor: "p270", textScale: 1);
    expect(_row(number: 270).hitTestable(), findsOneWidget);
    await tester.tap(find.byKey(const Key("session-prompts-date")));
    await tester.pumpAndSettle();
    tester.widget<PregoDateTimeWheel>(find.byType(PregoDateTimeWheel)).onChanged(_dayOf(number: 105));
    await tester.tap(find.byKey(const Key("session-prompts-date-go")));
    await tester.pumpAndSettle();
    await tester.tap(find.text("Jump to latest"));
    await tester.pumpAndSettle();
    expect(_row(number: 300).hitTestable(), findsOneWidget);
  });

  testWidgets("a search lies over the prompts, which are where they were once it is cleared", (tester) async {
    tester.view.physicalSize = const Size(390, 800);
    searchFinds(query: "cake", numbers: [290, 120]);
    searchFinds(query: "wedding", numbers: []);
    await pump(tester: tester, anchor: null, textScale: 1);
    await tester.drag(find.byType(CustomScrollView), const Offset(0, 300));
    await tester.pumpAndSettle();
    final before = tester.getTopLeft(_row(number: 285)).dy;
    final fieldHeight = tester.getSize(find.byType(ListSearchField)).height;

    await tester.enterText(find.byType(TextField), "cake");
    await tester.pump(const Duration(milliseconds: 250));
    await tester.pumpAndSettle();
    expect(find.text("2 matches"), findsOneWidget);
    // On the filter and on both matches.
    expect(find.text("You"), findsNWidgets(3));
    expect(find.byKey(const Key("session-prompts-date")), findsNothing);
    expect(tester.getSize(find.byType(ListSearchField)).height, fieldHeight);
    await tester.tap(find.textContaining("cake 120", findRichText: true));
    await tester.pumpAndSettle();
    expect(opened, ["p120@1200"]);
    expect(landed, ["p120"]);

    await tester.enterText(find.byType(TextField), "wedding");
    await tester.pump(const Duration(milliseconds: 250));
    await tester.pumpAndSettle();
    expect(find.text("No matches"), findsOneWidget);

    await tester.tap(find.byTooltip("Clear search"));
    await tester.pumpAndSettle();
    expect(find.text("No matches"), findsNothing);
    expect(tester.getTopLeft(_row(number: 285).hitTestable()).dy, before);
    expect(find.byKey(const Key("session-prompts-date")), findsOneWidget);
  });

  testWidgets("a prompt that can't be opened says why and stays", (tester) async {
    tester.view.physicalSize = const Size(390, 800);
    outcome = const LoadThroughFailed();
    await pump(tester: tester, anchor: null, textScale: 1);
    await tester.tap(_row(number: 299));
    await tester.pumpAndSettle();
    expect(opened, ["p299@2990"]);
    expect(landed, isEmpty);
    expect(find.text("Couldn't open this prompt. Check your connection and try again."), findsOneWidget);
  });

  testWidgets("a bridge without pages lists every prompt instead", (tester) async {
    tester.view.physicalSize = const Size(390, 800);
    when(
      () => repository.getPromptPage(
        sessionId: "s1",
        position: any(named: "position"),
        limit: PromptPagesCubit.pageSize,
      ),
    ).thenAnswer((_) async => const SessionPromptPageUnsupported());
    await pump(tester: tester, anchor: null, textScale: 1);
    expect(find.text("Every prompt"), findsOneWidget);
    expect(find.byType(ListSearchField), findsNothing);
    expect(landed, ["unsupported"]);
  });

  group("the replies", () {
    /// The bridge finds a reply by its number for [author], or for both sides.
    void repliesFound({required SessionSearchAuthor? author, required List<int> numbers}) =>
        when(
          () => repository.searchSession(
            sessionId: "s1",
            query: "cake",
            author: author,
            limit: MessageSearchCubit.pageSize,
            before: null,
          ),
        ).thenAnswer(
          (_) async => SessionSearchAvailable(
            matches: [for (final number in numbers) _match(number: number)],
            nextCursor: null,
            total: numbers.length,
          ),
        );

    void promptsFound({required List<int> numbers}) {
      when(() => repository.searchPrompts(sessionId: "s1", query: "cake")).thenAnswer(
        (_) async => SessionPromptSearchAvailable(
          matches: [
            for (final number in numbers)
              SessionPromptSearchMatch(
                messageId: "p$number",
                excerpt: SessionPromptExcerpt(before: "", match: "cake", after: " $number"),
              ),
          ],
        ),
      );
      when(() => repository.getPromptIndex(sessionId: "s1")).thenAnswer(
        (_) async => SessionPromptIndexAvailable(entries: _page(from: 1, to: _total).entries),
      );
    }

    Future<void> searchCake(WidgetTester tester) async {
      await tester.enterText(find.byType(TextField), "cake");
      await tester.pump(const Duration(milliseconds: 250));
      await tester.pump(const Duration(milliseconds: 400));
    }

    const line = "Only your messages can be searched right now.";

    testWidgets("a filter narrows the matches and folds away with the search", (tester) async {
      tester.view.physicalSize = const Size(390, 800);
      repliesFound(author: null, numbers: [290, 120]);
      repliesFound(author: SessionSearchAuthor.sesori, numbers: [120]);
      await pump(tester: tester, anchor: null, textScale: 1);
      final filter = find.byKey(const Key("message-search-sesori"));
      expect(filter, findsNothing);
      await searchCake(tester);
      expect(find.text("2 matches"), findsOneWidget);
      await tester.tap(filter);
      await tester.pumpAndSettle();
      expect(find.text("1 match"), findsOneWidget);
      await tester.enterText(find.byType(TextField), "");
      await tester.pumpAndSettle();
      expect(filter, findsNothing);
      expect(_row(number: 300).hitTestable(), findsOneWidget);
    });

    for (final (name, isComputer) in [("the computer", true), ("the phone", false)]) {
      testWidgets(
        "a filter and then the x leave the keyboard ${isComputer ? "with" : "away from"} the field on $name",
        (
          tester,
        ) async {
          tester.view.physicalSize = const Size(390, 800);
          repliesFound(author: null, numbers: [290, 120]);
          repliesFound(author: SessionSearchAuthor.sesori, numbers: [120]);
          await pump(tester: tester, anchor: null, textScale: 1, autofocusSearch: isComputer);
          await searchCake(tester);
          final field = tester.state<EditableTextState>(find.byType(EditableText)).widget.focusNode;
          final kind = isComputer ? PointerDeviceKind.mouse : PointerDeviceKind.touch;
          expect(field.hasFocus, isTrue);

          await tester.tap(find.byKey(const Key("message-search-sesori")), kind: kind);
          await tester.pumpAndSettle();
          expect(find.text("1 match"), findsOneWidget);
          expect(field.hasFocus, isComputer);

          // However the field lost the keyboard, the x brings it back there.
          field.unfocus();
          await tester.pump();
          await tester.tap(find.byTooltip("Clear search"), kind: kind);
          await tester.pumpAndSettle();
          expect(find.text("cake"), findsNothing);
          expect(field.hasFocus, isComputer);
        },
      );
    }

    testWidgets("join by themselves once they can be searched, but not under the reader's finger", (tester) async {
      tester.view.physicalSize = const Size(390, 800);
      when(
        () => repository.searchSession(
          sessionId: "s1",
          query: "cake",
          author: null,
          limit: MessageSearchCubit.pageSize,
          before: null,
        ),
      ).thenAnswer((_) async => const SessionSearchNotIndexedResult());
      promptsFound(numbers: [for (var number = 1; number <= 40; number++) number]);
      await pump(tester: tester, anchor: null, textScale: 1);
      await searchCake(tester);
      expect(find.text(line), findsOneWidget);
      expect(find.byKey(const Key("message-search-all")), findsNothing);

      repliesFound(author: null, numbers: [290]);
      final finger = await tester.startGesture(tester.getCenter(find.textContaining("cake 40", findRichText: true)));
      await finger.moveBy(const Offset(0, -60));
      await tester.pump(const Duration(seconds: 5));
      expect(find.text(line), findsOneWidget);
      expect(find.textContaining("cake 39", findRichText: true), findsOneWidget);

      await finger.up();
      await tester.pumpAndSettle();
      expect(find.text(line), findsNothing);
      expect(find.byKey(const Key("message-search-all")), findsOneWidget);
      expect(find.text("1 match"), findsOneWidget);
    });
  });

  group("the keyboard", () {
    Future<void> raise(WidgetTester tester, {required double to}) async {
      // In steps, as a phone reports it.
      final from = tester.view.viewInsets.bottom;
      for (var step = 1; step <= 5; step++) {
        tester.view.viewInsets = FakeViewPadding(bottom: from + (to - from) * step / 5);
        await tester.pump(const Duration(milliseconds: 16));
        expect(tester.takeException(), isNull);
      }
      await tester.pumpAndSettle();
    }

    for (final (name, size, keyboard, textScale) in [
      ("a phone", const Size(390, 844), 336.0, 1.0),
      ("a phone at the largest text size", const Size(390, 844), 336.0, 3.12),
      ("a small phone at the largest text size", const Size(320, 640), 260.0, 3.12),
      ("a phone on its side", const Size(844, 390), 200.0, 1.0),
      ("an unfolded foldable", const Size(673, 841), 300.0, 1.0),
      ("an iPad", const Size(1024, 1366), 420.0, 1.0),
    ]) {
      testWidgets("leaves the newest prompt in view on $name", (tester) async {
        tester.view.physicalSize = size;
        await pump(tester: tester, anchor: null, textScale: textScale);
        final rested = tester.getRect(_row(number: 300));
        await raise(tester, to: keyboard);
        final risen = tester.getRect(_row(number: 300));
        expect(risen.bottom, lessThanOrEqualTo(size.height - keyboard));
        expect(_row(number: 300).hitTestable(), findsOneWidget);
        expect(rested.top - risen.top, moreOrLessEquals(keyboard));
        await raise(tester, to: 0);
        expect(tester.getRect(_row(number: 300)).top, moreOrLessEquals(rested.top));
      });
    }

    testWidgets("moves the end of the list with it on every frame", (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      await pump(tester: tester, anchor: null, textScale: 1);
      final rested = tester.getTopLeft(_row(number: 300)).dy;
      for (final height in [40.0, 180.0, 336.0, 180.0, 0.0]) {
        tester.view.viewInsets = FakeViewPadding(bottom: height);
        await tester.pump();
        expect(tester.getTopLeft(_row(number: 300)).dy, moreOrLessEquals(rested - height));
      }
    });

    // A new chat's list is shorter than the screen, so its end is its start.
    for (final count in [3, 7, 10]) {
      testWidgets("moves no row of $count prompts", (tester) async {
        when(
          () => repository.getPromptPage(
            sessionId: "s1",
            position: any(named: "position"),
            limit: PromptPagesCubit.pageSize,
          ),
        ).thenAnswer(
          (_) async => SessionPromptPageAvailable(
            // One day, so the list has a single heading.
            entries: [for (var number = 1; number <= count; number++) _entry(number: number)],
            olderCursor: null,
            newerCursor: null,
            total: count,
          ),
        );
        tester.view.physicalSize = const Size(390, 844);
        await pump(tester: tester, anchor: null, textScale: 1);
        final top = tester.getTopLeft(_row(number: 1)).dy;
        for (var step = 1; step <= 30; step++) {
          tester.view.viewInsets = FakeViewPadding(bottom: 336 * (step / 7).clamp(0, 1));
          await tester.pump(const Duration(milliseconds: 16));
          expect(tester.getTopLeft(_row(number: 1)).dy, moreOrLessEquals(top), reason: "frame $step");
        }
      }, variant: const TargetPlatformVariant({TargetPlatform.iOS, TargetPlatform.android}));
    }

    testWidgets("shows a prompt that arrives while it opens", (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      final newer = Completer<SessionPromptPageResult>();
      when(
        () => repository.getPromptPage(
          sessionId: "s1",
          position: any(named: "position"),
          limit: PromptPagesCubit.pageSize,
        ),
      ).thenAnswer((call) {
        if (call.namedArguments[#position] is SessionPromptPageAfter) return newer.future;
        final page = _page(from: 250, to: 299);
        return Future.value(
          SessionPromptPageAvailable(entries: page.entries, olderCursor: null, newerCursor: 2990, total: _total),
        );
      });
      await pump(tester: tester, anchor: null, textScale: 1);
      for (var step = 1; step <= 7; step++) {
        tester.view.viewInsets = FakeViewPadding(bottom: 48.0 * step);
        if (step == 3) newer.complete(_page(from: 300, to: 300));
        await tester.pump(const Duration(milliseconds: 16));
      }
      await tester.pumpAndSettle();
      expect(tester.getRect(_row(number: 300)).bottom, lessThanOrEqualTo(844 - 336));
    });

    testWidgets("leaves a list scrolled away from its end where it is", (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      await pump(tester: tester, anchor: null, textScale: 1);
      await tester.drag(find.byType(CustomScrollView), const Offset(0, 500));
      await tester.pumpAndSettle();
      final row = _row(number: 280);
      final at = tester.getTopLeft(row);
      await raise(tester, to: 336);
      expect(tester.getTopLeft(row).dy, moreOrLessEquals(at.dy));
      await raise(tester, to: 0);
      expect(tester.getTopLeft(row).dy, moreOrLessEquals(at.dy));
    });

    testWidgets("leaves Retry in view after a search that failed", (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      searchFails();
      await pump(tester: tester, anchor: null, textScale: 2);
      await raise(tester, to: 260);
      await tester.enterText(find.byType(TextField), "cake");
      await tester.pump(const Duration(milliseconds: 250));
      await tester.pumpAndSettle();
      final retry = find.byKey(const Key("session-prompts-retry"));
      expect(retry.hitTestable(), findsOneWidget);
      expect(tester.getRect(retry).bottom, lessThanOrEqualTo(640 - 260));
    });
  });

  testWidgets("a row too narrow for its time keeps the prompt's words", (tester) async {
    final time = find.descendant(of: _row(number: 299), matching: find.textContaining(RegExp(r"^\d+:\d\d")));
    final words = find.descendant(of: _row(number: 299), matching: find.text("Prompt number 299"));
    tester.view.physicalSize = const Size(320, 640);
    await pump(tester: tester, anchor: null, textScale: 1);
    expect(time, findsOneWidget);
    await pump(tester: tester, anchor: null, textScale: 3.12);
    expect(tester.takeException(), isNull);
    expect(time, findsNothing);
    expect(tester.getSize(words).width, greaterThan(100));
  });

  testWidgets("fits a 320 px window with large text", (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    searchFinds(query: "cake", numbers: [290, 120]);
    await pump(tester: tester, anchor: "p295", textScale: 1.3);
    expect(_row(number: 295).hitTestable(), findsOneWidget);
    await tester.tap(find.byKey(const Key("session-prompts-date")));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key("session-prompts-date-go")));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), "cake");
    await tester.pump(const Duration(milliseconds: 250));
    await tester.pumpAndSettle();
    expect(find.text("You"), findsNWidgets(3));
    expect(tester.takeException(), isNull);
  });
}
