import "package:bloc_test/bloc_test.dart";
import "package:flutter/rendering.dart" show RenderParagraph;
import "package:flutter_bloc/flutter_bloc.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_desktop/core/widgets/desktop_bridge_popover.dart";
import "package:sesori_desktop/core/widgets/desktop_bridge_recovery_card.dart";
import "package:sesori_desktop/features/sesori/desktop_disconnected_status.dart";
import "package:sesori_desktop_core/sesori_desktop_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/module_prego.dart";

class _Bridge() extends MockCubit<BridgeControlState> implements BridgeControlCubit;

/// The three places that offer Take over, the pages in a window as small as it
/// gets.
class const _Places() extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(
        child: Column(
          children: [
            Expanded(
              // As the page around it does.
              child: SingleChildScrollView(
                child: DesktopBridgeRecoveryView(
                  bridge: null,
                  onStartBridge: () async {},
                  onOpenAccountSettings: () {},
                ),
              ),
            ),
            const DesktopBridgeRecoveryCard(shown: true),
          ],
        ),
      ),
      SizedBox(
        width: 300,
        child: SingleChildScrollView(
          child: DesktopBridgePopover(close: () {}, onOpenSettings: () {}),
        ),
      ),
    ],
  );
}

void main() {
  const elsewhere =
      "Another copy of this computer's bridge is running, here or on a cloned machine. Stop it where it was started. If it comes back, turn off the service that starts\u00a0it.";
  const here =
      "Another bridge is running on this computer. Take over to use Sesori's own. This stops the other bridge. If it comes back, turn off the service that starts\u00a0it.";
  const survived = "The other bridge couldn't be stopped and is still running. Try again, or quit it\u00a0yourself.";
  final takenOver = BridgeControlStatus.offline.copyWith(
    helperOnline: true,
    startup: ControlStartupState.ready,
    relay: ControlRelayConnectionState.takenOver,
  );

  for (final DesktopTextSize(:scale) in [DesktopTextSize.standard, DesktopTextSize.larger]) {
    for (final (name, state, message, places) in [
      ("on this computer", _state(process: const BridgeProcessContention(), survived: false), here, 2),
      // The menu has room for it too.
      ("that survived", _state(process: const BridgeProcessContention(), survived: true), survived, 3),
      (
        "that took over the relay",
        _state(process: const BridgeProcessRunning(pid: 1), survived: false, status: takenOver),
        elsewhere,
        2,
      ),
    ]) {
      testWidgets("another bridge $name is explained wherever it can be taken over, text x$scale", (tester) async {
        tester.view
          ..devicePixelRatio = 1
          ..physicalSize = const Size(860, 480);
        addTearDown(tester.view.reset);
        final bridge = _Bridge();
        whenListen(bridge, const Stream<BridgeControlState>.empty(), initialState: state);
        await tester.pumpWidget(
          BlocProvider<BridgeControlCubit>.value(
            value: bridge,
            child: MaterialApp(
              theme: buildPregoThemeData(brightness: Brightness.light),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
                child: child ?? const SizedBox.shrink(),
              ),
              home: const Scaffold(body: _Places()),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text(message), findsNWidgets(places));
        expect(find.text("Take over"), findsNWidgets(3));
        for (final paragraph in tester.renderObjectList<RenderParagraph>(find.text(message))) {
          expect(paragraph.didExceedMaxLines, isFalse);
        }
        expect(tester.takeException(), isNull);
      });
    }
  }
}

BridgeControlState _state({
  required BridgeProcessState process,
  required bool survived,
  BridgeControlStatus status = BridgeControlStatus.offline,
}) => BridgeControlState(
  trayAvailability: SystemTrayAvailability.available,
  activity: BridgeControlActivity.idle,
  statusLabel: "Another bridge is running",
  statusDetail: null,
  processState: process,
  desiredState: BridgeProcessDesiredState.on,
  toggleTarget: BridgeProcessDesiredState.off,
  launchAtLoginEnabled: false,
  controlStatus: status,
  updateState: const DesktopUpdateManagedBySystem(),
  otherBridgeSurvived: survived,
  stoppingCommandCount: 0,
);
