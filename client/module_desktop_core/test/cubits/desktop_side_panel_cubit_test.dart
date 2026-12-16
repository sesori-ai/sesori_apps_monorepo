import "dart:async";

import "package:mocktail/mocktail.dart";
import "package:sesori_desktop_core/sesori_desktop_core.dart";
import "package:test/test.dart";

void main() {
  late _Repository repository;
  late DesktopSidePanelCubit cubit;

  setUpAll(() => registerFallbackValue(const DesktopSidePanelLayout()));
  setUp(() {
    repository = _Repository();
    when(repository.readSidePanelLayout).thenAnswer((_) async => const DesktopSidePanelLayout());
    when(() => repository.writeSidePanelLayout(layout: any(named: "layout"))).thenAnswer((_) async {});
  });
  tearDown(() => cubit.close());

  test("restores width, hidden and tab, clamping the width", () async {
    when(repository.readSidePanelLayout).thenAnswer(
      (_) async => const DesktopSidePanelLayout(width: 900, hidden: true, tab: DesktopSidePanelTab.calendar),
    );
    cubit = DesktopSidePanelCubit(repository: repository);
    await pumpEventQueue();
    expect(cubit.state, const DesktopSidePanelLayout(width: 560, hidden: true, tab: DesktopSidePanelTab.calendar));
  });

  test("drag clamps in memory and persists only on commit", () async {
    cubit = DesktopSidePanelCubit(repository: repository);
    await pumpEventQueue();
    cubit.resize(width: 100);
    expect(cubit.state.width, 280);
    cubit.resize(width: 420);
    verifyNever(() => repository.writeSidePanelLayout(layout: any(named: "layout")));
    await cubit.saveLayout();
    verify(() => repository.writeSidePanelLayout(layout: const DesktopSidePanelLayout(width: 420))).called(1);
  });

  test("a drag's hide persists the width the drag began from and reopens there", () async {
    cubit = DesktopSidePanelCubit(repository: repository);
    await pumpEventQueue();
    cubit.resize(width: 280);
    await cubit.hideFromDrag(reopenWidth: 400);
    expect(cubit.state, const DesktopSidePanelLayout(width: 280, hidden: true));
    verify(() => repository.writeSidePanelLayout(layout: const DesktopSidePanelLayout(width: 400, hidden: true)))
        .called(1);
    await cubit.toggleHidden();
    expect(cubit.state, const DesktopSidePanelLayout(width: 400));
  });

  test("selecting a tab persists it and reveals a hidden panel", () async {
    cubit = DesktopSidePanelCubit(repository: repository);
    await pumpEventQueue();
    await cubit.toggleHidden();
    await cubit.selectTab(tab: DesktopSidePanelTab.agents);
    expect(cubit.state, const DesktopSidePanelLayout(tab: DesktopSidePanelTab.agents));
    verify(() => repository.writeSidePanelLayout(layout: const DesktopSidePanelLayout(tab: DesktopSidePanelTab.agents)))
        .called(1);
  });

  test("replacing the tab keeps a hidden panel hidden and persists it", () async {
    when(repository.readSidePanelLayout).thenAnswer(
      (_) async => const DesktopSidePanelLayout(width: 420, hidden: true, tab: DesktopSidePanelTab.pullRequests),
    );
    cubit = DesktopSidePanelCubit(repository: repository);
    await pumpEventQueue();
    await cubit.replaceTab(tab: DesktopSidePanelTab.inbox);
    expect(cubit.state, const DesktopSidePanelLayout(width: 420, hidden: true));
    verify(
      () => repository.writeSidePanelLayout(layout: const DesktopSidePanelLayout(width: 420, hidden: true)),
    ).called(1);
  });

  test("the Questions and To-dos tabs earlier builds stored open the Inbox", () {
    for (final stored in ["questions", "todos"]) {
      expect(DesktopSidePanelLayout.fromJson({"tab": stored}).tab, DesktopSidePanelTab.inbox);
    }
  });

  test("pending restore does not overwrite a tab the user picked", () async {
    final restore = Completer<DesktopSidePanelLayout>();
    when(repository.readSidePanelLayout).thenAnswer((_) => restore.future);
    cubit = DesktopSidePanelCubit(repository: repository);
    final save = cubit.selectTab(tab: DesktopSidePanelTab.agents);
    restore.complete(const DesktopSidePanelLayout(tab: DesktopSidePanelTab.calendar));
    await save;
    expect(cubit.state.tab, DesktopSidePanelTab.agents);
  });

  test("pending restore does not overwrite a drag that left the width as it was", () async {
    final restore = Completer<DesktopSidePanelLayout>();
    when(repository.readSidePanelLayout).thenAnswer((_) => restore.future);
    cubit = DesktopSidePanelCubit(repository: repository);
    cubit.resize(width: 360);
    final save = cubit.saveLayout();
    restore.complete(const DesktopSidePanelLayout(width: 480, tab: DesktopSidePanelTab.calendar));
    await save;
    expect(cubit.state, const DesktopSidePanelLayout());
    verify(() => repository.writeSidePanelLayout(layout: const DesktopSidePanelLayout())).called(1);
  });

  test("read and write failures keep the live layout", () async {
    when(repository.readSidePanelLayout).thenThrow(const FormatException("invalid side panel JSON"));
    when(() => repository.writeSidePanelLayout(layout: any(named: "layout"))).thenThrow(StateError("disk unavailable"));
    cubit = DesktopSidePanelCubit(repository: repository);
    await pumpEventQueue();
    expect(cubit.state, const DesktopSidePanelLayout());
    await cubit.toggleHidden();
    expect(cubit.state.hidden, isTrue);
  });
}

class _Repository() extends Mock implements DesktopInstanceRepository;
