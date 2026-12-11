import "package:bloc_test/bloc_test.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:mocktail/mocktail.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/components/buttons/prego_buttons_solid.dart";
import "package:theme_prego/module_prego.dart";

class _MockSesoriWorkCubit() extends MockCubit<SesoriWorkState> implements SesoriWorkCubit;

Widget _app({required Widget child}) => MaterialApp(
  theme: buildPregoThemeData(brightness: Brightness.light),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: child,
);

SesoriWorkItem _item({required String id, required SesoriWorkItemState state}) => SesoriWorkItem(
  id: id,
  name: "Item $id",
  summary: null,
  details: null,
  subtasks: const [SesoriWorkSubtask(id: "a", text: "Write the brief", completedAt: null)],
  createdAt: 0,
  updatedAt: 0,
  state: state,
);

void main() {
  late _MockSesoriWorkCubit cubit;

  setUp(() => cubit = _MockSesoriWorkCubit());

  Future<void> pump(WidgetTester tester, {required SesoriWorkState state}) async {
    when(() => cubit.state).thenReturn(state);
    await tester.pumpWidget(_app(child: SesoriWorkView(createCubit: () => cubit)));
    await tester.pumpAndSettle();
  }

  testWidgets("shows Sesori's own list read-only, titled apart from the user's To-dos", (tester) async {
    await pump(
      tester,
      state: SesoriWorkState.loaded(
        openItems: [_item(id: "launch", state: const SesoriWorkItemState.open())],
        blockedItems: [
          _item(
            id: "deploy",
            state: const SesoriWorkItemState.blocked(
              reason: "Needs the API key",
              blockedAt: 0,
              until: SesoriWorkUnblock.sesoriDecides(),
              waitsOnSesori: true,
            ),
          ),
        ],
        doneItems: [
          _item(
            id: "audit",
            state: const SesoriWorkItemState.completed(completedAt: 0, note: "Shipped"),
          ),
        ],
      ),
    );

    expect(find.text("Sesori's work list"), findsOneWidget);
    expect(find.text("Open · 1"), findsOneWidget);
    expect(find.byKey(const Key("sesori-agent-work-launch")), findsOneWidget);
    expect(find.text("Blocked · 1"), findsOneWidget);
    expect(find.text("Needs the API key"), findsOneWidget);
    expect(find.text("Only Sesori changes this list. Your own To-dos are in the To-dos tab."), findsOneWidget);
    // Nothing on the list completes or edits it: no checkbox and no button
    // beyond the Done fold.
    expect(find.byType(Checkbox), findsNothing);
    expect(find.byType(PregoButtonsSolid), findsNothing);

    // Done stays folded until the user unfolds it.
    expect(find.byKey(const Key("sesori-agent-done-audit")), findsNothing);
    await tester.tap(find.text("Show"));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key("sesori-agent-done-audit")), findsOneWidget);
  });

  testWidgets("says so when Sesori's list is empty", (tester) async {
    await pump(
      tester,
      state: const SesoriWorkState.loaded(openItems: [], blockedItems: [], doneItems: []),
    );
    expect(find.text("Sesori's list is empty."), findsOneWidget);
  });

  testWidgets("while Sesori restarts, says why there is no list", (tester) async {
    await pump(tester, state: const SesoriWorkState.restarting());
    expect(find.text("Sesori is restarting."), findsOneWidget);
    expect(find.text("Its work list shows once it's back."), findsOneWidget);
  });

  testWidgets("a failed first load offers Try again", (tester) async {
    when(cubit.refresh).thenAnswer((_) async => true);
    await pump(tester, state: const SesoriWorkState.loadFailed());
    expect(find.text("Couldn't load Sesori's work list."), findsOneWidget);
    await tester.tap(find.text("Try again"));
    verify(cubit.refresh).called(1);
  });

  testWidgets("a pull to refresh that fails while the list shows says so", (tester) async {
    when(cubit.refresh).thenAnswer((_) async => false);
    await pump(
      tester,
      state: SesoriWorkState.loaded(
        openItems: [_item(id: "launch", state: const SesoriWorkItemState.open())],
        blockedItems: const [],
        doneItems: const [],
      ),
    );

    await tester.fling(find.byType(CustomScrollView), const Offset(0, 400), 1000);
    await tester.pumpAndSettle();

    verify(cubit.refresh).called(1);
    expect(find.text("Couldn't refresh Sesori's work list"), findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 5));
  });
}
