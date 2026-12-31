import "dart:async";

import "package:flutter_bloc/flutter_bloc.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:mocktail/mocktail.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_dart_core/testing.dart";
import "package:theme_prego/components/buttons/prego_buttons_solid.dart";
import "package:theme_prego/module_prego.dart";

class _LeavingSelectedComputerService() extends FakeSelectedComputerService {
  final StreamController<String?> names = StreamController<String?>.broadcast();

  @override
  Stream<String?> get leftGone => names.stream;
}

void main() {
  late _LeavingSelectedComputerService selectedComputer;
  late MockRegisteredBridgesService registeredBridges;
  late List<(String, ComputerSwitchSource)> switches;
  late StreamController<void> droppedCheckIns;

  final laptop = testBridgeSummary(id: "br_laptop", name: "dev-laptop");
  final workstation = testBridgeSummary(id: "br_workstation", name: "workstation");

  Future<void> pumpAlerts(WidgetTester tester) async {
    registeredBridges = MockRegisteredBridgesService();
    switches = [];
    selectedComputer = _LeavingSelectedComputerService();
    addTearDown(selectedComputer.names.close);
    droppedCheckIns = StreamController.broadcast();
    addTearDown(droppedCheckIns.close);
    final bridgeSettings = MockBridgeSettingsService();
    when(() => bridgeSettings.droppedCheckIns).thenAnswer((_) => droppedCheckIns.stream);
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(extensions: [PregoDesignSystem.light]),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: BlocProvider(
          create: (_) => ComputerAlertCubit(
            registeredBridgesService: registeredBridges,
            activeBridgeLocality: const FakeActiveBridgeLocality(),
            selectedComputerService: selectedComputer,
            bridgeSettingsService: bridgeSettings,
          ),
          child: ComputerAlerts(
            navigatorKey: null,
            onSwitchComputer: ({required bridgeId, required source}) => switches.add((bridgeId, source)),
            child: const Scaffold(),
          ),
        ),
      ),
    );
  }

  Future<void> linkWorkstation(WidgetTester tester) async {
    registeredBridges.emitBridges(bridges: [laptop]);
    await tester.pump();
    registeredBridges.emitBridges(bridges: [workstation, laptop]);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
  }

  testWidgets("names a newly linked computer and offers to switch to it", (tester) async {
    await pumpAlerts(tester);

    await linkWorkstation(tester);

    expect(find.text("workstation is now linked"), findsOneWidget);
    expect(find.text("Switch"), findsOneWidget);
  });

  testWidgets("Switch switches to that computer from the alert and dismisses it", (tester) async {
    await pumpAlerts(tester);
    await linkWorkstation(tester);

    await tester.tap(find.widgetWithText(PregoButtonsSolid, "Switch"));
    await tester.pumpAndSettle();

    expect(switches, [("br_workstation", ComputerSwitchSource.alert)]);
    expect(find.text("workstation is now linked"), findsNothing);
  });

  testWidgets("stays long enough to act on, then leaves on its own", (tester) async {
    await pumpAlerts(tester);
    await linkWorkstation(tester);

    await tester.pump(const Duration(seconds: 5));
    expect(find.text("workstation is now linked"), findsOneWidget);

    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
    expect(find.text("workstation is now linked"), findsNothing);
  });

  testWidgets("says each time that a check-in change was not saved, over any screen", (tester) async {
    await pumpAlerts(tester);
    const text = "Couldn't save. Your last saved settings are back.";
    expect(find.text(text), findsNothing);

    for (var i = 0; i < 2; i++) {
      droppedCheckIns.add(null);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text(text), findsOneWidget);
      await tester.pump(const Duration(seconds: 9));
      await tester.pumpAndSettle();
      expect(find.text(text), findsNothing);
    }
  });

  for (final (name, text) in [
    ("Studio Mac", "“Studio Mac” was removed from your account."),
    (null, "The computer you used was removed from your account."),
  ]) {
    testWidgets("says that $name was removed, without a Switch", (tester) async {
      await pumpAlerts(tester);

      selectedComputer.names.add(name);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text(text), findsOneWidget);
      expect(find.text("Switch"), findsNothing);
      await tester.pump(const Duration(seconds: 9));
      await tester.pumpAndSettle();
      expect(find.text(text), findsNothing);
    });
  }
}
