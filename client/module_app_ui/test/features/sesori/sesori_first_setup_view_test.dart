import "package:flutter/rendering.dart";
import "package:flutter/services.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:mocktail/mocktail.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_app_ui/src/features/sesori/sesori_suggested_tool.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/module_prego.dart";

import "first_setup_driver.dart";

Finder _key(String key) => find.byKey(Key(key));

final _signIn = _key("sesori-first-setup-sign-in");
final _codeField = find.descendant(of: _key("sesori-first-setup-code-input"), matching: find.byType(EditableText));
final _paste = _key("sesori-first-setup-paste-code");
final _submit = _key("sesori-first-setup-submit-code");
final _openPage = _key("sesori-first-setup-open-page");
final _cancel = _key("sesori-first-setup-cancel-sign-in");

const _codeRefused = "That code was wrong or has expired. Open the page again for a new one.";
const _install = PluginLifecycleCommandRequest.install();
const _enable = PluginLifecycleCommandRequest.enable();

void main() {
  setUpAll(() => registerFallbackValue(const OnlyComputer(bridgeId: null)));

  late FirstSetupDriver driver;

  setUp(() => driver = FirstSetupDriver());

  void phone(WidgetTester tester, {Size size = const Size(393, 852)}) {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  Future<void> show(WidgetTester tester) async {
    phone(tester);
    driver.open();
    await tester.pumpWidget(driver.view());
    await pumpSetup(tester);
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.tap(finder);
    await pumpSetup(tester);
  }

  /// Claude Code installed, its sign-in page open.
  Future<void> showClaudeSignIn(WidgetTester tester) async {
    driver.report(state: PluginSetupState.authenticationRequired);
    await show(tester);
    driver.setup.open(pluginId: claudeId, installsByHand: true);
    await pumpSetup(tester);
    await tap(tester, _signIn);
  }

  testWidgets("a new user installs, signs in and starts without leaving the page", (tester) async {
    await show(tester);
    await tap(tester, _key("sesori-first-run-set-up-best"));
    expect(find.text("Claude Code or Codex?"), findsOneWidget);
    expect(find.textContaining("Runs Anthropic's official installer on Studio Mac."), findsOneWidget);

    await tap(tester, _key("sesori-first-run-pick-codex"));
    expect(find.text("Install Codex"), findsOneWidget);
    expect(find.textContaining("Installs OpenAI's official release on Studio Mac."), findsOneWidget);
    await tap(tester, _key("sesori-first-run-pick-claude"));
    await tap(tester, _key("sesori-first-setup-pick"));
    expect(find.text("I'm installing Claude Code on Studio Mac."), findsOneWidget);
    verify(
      () => driver.service.command(
        pluginId: claudeId,
        request: _install,
        computer: any(named: "computer"),
      ),
    ).called(1);

    driver.installs.add(const {});
    driver.report(state: PluginSetupState.authenticationRequired);
    await tester.pumpWidget(driver.view());
    await pumpSetup(tester);
    expect(find.text("Claude Code is installed on Studio Mac."), findsOneWidget);

    await tap(tester, _signIn);
    expect(find.text("Sign in on Anthropic's page."), findsOneWidget);
    driver
      ..endSignIn(pluginId: claudeId, progress: const PluginAuthenticationProgress.completed())
      ..report(state: PluginSetupState.ready);
    await tester.pumpWidget(driver.view());
    await pumpSetup(tester);
    expect(find.text("Claude Code is ready on Studio Mac."), findsOneWidget);

    // Its first chat opens by itself, once.
    await tester.pump(SesoriFirstSetupView.readyHold);
    expect(driver.uses, [claudeId]);
    driver.report(state: PluginSetupState.ready);
    await tester.pumpWidget(driver.view(firstRunSetup: const SesoriFirstRunSetup.settingUp(pluginId: claudeId)));
    await tester.pump(SesoriFirstSetupView.readyHold * 3);
    expect(driver.uses, [claudeId]);
    expect(driver.settingsPages, isEmpty);

    // A start that failed goes back to the first run, which says so.
    await tester.pumpWidget(driver.view(firstRunSetup: const SesoriFirstRunSetup.failed(pluginId: claudeId)));
    await pumpSetup(tester);
    expect(find.byType(SesoriFirstRunView), findsOneWidget);
  });

  testWidgets("a running install shows again after the page was opened anew", (tester) async {
    await show(tester);
    driver.setup.open(pluginId: claudeId, installsByHand: true);
    await pumpSetup(tester);

    await tester.pumpWidget(const SizedBox());
    await show(tester);

    expect(find.text("I'm installing Claude Code on Studio Mac."), findsOneWidget);
    verify(
      () => driver.service.command(
        pluginId: claudeId,
        request: _install,
        computer: any(named: "computer"),
      ),
    ).called(1);
  });

  testWidgets("the pasted code goes to the computer whole", (tester) async {
    await showClaudeSignIn(tester);
    // Sign in opened Anthropic's page.
    verify(() => driver.launcher.launch(pastedCodeChallenge.authorizationUri, mode: any(named: "mode"))).called(1);

    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async => switch (call.method) {
        "Clipboard.getData" => {"text": "$claudeCode\n"},
        "Clipboard.hasStrings" => {"value": true},
        _ => null,
      },
    );
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
    await tester.tap(_codeField);
    await tester.pump();
    await tester.state<EditableTextState>(_codeField).pasteText(SelectionChangedCause.toolbar);
    await tap(tester, _submit);

    verify(() => driver.service.submitAuthenticationCode(pluginId: claudeId, code: claudeCode)).called(1);
    expect(find.text("Finishing sign-in with the bridge…"), findsOneWidget);
  });

  testWidgets("coming back to the app lands on the sign-in, still waiting", (tester) async {
    await showClaudeSignIn(tester);
    clearInteractions(driver.launcher);

    tester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.hidden)
      ..handleAppLifecycleStateChanged(AppLifecycleState.paused);
    // The home shows the lost connection meanwhile, over the same cubits.
    await tester.pumpWidget(driver.view(showing: false));
    tester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.hidden)
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpWidget(driver.view());
    await pumpSetup(tester);

    expect(find.text("Sign in on Anthropic's page."), findsOneWidget);
    expect(find.text("Waiting for your sign-in…"), findsOneWidget);
    expect(_codeField, findsOneWidget);
    // It does not send the user out again.
    verifyNever(() => driver.launcher.launch(any(), mode: any(named: "mode")));
  });

  testWidgets("a wrong code is said under the field, with a new page a tap away", (tester) async {
    await showClaudeSignIn(tester);
    await tester.enterText(_codeField, "wrong#code");
    await tap(tester, _submit);
    driver.endSignIn(
      pluginId: claudeId,
      progress: const PluginAuthenticationProgress.failed(message: "Claude Code login could not be completed."),
    );
    await pumpSetup(tester);

    expect(find.text("Sign in on Anthropic's page."), findsOneWidget);
    expect(find.text(_codeRefused), findsOneWidget);
    expect(tester.getTopLeft(find.text(_codeRefused)).dy, greaterThan(tester.getBottomLeft(_codeField).dy));
    expect(tester.getTopLeft(find.text(_codeRefused)).dy, lessThan(tester.getTopLeft(_openPage).dy));
    // The old sign-in is over, so there is nothing to continue.
    expect(_submit, findsNothing);

    clearInteractions(driver.service);
    await tap(tester, _openPage);
    verify(
      () => driver.service.startAuthentication(
        pluginId: claudeId,
        target: const PluginAuthenticationTarget.computer(),
        computer: any(named: "computer"),
      ),
    ).called(1);
    expect(find.text("Waiting for your sign-in…"), findsOneWidget);
    expect(tester.widget<EditableText>(_codeField).controller.text, isEmpty);
    expect(find.text(_codeRefused), findsNothing);
    expect(_submit, findsOneWidget);
  });

  testWidgets("the keyboard's Done opens the page again once the sign-in ended", (tester) async {
    await showClaudeSignIn(tester);
    driver.endSignIn(
      pluginId: claudeId,
      progress: const PluginAuthenticationProgress.failed(message: "Timed out."),
    );
    await pumpSetup(tester);
    expect(find.text("This sign-in has ended. Open the page again to start over."), findsOneWidget);

    clearInteractions(driver.service);
    await tester.enterText(_codeField, claudeCode);
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await pumpSetup(tester);
    verify(
      () => driver.service.startAuthentication(
        pluginId: claudeId,
        target: const PluginAuthenticationTarget.computer(),
        computer: any(named: "computer"),
      ),
    ).called(1);
  });

  testWidgets("the paste button fills the empty field, and says so when there is nothing to paste", (tester) async {
    String? clipboard = " \n";
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async => call.method == "Clipboard.getData" ? {"text": clipboard} : null,
    );
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
    await showClaudeSignIn(tester);
    expect(find.byTooltip("Paste code"), findsOneWidget);

    await tap(tester, _paste);
    expect(find.text("Nothing to paste. Copy the code on the sign-in page first."), findsOneWidget);
    expect(_paste, findsOneWidget);

    clipboard = "$claudeCode\n";
    await tap(tester, _paste);
    expect(tester.widget<EditableText>(_codeField).controller.text, claudeCode);
    expect(_paste, findsNothing);
    await tester.enterText(_codeField, "");
    await tester.pump();
    expect(_paste, findsOneWidget);
    // Lets the alert run out.
    await tester.pump(const Duration(seconds: 10));
  });

  testWidgets("an empty code says what to paste", (tester) async {
    await showClaudeSignIn(tester);
    when(
      () => driver.service.submitAuthenticationCode(pluginId: claudeId, code: ""),
    ).thenAnswer((_) async => const PluginAuthenticationContinuationResult.invalidInput());
    await tap(tester, _submit);

    expect(find.text("Paste the complete code shown after approval, without spaces."), findsOneWidget);
    expect(_openPage, findsOneWidget);
  });

  for (final (name, progress) in [
    ("cancelled", const PluginAuthenticationProgress.cancelled()),
    ("failed", const PluginAuthenticationProgress.failed(message: "Claude Code login could not be completed.")),
    ("gone after a lost connection", const PluginAuthenticationProgress.unknown()),
  ]) {
    testWidgets("a cancelled sign-in the computer reports as $name is not an error", (tester) async {
      await showClaudeSignIn(tester);
      await tap(tester, _cancel);
      driver.endSignIn(pluginId: claudeId, progress: progress);
      await pumpSetup(tester);

      expect(
        find.text("The sign-in was cancelled, so nothing changed. Sign in whenever you're ready."),
        findsOneWidget,
      );
      expect(_signIn, findsOneWidget);
      expect(find.textContaining("failed"), findsNothing);
      expect(find.textContaining("could not be completed"), findsNothing);
    });
  }

  testWidgets("Continue says so while a cancel is not confirmed", (tester) async {
    await showClaudeSignIn(tester);
    when(() => driver.service.cancelAuthentication(pluginId: claudeId)).thenAnswer(
      (_) async => const PluginAuthenticationCancelResult.failed(failure: PluginAuthenticationFailure.uncertain()),
    );
    await tap(tester, _cancel);
    final uncertain = find.textContaining("Cancellation");
    expect(uncertain, findsOneWidget);

    await tap(tester, _submit);
    expect(uncertain, findsNWidgets(2));
    await tester.pump(const Duration(seconds: 10));
  });

  testWidgets("Codex shows its code, then copies it and opens the page", (tester) async {
    final copied = <Object?>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == "Clipboard.setData") copied.add(call.arguments);
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
    driver.report(state: PluginSetupState.authenticationRequired);
    await show(tester);
    driver.setup.open(pluginId: codexId, installsByHand: true);
    await pumpSetup(tester);
    await tap(tester, _signIn);
    expect(find.text("Enter this code on OpenAI's page."), findsOneWidget);
    expect(find.text(deviceCodeChallenge.userCode), findsOneWidget);
    verifyNever(() => driver.launcher.launch(any(), mode: any(named: "mode")));

    await tap(tester, _openPage);
    expect(copied, [
      {"text": deviceCodeChallenge.userCode},
    ]);
    verify(() => driver.launcher.launch(deviceCodeChallenge.verificationUri, mode: any(named: "mode"))).called(1);
    await tester.pump(const Duration(seconds: 10));
  });

  for (final code in [null, "WXYZ-AB2C"]) {
    testWidgets("a link sign-in opens its page at once; code=$code", (tester) async {
      final link = PluginAuthenticationLinkChallenge(
        authorizationUri: Uri.parse("https://fixture.example/made-up"),
        matchingCode: code,
        showsHost: code != null,
      );
      driver = FirstSetupDriver(capabilities: const {PluginManagementCapability.linkAuthentication})
        ..codexChallenge = link
        ..report(state: PluginSetupState.authenticationRequired);
      await show(tester);
      driver.setup.open(pluginId: codexId, installsByHand: true);
      await pumpSetup(tester);
      await tap(tester, _signIn);
      verify(() => driver.launcher.launch(link.authorizationUri, mode: any(named: "mode"))).called(1);
      expect(find.textContaining("I'll carry on by myself once you're done."), findsOneWidget);
      expect(find.text("Waiting for your sign-in…"), findsOneWidget);
      expect(find.text("Use a code instead"), findsNothing);
      expect(find.text("The page should show this code"), code == null ? findsNothing : findsOneWidget);
      if (code != null) expect(find.text(code), findsOneWidget);
      expect(find.textContaining("The page is on fixture.example."), code == null ? findsNothing : findsOneWidget);

      await tap(tester, _openPage);
      verify(() => driver.launcher.launch(link.authorizationUri, mode: any(named: "mode"))).called(1);
      driver.endSignIn(
        pluginId: codexId,
        progress: const PluginAuthenticationProgress.failed(message: "The sign-in didn't work. Try again."),
      );
      await pumpSetup(tester);
      expect(find.text("The sign-in didn't work. Try again."), findsOneWidget);
      expect(_signIn, findsOneWidget);
    });
  }

  testWidgets("a browser sign-in opens its page again, or goes on with a code", (tester) async {
    when(() => driver.service.retryBrowserAuthentication(pluginId: codexId)).thenAnswer((_) async {});
    when(() => driver.service.useAuthenticationCode(pluginId: codexId)).thenAnswer((_) async {});
    driver
      ..codexChallenge = browserChallenge
      ..report(state: PluginSetupState.authenticationRequired);
    await show(tester);
    driver.setup.open(pluginId: codexId, installsByHand: true);
    await pumpSetup(tester);
    await tap(tester, _signIn);
    driver.browserSignIn(pluginId: codexId, state: const PluginAuthenticationBrowserPageClosed());
    await pumpSetup(tester);
    expect(find.text("The sign-in page closed before you finished."), findsOneWidget);
    expect(find.text("Waiting for your sign-in…"), findsNothing);
    expect(find.text("Installed · needs sign-in"), findsOneWidget);

    await tap(tester, _openPage);
    verify(() => driver.service.retryBrowserAuthentication(pluginId: codexId)).called(1);
    await tap(tester, find.text("Use a code instead"));
    verify(() => driver.service.useAuthenticationCode(pluginId: codexId)).called(1);

    driver.browserSignIn(pluginId: codexId, state: const PluginAuthenticationBrowserSwitchingToCode());
    await pumpSetup(tester);
    expect(find.text("Getting a code…"), findsOneWidget);
    driver.browserSignIn(
      pluginId: codexId,
      state: PluginAuthenticationBrowserReplacedByCode(challenge: deviceCodeChallenge),
    );
    await pumpSetup(tester);
    expect(find.text(deviceCodeChallenge.userCode), findsOneWidget);
  });

  testWidgets("a closed sign-in page fits 320 pt at 2x text", (tester) async {
    phone(tester, size: const Size(320, 852));
    driver
      ..codexChallenge = browserChallenge
      ..report(state: PluginSetupState.authenticationRequired)
      ..open();
    await tester.pumpWidget(driver.view(textScaler: const TextScaler.linear(2)));
    driver.setup.open(pluginId: codexId, installsByHand: true);
    await pumpSetup(tester);
    await Scrollable.ensureVisible(tester.element(_signIn), alignment: 0.5);
    await pumpSetup(tester);
    await tester.tap(_signIn);
    await pumpSetup(tester);
    driver.browserSignIn(pluginId: codexId, state: const PluginAuthenticationBrowserPageClosed());
    await pumpSetup(tester);

    expect(tester.takeException(), isNull);
    for (final text in ["Open the page again", "Use a code instead", "Cancel sign-in"]) {
      await Scrollable.ensureVisible(tester.element(find.text(text)), alignment: 0.5);
      await pumpSetup(tester);
      final area = tester.getRect(find.text(text));
      expect(area.left >= 0 && area.right <= 320, isTrue, reason: "$text $area");
      expect(tester.renderObject<RenderParagraph>(find.text(text)).didExceedMaxLines, isFalse, reason: text);
    }
  });

  testWidgets("a failed install offers a retry, the command and another tool", (tester) async {
    await show(tester);
    driver.setup.open(pluginId: claudeId, installsByHand: true);
    await pumpSetup(tester);
    driver.installs.add(const {claudeId: PluginInstallState.failed()});
    await pumpSetup(tester);

    expect(find.text("Claude Code didn't install on Studio Mac."), findsOneWidget);
    expect(find.text("Try again, or install it yourself."), findsOneWidget);
    expect(find.text("Check Studio Mac's internet connection."), findsOneWidget);
    expect(find.text("curl -fsSL https://claude.ai/install.sh | bash"), findsOneWidget);
    await tap(tester, _key("sesori-first-setup-retry"));
    expect(find.text("I'm installing Claude Code on Studio Mac."), findsOneWidget);

    driver.installs.add(const {claudeId: PluginInstallState.failed()});
    await pumpSetup(tester);
    await tap(tester, _key("sesori-first-setup-pick-another"));
    expect(find.byType(SesoriFirstRunView), findsOneWidget);
  });

  testWidgets("a computer that can't install Claude Code gives the command, with no failure", (tester) async {
    driver = FirstSetupDriver(capabilities: const {PluginManagementCapability.authentication});
    await show(tester);
    await tap(tester, _key("sesori-first-run-set-up-best"));
    expect(find.text("Set up Claude Code"), findsOneWidget);
    await tap(tester, _key("sesori-first-setup-pick"));

    expect(find.text("Install Claude Code on Studio Mac."), findsOneWidget);
    expect(find.text("curl -fsSL https://claude.ai/install.sh | bash"), findsOneWidget);
    expect(find.textContaining("didn't install"), findsNothing);
    expect(_key("sesori-first-setup-retry"), findsNothing);
  });

  testWidgets("a refused install says so without repeating the headline", (tester) async {
    when(
      () => driver.service.command(
        pluginId: claudeId,
        request: _install,
        computer: any(named: "computer"),
      ),
    ).thenAnswer((_) async => PluginManagementMutationResult.failure(error: ApiError.generic()));
    await show(tester);
    driver.setup.open(pluginId: claudeId, installsByHand: true);
    await pumpSetup(tester);

    expect(find.text("Claude Code didn't install on Studio Mac."), findsOneWidget);
    expect(find.text("The request didn't go through. Give it a moment."), findsOneWidget);
  });

  testWidgets("an old Claude Code gets the command that updates it", (tester) async {
    driver.report(state: PluginSetupState.runtimeOutdated);
    await show(tester);
    driver.setup.open(pluginId: claudeId, installsByHand: true);
    await pumpSetup(tester);

    expect(find.text("Update Claude Code on Studio Mac."), findsOneWidget);
    expect(find.text("Needs an update"), findsOneWidget);
    expect(find.text("curl -fsSL https://claude.ai/install.sh | bash"), findsOneWidget);
    expect(find.text("I'll notice when it's updated and carry on."), findsOneWidget);
  });

  testWidgets("a turned-off tool is turned on from its page", (tester) async {
    driver.report(state: PluginSetupState.ready, reason: SesoriHarnessUnavailableReason.turnedOff);
    await show(tester);
    await tap(tester, _key("sesori-first-run-set-up-opencode"));
    expect(find.text("Turned off"), findsOneWidget);

    await tap(tester, find.text("Turn on OpenCode"));
    verify(
      () => driver.service.command(
        pluginId: "opencode",
        request: _enable,
        computer: any(named: "computer"),
      ),
    ).called(1);
    expect(find.text("That didn't help. It still can't start."), findsOneWidget);

    driver.report(state: PluginSetupState.ready);
    await pumpSetup(tester);
    expect(find.text("OpenCode is ready on Studio Mac."), findsOneWidget);
    expect(driver.settingsPages, isEmpty);
    await tester.pump(SesoriFirstSetupView.readyHold);
  });

  testWidgets("a tool that can't start shows what its computer says and tries again", (tester) async {
    driver.report(state: PluginSetupState.unknown, hint: "Run `codex --version` in a terminal.");
    await show(tester);
    driver.setup.open(pluginId: codexId, installsByHand: true);
    await pumpSetup(tester);
    expect(find.text("Codex can't start on Studio Mac yet."), findsOneWidget);
    expect(find.text("Fix this on Studio Mac, then try again."), findsOneWidget);
    expect(find.text("Run codex --version in a terminal.", findRichText: true), findsOneWidget);

    await tap(tester, _key("sesori-first-setup-start"));
    verify(
      () => driver.service.command(
        pluginId: codexId,
        request: _enable,
        computer: any(named: "computer"),
      ),
    ).called(1);
  });

  testWidgets("Set up on the OpenCode card lines up with the text above it", (tester) async {
    for (final mode in PregoInteractionMode.values) {
      phone(tester);
      driver.open();
      await tester.pumpWidget(driver.view(mode: mode));
      await pumpSetup(tester);
      final setUp = find.descendant(of: _key("sesori-first-run-set-up-opencode"), matching: find.text("Set up"));
      final body = find.textContaining("Free models");
      expect(tester.getTopLeft(setUp).dx, tester.getTopLeft(body).dx, reason: mode.name);
    }
  });

  testWidgets("a tool that only its settings can help opens them", (tester) async {
    driver = FirstSetupDriver(capabilities: const {});
    driver.report(state: PluginSetupState.runtimeOutdated);
    await show(tester);
    await tap(tester, _key("sesori-first-run-set-up-opencode"));
    expect(driver.settingsPages, ["opencode"]);
  });

  testWidgets("every page fits a small phone with large text", (tester) async {
    phone(tester, size: const Size(320, 852));
    driver.open();
    Future<void> check() async {
      await tester.pumpWidget(driver.view(textScaler: const TextScaler.linear(2)));
      await pumpSetup(tester);
      expect(tester.takeException(), isNull);
    }

    driver.setup.choose();
    await check();
    driver.setup.open(pluginId: claudeId, installsByHand: true);
    await check();
    driver.installs.add(const {claudeId: PluginInstallState.failed()});
    await check();
    driver.installs.add(const {});
    driver.report(state: PluginSetupState.unknown, hint: "Codex did not answer its setup check. Verify it and retry.");
    await check();
    driver.report(state: PluginSetupState.authenticationRequired);
    await check();
    await tap(tester, _signIn);
    await check();
    tester.view.viewInsets = const FakeViewPadding(bottom: 260);
    await check();
    await tester.ensureVisible(_codeField);
    await tester.pump();
    expect(tester.getBottomLeft(_codeField).dy, lessThanOrEqualTo(568 - 260));
  });

  test("the commands fit the computer", () {
    expect(SesoriSuggestedTool.claudeCode.installCommands(platform: BridgePlatform.macos), [
      "curl -fsSL https://claude.ai/install.sh | bash",
    ]);
    expect(SesoriSuggestedTool.claudeCode.installCommands(platform: BridgePlatform.windows), [
      "irm https://claude.ai/install.ps1 | iex",
    ]);
    expect(SesoriSuggestedTool.codex.installCommands(platform: BridgePlatform.unknown), hasLength(2));
    expect(SesoriSuggestedTool.of(pluginId: "opencode"), isNull);
  });
}
