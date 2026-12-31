import "dart:async";

import "package:bloc_test/bloc_test.dart";
import "package:flutter_bloc/flutter_bloc.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:mocktail/mocktail.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_app_ui/src/features/settings/widgets/host_update_row.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_dart_core/testing.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/module_prego.dart";

class _MockHostUpdateCubit() extends MockCubit<HostUpdateState> implements HostUpdateCubit {
  this {
    when(() => computer).thenReturn(const OnlyComputer(bridgeId: "bridge"));
  }
}

class _MockComputerSwitcherCubit() extends MockCubit<ComputerSwitcherState> implements ComputerSwitcherCubit;

class _MockBridgeKindCubit() extends MockCubit<BridgeKind?> implements BridgeKindCubit;

HostUpdateState _shown(HostUpdateStatus status, {bool requesting = false}) =>
    HostUpdateState.shown(status: status, requesting: requesting, notRestarted: false);

void main() {
  setUpAll(() => registerFallbackValue(const OnlyComputer(bridgeId: null)));

  late _MockHostUpdateCubit cubit;
  late _MockComputerSwitcherCubit computers;
  late _MockBridgeKindCubit bridgeKind;

  setUp(() {
    cubit = _MockHostUpdateCubit();
    computers = _MockComputerSwitcherCubit();
    bridgeKind = _MockBridgeKindCubit();
    when(() => computers.state).thenReturn(
      ComputerSwitcherState(
        computers: [testBridgeSummary(id: "br_1", name: "Studio Mac")],
        targetId: "br_1",
        localId: null,
        waitingCounts: const {},
      ),
    );
    when(() => bridgeKind.state).thenReturn(BridgeKind.cli);
    when(() => cubit.check()).thenAnswer((_) async => HostUpdateCheckOutcome.started);
    when(() => cubit.restartImpact(computer: any(named: "computer"))).thenAnswer((_) async => null);
  });

  Future<void> pumpRow(
    WidgetTester tester, {
    required HostUpdateState state,
    bool offline = false,
    ValueSetter<String?>? onSelected,
  }) async {
    when(() => cubit.state).thenReturn(state);
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<HostUpdateCubit>.value(value: cubit),
          BlocProvider<ComputerSwitcherCubit>.value(value: computers),
          BlocProvider<BridgeKindCubit>.value(value: bridgeKind),
        ],
        child: MaterialApp(
          theme: buildPregoThemeData(brightness: Brightness.light),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: switch (onSelected) {
              final onSelected? => SelectionArea(
                onSelectionChanged: (content) => onSelected(content?.plainText),
                child: HostUpdateRow(state: state, offline: offline),
              ),
              null => HostUpdateRow(state: state, offline: offline),
            },
          ),
        ),
      ),
    );
  }

  // The visible subtitle; while restarting, invisible copies of the other
  // lines hold the row's height.
  String? shownSubtitle(WidgetTester tester) => tester.widget<Text>(find.byKey(const Key("host_update_subtitle"))).data;

  Future<void> tapRow(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key("host_update_setting")));
    await tester.pumpAndSettle();
  }

  Future<void> expectToast(WidgetTester tester, String text) async {
    expect(find.text(text), findsOneWidget);
    await tester.pump(PregoPopupAlertPresenter.defaultDuration);
    await tester.pumpAndSettle();
  }

  const checks = <String, HostUpdateStatus>{
    "Check for updates": HostUpdateStatus.idle(),
    "Up to date": HostUpdateStatus.upToDate(),
    "Updates come through the system's software updates": HostUpdateStatus.systemManaged(),
    "Installing this update needs a password on that Mac. Choose Check for updates in Sesori there.":
        HostUpdateStatus.needsActionOnComputer(),
    "Couldn't update: no network": HostUpdateStatus.failed(detail: "no network"),
  };
  for (final MapEntry(key: subtitle, value: status) in checks.entries) {
    testWidgets("'$subtitle' checks on a tap", (tester) async {
      await pumpRow(tester, state: _shown(status));

      expect(find.text("Updates"), findsOneWidget);
      expect(find.text(subtitle), findsOneWidget);
      await tapRow(tester);

      verify(() => cubit.check()).called(1);
    });
  }

  const manualSteps = <String, HostUpdateState>{
    "Update the bridge to check from here": HostUpdateState.bridgeTooOld(),
    "Couldn't read the update status": HostUpdateState.shown(
      status: HostUpdateStatus.unknown(),
      requesting: false,
      notRestarted: false,
    ),
    "This is a development build, so it doesn't update itself": HostUpdateState.shown(
      status: HostUpdateStatus.cannotUpdate(reason: HostUpdateBlocker.developmentBuild),
      requesting: false,
      notRestarted: false,
    ),
    "This bridge wasn't set up by the installer, so it can't update itself": HostUpdateState.shown(
      status: HostUpdateStatus.cannotUpdate(reason: HostUpdateBlocker.notManagedInstall),
      requesting: false,
      notRestarted: false,
    ),
    "This bridge runs straight from its npm package, so it can't update itself": HostUpdateState.shown(
      status: HostUpdateStatus.cannotUpdate(reason: HostUpdateBlocker.npmPackagePayload),
      requesting: false,
      notRestarted: false,
    ),
  };
  for (final MapEntry(key: subtitle, value: state) in manualSteps.entries) {
    testWidgets("'$subtitle' opens the manual steps", (tester) async {
      await pumpRow(tester, state: state);

      expect(find.text(subtitle), findsOneWidget);
      await tapRow(tester);

      expect(find.text("Update Sesori Bridge"), findsOneWidget);
      verifyNever(() => cubit.check());
    });
  }

  testWidgets("an unknown blocker reads as an unknown status", (tester) async {
    await pumpRow(tester, state: _shown(const HostUpdateStatus.cannotUpdate(reason: HostUpdateBlocker.unknown)));

    expect(find.text("Couldn't read the update status"), findsOneWidget);
  });

  for (final state in [
    _shown(const HostUpdateStatus.checking()),
    _shown(const HostUpdateStatus.idle(), requesting: true),
  ]) {
    testWidgets("a tap while checking says so ($state)", (tester) async {
      await pumpRow(tester, state: state);

      expect(find.text("Checking and installing…"), findsOneWidget);
      expect(tester.widget<PregoGroupedRow>(find.byKey(const Key("host_update_setting"))).busy, isTrue);
      await tester.tap(find.byKey(const Key("host_update_setting")));
      await tester.pump();

      await expectToast(tester, "Already checking for updates");
      verifyNever(() => cubit.check());
    });
  }

  testWidgets("an installed update opens the restart sheet, never the update steps", (tester) async {
    await pumpRow(tester, state: _shown(const HostUpdateStatus.installed(version: "2.4.0")));

    expect(find.text("Sesori Bridge 2.4.0 installed · Restart the bridge on that computer to finish"), findsOneWidget);
    await tapRow(tester);

    expect(find.text("Restart Sesori Bridge"), findsOneWidget);
    expect(
      find.text(
        "Sesori Bridge 2.4.0 is installed on Studio Mac. It starts the next time the bridge restarts. "
        "Sessions running on that computer stop when it restarts.",
      ),
      findsOneWidget,
    );
    expect(find.text("In the bridge's terminal, press Ctrl+C, then run:"), findsOneWidget);
    expect(find.byKey(const ValueKey("bridge_update_copy_sesori-bridge")), findsOneWidget);
    expect(find.text("Running it as a service (launchd, systemd)? Restart the service instead."), findsOneWidget);
    expect(find.text("Update Sesori Bridge"), findsNothing);
    expect(find.textContaining("sesori-bridge update"), findsNothing);
    verifyNever(() => cubit.check());

    await tester.tap(find.byKey(const Key("bridge_restart_done")));
    await tester.pumpAndSettle();
    expect(find.text("Restart Sesori Bridge"), findsNothing);
  });

  testWidgets("offline, a tap says the computer is offline", (tester) async {
    await pumpRow(tester, state: _shown(const HostUpdateStatus.idle()), offline: true);

    await tester.tap(find.byKey(const Key("host_update_setting")));
    await tester.pump();

    await expectToast(tester, "That computer is offline");
    verifyNever(() => cubit.check());
  });

  testWidgets("a failed check request answers with an error toast", (tester) async {
    when(() => cubit.check()).thenAnswer((_) async => HostUpdateCheckOutcome.failed);
    await pumpRow(tester, state: _shown(const HostUpdateStatus.upToDate()));

    await tester.tap(find.byKey(const Key("host_update_setting")));
    await tester.pump();

    await expectToast(tester, "Couldn't reach that computer. Try again.");
  });

  testWidgets("a failed status read retries on a tap", (tester) async {
    when(() => cubit.reload()).thenAnswer((_) async {});
    await pumpRow(tester, state: const HostUpdateState.loadFailed());

    expect(find.text("Couldn't load the update status. Tap to try again."), findsOneWidget);
    await tapRow(tester);

    verify(() => cubit.reload()).called(1);
    verifyNever(() => cubit.check());
  });

  testWidgets("only a failure's detail is selectable", (tester) async {
    bool selectable() => tester.widget<PregoGroupedRow>(find.byKey(const Key("host_update_setting"))).selectableText;

    await pumpRow(tester, state: _shown(const HostUpdateStatus.failed(detail: "no network")));
    expect(selectable(), isTrue);

    await pumpRow(tester, state: _shown(const HostUpdateStatus.upToDate()));
    expect(selectable(), isFalse);
  });

  group("a status that changes the row's height", () {
    const longFailure = HostUpdateStatus.failed(
      detail: "the release archive could not be downloaded because the connection to GitHub was reset twice",
    );

    // The space the row takes in its list: its size animation's when it has one.
    double rowHeight(WidgetTester tester) {
      final row = find.byKey(const Key("host_update_setting"));
      final animated = find.ancestor(of: row, matching: find.byType(AnimatedSize));
      return tester.getSize(animated.evaluate().isEmpty ? row : animated).height;
    }

    Future<void> narrow(WidgetTester tester) async {
      tester.view.physicalSize = const Size(320 * 3, 800 * 3);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
    }

    testWidgets("grows the row through the selection change instead of jumping", (tester) async {
      await narrow(tester);
      await pumpRow(tester, state: _shown(const HostUpdateStatus.checking()));
      final start = rowHeight(tester);

      await pumpRow(tester, state: _shown(longFailure));
      await tester.pump(const Duration(milliseconds: 100));
      final middle = rowHeight(tester);
      await tester.pumpAndSettle();
      final end = rowHeight(tester);

      expect(end, greaterThan(start));
      expect(middle, greaterThan(start));
      expect(middle, lessThan(end));
    });

    testWidgets("with reduced motion, changes at once without a layout error", (tester) async {
      await narrow(tester);
      tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(reduceMotion: true);
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      await pumpRow(tester, state: _shown(const HostUpdateStatus.checking()));

      await pumpRow(tester, state: _shown(const HostUpdateStatus.installed(version: "2.4.0")));
      await tester.pump();
      final settledAtOnce = rowHeight(tester);
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(rowHeight(tester), settledAtOnce);
    });
  });

  group("a bridge that systemd restarts", () {
    const restartable = HostUpdateState.shown(
      status: HostUpdateStatus.installed(version: "2.4.0", restartable: true),
      requesting: false,
      notRestarted: false,
    );

    testWidgets("offers the restart only once an update is installed", (tester) async {
      when(() => cubit.restart(computer: any(named: "computer"))).thenAnswer((_) async => HostRestartResult.accepted);
      await pumpRow(tester, state: restartable);

      expect(find.text("Sesori Bridge 2.4.0 installed · Restart to update"), findsOneWidget);
      await tapRow(tester);
      expect(find.textContaining("systemd starts the bridge again on the new version"), findsOneWidget);
      expect(find.text("In the bridge's terminal, press Ctrl+C, then run:"), findsNothing);

      await tester.tap(find.byKey(const Key("restart_question_now")));
      await tester.pumpAndSettle();
      verify(() => cubit.restart(computer: any(named: "computer"))).called(1);
    });

    testWidgets("a restart that loses nothing asks nothing", (tester) async {
      final answer = Completer<RestartImpact?>();
      when(() => cubit.restartImpact(computer: any(named: "computer"))).thenAnswer((_) => answer.future);
      when(() => cubit.restart(computer: any(named: "computer"))).thenAnswer((_) async => HostRestartResult.accepted);
      await pumpRow(tester, state: restartable);
      PregoGroupedRow row() => tester.widget<PregoGroupedRow>(find.byKey(const Key("host_update_setting")));

      await tester.tap(find.byKey(const Key("host_update_setting")));
      await tester.pump();
      expect(row().busy, isTrue);
      expect(row().onTap, isNull);

      answer.complete(
        const RestartImpact(
          commandCount: 0,
          commandNames: [],
          subAgentCount: 0,
          subAgentsResumable: true,
          requestCount: 0,
          secretCount: 0,
          scheduledJobCount: 0,
          scheduledJobNames: [],
          unseenPluginIds: [],
          agentTurnRunning: false,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key("restart_question_cancel")), findsNothing);
      verify(() => cubit.restart(computer: any(named: "computer"))).called(1);
      expect(row().busy, isFalse);
    });

    testWidgets("a restart that never happened says so and can be tried again", (tester) async {
      when(() => cubit.restart(computer: any(named: "computer"))).thenAnswer((_) async => HostRestartResult.accepted);
      await pumpRow(
        tester,
        state: const HostUpdateState.shown(
          status: HostUpdateStatus.installed(version: "2.4.0", restartable: true),
          requesting: false,
          notRestarted: true,
        ),
      );

      expect(shownSubtitle(tester), "The bridge didn't restart. Try again, or restart it on Studio Mac.");
      await tapRow(tester);
      await tester.tap(find.byKey(const Key("restart_question_now")));
      await tester.pumpAndSettle();
      verify(() => cubit.restart(computer: any(named: "computer"))).called(1);
    });

    testWidgets("cancelling never restarts", (tester) async {
      await pumpRow(tester, state: restartable);
      await tapRow(tester);

      await tester.tap(find.byKey(const Key("restart_question_cancel")));
      await tester.pumpAndSettle();
      verifyNever(() => cubit.restart(computer: any(named: "computer")));
    });

    testWidgets("an install without such a unit keeps the manual restart steps", (tester) async {
      await pumpRow(tester, state: _shown(const HostUpdateStatus.installed(version: "2.4.0")));
      await tapRow(tester);

      expect(find.byKey(const Key("restart_question_now")), findsNothing);
      expect(find.text("In the bridge's terminal, press Ctrl+C, then run:"), findsOneWidget);
    });

    for (final (result, toast) in [
      (HostRestartResult.unavailable, "This bridge can't restart from here any more. Restart it on that computer."),
      (HostRestartResult.failed, "Couldn't restart the bridge. Try again."),
    ]) {
      testWidgets("a refused restart says why ($result)", (tester) async {
        when(() => cubit.restart(computer: any(named: "computer"))).thenAnswer((_) async => result);
        await pumpRow(tester, state: restartable);
        await tapRow(tester);

        await tester.tap(find.byKey(const Key("restart_question_now")));
        await tester.pump();
        await tester.pump();

        await expectToast(tester, toast);
      });
    }

    group("restarting", () {
      for (final (stage, subtitle) in [
        (HostRestartStage.stopping, "Restarting Sesori Bridge…"),
        (HostRestartStage.starting, "Starting Sesori Bridge 2.4.0…"),
        (HostRestartStage.reconnecting, "Reconnecting…"),
      ]) {
        testWidgets("names the stage ($stage) and opens nothing", (tester) async {
          await pumpRow(
            tester,
            state: HostUpdateState.restarting(version: "2.4.0", stage: stage, slow: false),
            offline: stage != HostRestartStage.stopping,
          );

          expect(shownSubtitle(tester), subtitle);
          await tapRow(tester);
          expect(find.text("Restart Sesori Bridge"), findsNothing);
          expect(find.text("That computer is offline"), findsNothing);
        });
      }

      testWidgets("a slow restart says it is taking longer, in any stage", (tester) async {
        await pumpRow(
          tester,
          state: const HostUpdateState.restarting(version: "2.4.0", stage: HostRestartStage.starting, slow: true),
          offline: true,
        );

        expect(shownSubtitle(tester), "This is taking longer than usual");
      });

      testWidgets("selecting the row copies only the visible stage", (tester) async {
        String? selected;
        await pumpRow(
          tester,
          state: const HostUpdateState.restarting(
            version: "2.4.0",
            stage: HostRestartStage.reconnecting,
            slow: false,
          ),
          offline: true,
          onSelected: (text) => selected = text,
        );

        tester.state<SelectableRegionState>(find.byType(SelectableRegion)).selectAll(SelectionChangedCause.keyboard);
        await tester.pump();

        expect(selected, contains("Reconnecting…"));
        for (final hidden in [
          "Restarting Sesori Bridge…",
          "Starting Sesori Bridge 2.4.0…",
          "This is taking longer than usual",
          "Updated to 2.4.0",
        ]) {
          expect(selected, isNot(contains(hidden)), reason: hidden);
        }
      });

      testWidgets("screen readers hear only the visible stage", (tester) async {
        final semantics = tester.ensureSemantics();
        await pumpRow(
          tester,
          state: const HostUpdateState.restarting(
            version: "2.4.0",
            stage: HostRestartStage.reconnecting,
            slow: false,
          ),
          offline: true,
        );

        expect(find.bySemanticsLabel(RegExp("Reconnecting…")), findsOneWidget);
        for (final hidden in [
          "Restarting Sesori Bridge…",
          "Starting Sesori Bridge 2.4.0…",
          "This is taking longer than usual",
          "Updated to 2.4.0",
        ]) {
          expect(find.bySemanticsLabel(RegExp(RegExp.escape(hidden))), findsNothing, reason: hidden);
        }
        semantics.dispose();
      });

      for (final (width, textScale, reduceMotion) in [(393.0, 1.8, false), (360.0, 1.6, true)]) {
        testWidgets("the rows below stay put through every stage ($width wide, ${textScale}x text)", (tester) async {
          Future<double> below(HostUpdateState state) async {
            when(() => cubit.state).thenReturn(state);
            await tester.pumpWidget(
              MultiBlocProvider(
                providers: [
                  BlocProvider<HostUpdateCubit>.value(value: cubit),
                  BlocProvider<ComputerSwitcherCubit>.value(value: computers),
                  BlocProvider<BridgeKindCubit>.value(value: bridgeKind),
                ],
                child: MaterialApp(
                  theme: buildPregoThemeData(brightness: Brightness.light),
                  localizationsDelegates: AppLocalizations.localizationsDelegates,
                  supportedLocales: AppLocalizations.supportedLocales,
                  builder: (context, child) => MediaQuery(
                    data: MediaQuery.of(
                      context,
                    ).copyWith(textScaler: TextScaler.linear(textScale), disableAnimations: reduceMotion),
                    child: child ?? const SizedBox.shrink(),
                  ),
                  home: Scaffold(
                    body: Align(
                      alignment: AlignmentDirectional.topStart,
                      child: SizedBox(
                        width: width,
                        child: Column(
                          children: [
                            HostUpdateRow(state: state, offline: false),
                            const SizedBox(key: Key("below"), height: 1),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
            await tester.pumpAndSettle();
            return tester.getTopLeft(find.byKey(const Key("below"))).dy;
          }

          final start = await below(
            const HostUpdateState.restarting(version: "2.4.0", stage: HostRestartStage.stopping, slow: false),
          );
          for (final state in [
            const HostUpdateState.restarting(version: "2.4.0", stage: HostRestartStage.stopping, slow: true),
            const HostUpdateState.restarting(version: "2.4.0", stage: HostRestartStage.starting, slow: false),
            const HostUpdateState.restarting(version: "2.4.0", stage: HostRestartStage.starting, slow: true),
            const HostUpdateState.restarting(version: "2.4.0", stage: HostRestartStage.reconnecting, slow: false),
            const HostUpdateState.updated(version: "2.4.0"),
          ]) {
            expect(await below(state), start, reason: "$state");
          }
        });
      }

      testWidgets("says the bridge is updated once it is back on the new version", (tester) async {
        await pumpRow(tester, state: const HostUpdateState.updated(version: "2.4.0"));

        expect(shownSubtitle(tester), "Updated to 2.4.0");
        expect(
          tester.widget<PregoGroupedRow>(find.byKey(const Key("host_update_setting"))).icon,
          TablerRegular.circle_check,
        );
      });
    });
  });
}
