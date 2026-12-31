import "dart:async";
import "dart:convert";
import "dart:io";
import "dart:math";

import "package:claude_plugin/claude_plugin.dart";
import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart";
import "package:sesori_plugin_interface/plugin_interface_testing.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:test/test.dart";

import "support/memory_host_json_store.dart";

const String _url = "https://claude.com/cai/oauth/authorize?code=true&client_id=client&state=private-state";

/// The page Claude Code opens itself: it returns to the port it listens on.
String _browserUrl({required int port}) =>
    "https://claude.com/cai/oauth/authorize?code=true&client_id=client"
    "&redirect_uri=http%3A%2F%2Flocalhost%3A$port%2Fcallback&state=private-state";
const String _code = "private-code#private-state";
const String _token = "sk-ant-oat01-Private_Token-value-AA";

void main() {
  group("ClaudePastedCode", () {
    test("accepts one code and state pair", () {
      expect(ClaudePastedCode.tryParse(raw: _code)?.value, _code);
    });

    test("rejects every other shape", () {
      for (final raw in ["", "code", "#state", "code#", "a#b#c", "co de#state", "code#st\tate", "a#${"b" * 511}"]) {
        expect(ClaudePastedCode.tryParse(raw: raw), isNull, reason: raw);
      }
    });
  });

  group("ClaudeLoginOutputParser", () {
    const parser = ClaudeLoginOutputParser();

    test("reads the URL inside an OSC 8 hyperlink", () {
      final outcome = parser.parseLine(line: "If the browser didn't open, visit: \x1B]8;;$_url\x07$_url\x1B]8;;\x07");

      expect(
        outcome,
        isA<ClaudeLoginOutputUrl>().having((url) => url.authorizationUri, "authorizationUri", Uri.parse(_url)),
      );
    });

    test("ignores lines without an HTTPS token", () {
      for (final line in ["Opening browser to sign in…", "Paste code here if prompted > ", "Login successful."]) {
        expect(parser.parseLine(line: line), isA<ClaudeLoginOutputNone>(), reason: line);
      }
    });

    test("reports an oversized or unparsable token by length only", () {
      final oversized = "https://claude.com/${"a" * ClaudeLoginOutputParser.maxUrlLength}";
      for (final token in [oversized, "https://[::1", "https://:443/path"]) {
        expect(
          parser.parseLine(line: "visit: $token"),
          isA<ClaudeLoginOutputInvalidUrl>().having((invalid) => invalid.length, "length", token.length),
        );
      }
    });

    test("redacts escape sequences and URLs from diagnostic lines", () {
      expect(parser.redactLine(line: "\x1B[31mfailed\x1B[0m: see $_url now"), "failed: see <url> now");
    });

    test("reads a setup-token token through escape sequences and redacts it from logs", () {
      expect(parser.parseOAuthToken(line: "\x1B[32m$_token\x1B[0m"), _token);
      expect(parser.parseOAuthToken(line: "Paste code here if prompted > "), isNull);
      expect(parser.parseTokenContinuation(line: "\x1B[1m-value-AA\x1B[0m "), "-value-AA");
      expect(parser.parseTokenContinuation(line: "Store this token securely."), isNull);
      expect(parser.parseTokenContinuation(line: ""), isNull);
      expect(parser.isBlank(line: "\x1B[2G \x1B[K"), isTrue);
      expect(parser.isBlank(line: "\x1B[2G-value-AA"), isFalse);
      expect(parser.redactLine(line: "token: $_token"), "token: <token>");
    });

    test("reads both known token forms and refuses any other without its value", () {
      const newer = "sk-ant-oat02-Made_Up-value";
      const unknown = "sk-ant-oat103-Made_Up-value";
      expect(parser.parseOAuthToken(line: "token: $newer"), newer);
      expect(
        () => parser.parseOAuthToken(line: "token: $unknown"),
        throwsA(
          isA<ClaudeAuthenticationException>().having((error) => "$error", "text", isNot(contains("Made_Up"))),
        ),
      );
      for (final token in [newer, unknown]) {
        expect(parser.redactLine(line: "token: $token."), "token: <token>.");
      }
    });
  });

  group("ClaudeAuthenticationService for an added account", testOn: "mac-os || linux", () {
    test("runs setup-token in a terminal, presses Enter apart from the code, and saves the token", () async {
      final processes = _LoginProcesses();
      final store = MemoryHostJsonStore();
      final operation = _operation(
        processes: processes,
        command: ClaudeLoginCommand.setupToken,
        accountTokens: _accountTokens(authMethod: "oauth_token", store: store),
      );
      final events = <PluginAuthenticationEvent>[];
      final done = operation.events.forEach(events.add);
      final process = await processes.spawnedProcess();
      expect(processes.executables.single, "/usr/bin/script");
      // macOS passes the command as separate arguments, Linux as one `-c` string.
      expect(processes.arguments.single.join(" "), contains("setup-token"));

      process.emitStdout(bytes: utf8.encode("\x1B]8;;$_url\x07$_url\x1B]8;;\x07\r\nPaste code here if prompted > "));
      await _until(condition: () => events.isNotEmpty);
      await operation.submitCode(code: _code);
      expect(process.stdin.text, "$_code\r");

      // A narrow terminal wraps the token. The CLI may keep running after
      // printing it; the sign-in does not wait for it.
      const wrapAt = _token.length - 8;
      process.emitStdout(
        bytes: utf8.encode(
          "\r\nYour OAuth token:\r\n\x1B[1m${_token.substring(0, wrapAt)}\r\n${_token.substring(wrapAt)}\x1B[0m\r\n\r\nStore this token securely.\r\n",
        ),
      );
      await done;

      expect(await ClaudeAccountTokenStorage(store: store).read(accountId: "account-a"), _token);
      expect(events.last, isA<PluginAuthenticationCompleted>());
      expect(processes.gracefulSignals, [process.pid]);
    });

    test("reads the whole token when the terminal ends each row with a carriage return and CRLF", () async {
      final processes = _LoginProcesses();
      final store = MemoryHostJsonStore();
      final operation = _operation(
        processes: processes,
        command: ClaudeLoginCommand.setupToken,
        accountTokens: _accountTokens(authMethod: "oauth_token", store: store),
      );
      final done = operation.events.toList();
      final process = await processes.spawnedProcess();
      process.emitStdout(bytes: utf8.encode("visit: $_url\r\r\n"));
      await _pump();
      await operation.submitCode(code: _code);

      // Claude Code's renderer ends rows with "\r\n" and the terminal turns
      // that "\n" into "\r\n", so a blank line follows every row.
      const wrapAt = _token.length - 8;
      process.emitStdout(
        bytes: utf8.encode(
          "\x1B[2GYour\x1B[7GOAuth\x1B[13Gtoken:\r\r\n"
          "\x1B[2G${_token.substring(0, wrapAt)}\r\r\n"
          "\x1B[2G${_token.substring(wrapAt)}\r\r\n\r\r\n"
          "\x1B[2GStore\x1B[8Gthis\x1B[13Gtoken\x1B[19Gsecurely.\r\r\n",
        ),
      );

      expect((await done).last, isA<PluginAuthenticationCompleted>());
      expect(await ClaudeAccountTokenStorage(store: store).read(accountId: "account-a"), _token);
    });

    test("fails with the reason when another credential would win, and logs no token", () async {
      final processes = _LoginProcesses();
      final operation = _operation(
        processes: processes,
        command: ClaudeLoginCommand.setupToken,
        accountTokens: _accountTokens(authMethod: "api_key", store: MemoryHostJsonStore()),
      );
      late List<PluginAuthenticationEvent> events;
      final logs = await _logsOf(
        body: () async {
          final done = operation.events.toList();
          final process = await processes.spawnedProcess();
          process.emitStdout(bytes: utf8.encode("visit: $_url\n"));
          await _pump();
          await operation.submitCode(code: _code);
          process.emitStdout(bytes: utf8.encode("$_token\nStore this token securely.\n"));
          events = await done;
        },
      );

      expect(events.last, isA<PluginAuthenticationAccountOverridden>());
      expect(logs, isNot(contains("sk-ant-")));
    });

    test("saves a token of the newer form", () async {
      const newer = "sk-ant-oat02-Made_Up-value";
      final store = MemoryHostJsonStore();
      expect(await _signInPrinting(token: newer, store: store), isA<PluginAuthenticationCompleted>());
      expect(await ClaudeAccountTokenStorage(store: store).read(accountId: "account-a"), newer);
    });

    test("fails at once on a token of an unknown form, saves nothing and logs no value", () async {
      final store = MemoryHostJsonStore();
      final logs = await _logsOf(
        body: () async => expect(
          await _signInPrinting(token: "sk-ant-oat03-Made_Up-value", store: store),
          isA<PluginAuthenticationFailed>(),
        ),
      );
      expect(store.files, isEmpty);
      expect(logs, contains("a sign-in token of a form this Sesori version does not know"));
      expect(logs, isNot(contains("Made_Up")));
    });

    test("fails when the CLI exits before printing a token", () async {
      final processes = _LoginProcesses();
      final store = MemoryHostJsonStore();
      final operation = _operation(
        processes: processes,
        command: ClaudeLoginCommand.setupToken,
        accountTokens: _accountTokens(authMethod: "oauth_token", store: store),
      );
      final done = operation.events.toList();
      final process = await processes.spawnedProcess();
      process.emitStdout(bytes: utf8.encode("visit: $_url\n"));
      await _pump();
      process.exit(code: 0);

      expect((await done).last, isA<PluginAuthenticationFailed>());
      expect(store.files, isEmpty);
    });
  });

  group("ClaudeBrowserChallenge", () {
    final challenge = ClaudeBrowserChallenge.tryParse(value: _browserUrl(port: 50123));

    test("reads the page and the local address its return goes to", () {
      expect(challenge?.authorizationUri, Uri.parse(_browserUrl(port: 50123)));
      expect(challenge?.callbackUri, Uri.parse("http://localhost:50123/callback"));
      expect("$challenge", isNot(contains("private-state")));
    });

    test("refuses a page that does not return to this computer", () {
      final page = _browserUrl(port: 50123);
      for (final value in [
        "",
        _url,
        page.replaceFirst("https", "http"),
        page.replaceFirst("localhost", "example.com"),
        page.replaceFirst("%3A50123", ""),
        page.replaceFirst("state=private-state", "state="),
        "$page&state=other",
        "$page#fragment",
        "$page&x=${"a" * 16384}",
      ]) {
        expect(
          ClaudeBrowserChallenge.tryParse(value: value),
          isNull,
          reason: value.substring(0, min(value.length, 200)),
        );
      }
    });

    test("accepts only this sign-in's return", () {
      const base = "http://localhost:50123/callback";
      bool accepts(String uri) => challenge?.accepts(uri: Uri.parse(uri)) ?? false;
      expect(accepts("$base?code=c&state=private-state"), isTrue);
      expect(accepts("$base?error=access_denied&state=private-state"), isTrue);
      for (final uri in [
        "$base?code=c&state=other",
        "$base?code=c",
        "$base?code=c&state=private-state&state=private-state",
        "$base?code=c&code=d&state=private-state",
        "$base?state=private-state",
        "$base?code=c&error=e&state=private-state",
        "http://localhost:50124/callback?code=c&state=private-state",
        "http://127.0.0.1:50123/callback?code=c&state=private-state",
        "https://localhost:50123/callback?code=c&state=private-state",
        "http://localhost:50123/other?code=c&state=private-state",
        "http://user@localhost:50123/callback?code=c&state=private-state",
        "$base?code=c&state=private-state#x",
        "callback?code=c&state=private-state",
      ]) {
        expect(accepts(uri), isFalse, reason: uri);
      }
    });
  });

  group("ClaudeAuthenticationService through the browser", testOn: "mac-os || linux", () {
    late Directory directory;
    late HttpServer listener;
    late List<Uri> returns;
    late int answer;

    setUp(() async {
      directory = await Directory.systemTemp.createTemp("claude-sign-in");
      listener = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      returns = [];
      answer = 200;
      listener.listen((request) {
        returns.add(request.requestedUri);
        request.response.statusCode = answer;
        unawaited(request.response.close());
      });
    });
    tearDown(() async {
      await listener.close(force: true);
      await directory.delete(recursive: true);
    });

    Uri returnUri({String state = "private-state"}) => Uri.http(
      "localhost:${listener.port}",
      "/callback",
      {"code": "private-return", "state": state},
    );

    Future<({PluginAuthenticationBrowserOrPastedCodeOperation operation, _LoginProcess process, Future<void> done})>
    begin({
      required _LoginProcesses processes,
      required List<PluginAuthenticationEvent> events,
      required String? address,
      ClaudeLoginCommand command = ClaudeLoginCommand.authLogin,
      ClaudeAccountTokenRepository? accountTokens,
      Duration tokenBudget = const Duration(seconds: 15),
    }) async {
      final operation = _operation(
        processes: processes,
        command: command,
        accountTokens: accountTokens,
        browserApi: ClaudeSignInBrowserApi(executor: _RealExecutor(), directory: directory.path),
        browserBudget: address == null ? const Duration(milliseconds: 100) : const Duration(seconds: 20),
        tokenBudget: tokenBudget,
      );
      final done = operation.events.forEach(events.add);
      await _eventually(condition: () => processes.spawned.isNotEmpty);
      final environment = processes.environments.single;
      if (address != null) {
        // As Claude Code opens the browser: one program, the address its only argument.
        final opened = await Process.run(environment["BROWSER"] ?? "", [address], environment: environment);
        expect(opened.exitCode, 0, reason: "${opened.stderr}");
      }
      final process = processes.spawned.single;
      process.emitStdout(bytes: utf8.encode("visit: $_url\n"));
      await _eventually(condition: () => events.isNotEmpty);
      return (operation: operation, process: process, done: done);
    }

    test("hands the page's return to Claude Code and logs neither", () async {
      final events = <PluginAuthenticationEvent>[];
      final logs = await _logsOf(
        body: () async {
          final login = await begin(
            processes: _LoginProcesses(),
            events: events,
            address: _browserUrl(port: listener.port),
          );
          expect(
            events.single,
            isA<PluginAuthenticationBrowserChallenge>()
                .having((it) => it.authorizationUri, "page", Uri.parse(_browserUrl(port: listener.port)))
                .having((it) => it.expectedCallbackUri, "return", Uri.http("localhost:${listener.port}", "/callback")),
          );

          await login.operation.submitRedirect(redirectUri: returnUri());
          login.process.emitStderr(text: "refused private-return for private-state\n");
          login.process.exit(code: 1);
          await login.done;
        },
      );

      expect(returns, [returnUri()]);
      expect(events.last, isA<PluginAuthenticationFailed>());
      expect(logs, allOf(contains("refused <code> for <code>"), isNot(contains("private-"))));
      // The script holds nothing of the sign-in.
      final kept = directory.listSync().whereType<File>().map((file) => file.readAsStringSync()).join();
      expect(kept, isNot(contains("private-")));
    });

    test("completes when Claude Code exits with success", () async {
      final events = <PluginAuthenticationEvent>[];
      answer = 302;
      final login = await begin(
        processes: _LoginProcesses(),
        events: events,
        address: _browserUrl(port: listener.port),
      );
      await login.operation.submitRedirect(redirectUri: returnUri());
      login.process.exit(code: 0);
      await login.done;

      expect(returns, hasLength(1));
      expect(events.last, isA<PluginAuthenticationCompleted>());
    });

    test("passes on nothing for another sign-in's return", () async {
      final events = <PluginAuthenticationEvent>[];
      final login = await begin(
        processes: _LoginProcesses(),
        events: events,
        address: _browserUrl(port: listener.port),
      );
      await expectLater(
        login.operation.submitRedirect(redirectUri: returnUri(state: "other")),
        throwsA(isA<ClaudeAuthenticationException>().having((it) => "$it", "text", isNot(contains("private-return")))),
      );

      expect(returns, isEmpty);
      login.process.exit(code: 1);
      await login.done;
    });

    test("reports a return Claude Code refuses or never answers, without the return", () async {
      for (final closed in [false, true]) {
        final events = <PluginAuthenticationEvent>[];
        answer = 400;
        final login = await begin(
          processes: _LoginProcesses(),
          events: events,
          address: _browserUrl(port: listener.port),
        );
        final redirectUri = returnUri();
        if (closed) await listener.close(force: true);
        await expectLater(
          login.operation.submitRedirect(redirectUri: redirectUri),
          throwsA(isA<ClaudeAuthenticationException>().having((it) => "$it", "text", isNot(contains("private-")))),
        );
        login.process.exit(code: 1);
        await login.done;
      }
    });

    test("goes on with a code in the same attempt when no usable address comes", () async {
      for (final address in [null, _url]) {
        final processes = _LoginProcesses();
        final events = <PluginAuthenticationEvent>[];
        final login = await begin(processes: processes, events: events, address: address);
        expect(
          events.single,
          isA<PluginAuthenticationPastedCodeChallenge>().having((it) => it.authorizationUri, "page", Uri.parse(_url)),
        );
        await login.operation.submitCode(code: _code);
        expect(login.process.stdin.text, "$_code\n");
        login.process.exit(code: 0);
        await login.done;

        expect(events.last, isA<PluginAuthenticationCompleted>());
        expect(processes.spawned, hasLength(1));
      }
    });

    test("an added account saves the token its return brings", () async {
      final store = MemoryHostJsonStore();
      final events = <PluginAuthenticationEvent>[];
      final login = await begin(
        processes: _LoginProcesses(),
        events: events,
        address: _browserUrl(port: listener.port),
        command: ClaudeLoginCommand.setupToken,
        accountTokens: _accountTokens(authMethod: "oauth_token", store: store),
      );
      final submitted = login.operation.submitRedirect(redirectUri: returnUri());
      await _eventually(condition: () => returns.isNotEmpty);
      login.process.emitStdout(bytes: utf8.encode("$_token\n\nStore this token securely.\n"));
      await submitted;
      await login.done;

      expect(events.last, isA<PluginAuthenticationCompleted>());
      expect(await ClaudeAccountTokenStorage(store: store).read(accountId: "account-a"), _token);
    });

    test("an added account's refused return is reported although Claude Code keeps running", () async {
      final processes = _LoginProcesses();
      final events = <PluginAuthenticationEvent>[];
      final login = await begin(
        processes: processes,
        events: events,
        address: _browserUrl(port: listener.port),
        command: ClaudeLoginCommand.setupToken,
        accountTokens: _accountTokens(authMethod: "oauth_token", store: MemoryHostJsonStore()),
        tokenBudget: const Duration(milliseconds: 100),
      );
      await expectLater(
        login.operation.submitRedirect(redirectUri: returnUri()),
        throwsA(isA<ClaudeAuthenticationException>()),
      );
      login.process.exit(code: 1);
      await login.done;
    });

    test("takes an address only with this sign-in's key", () async {
      final browser = await ClaudeSignInBrowserApi(executor: _RealExecutor(), directory: directory.path).open();
      Future<void> open({required String key, required String address}) => Process.run(
        browser.environment["BROWSER"] ?? "",
        [address],
        environment: {...browser.environment, "SESORI_SIGN_IN_KEY": key},
      );
      await open(key: "guessed", address: "https://example.com/other");
      await open(key: browser.environment["SESORI_SIGN_IN_KEY"] ?? "", address: "https://example.com/right");

      expect(await browser.address, "https://example.com/right");
      await browser.close();
    });
  });

  group("ClaudeAuthenticationService", () {
    test("publishes the URL from fragmented output, writes the code, and completes on exit 0", () async {
      final processes = _LoginProcesses();
      final operation = _operation(processes: processes);
      final events = <PluginAuthenticationEvent>[];
      final done = operation.events.forEach(events.add);
      final process = await processes.spawnedProcess();

      final output = utf8.encode(
        "Opening browser to sign in…\n"
        "If the browser didn't open, visit: \x1B]8;;$_url\x07$_url\x1B]8;;\x07\n"
        "Paste code here if prompted > ",
      );
      // Splits inside the ellipsis and inside the URL.
      process.emitStdout(bytes: output.sublist(0, 27));
      process.emitStdout(bytes: output.sublist(27, 80));
      process.emitStdout(bytes: output.sublist(80));
      await _until(condition: () => events.isNotEmpty);

      expect(
        events.single,
        isA<PluginAuthenticationPastedCodeChallenge>().having(
          (challenge) => challenge.authorizationUri,
          "authorizationUri",
          Uri.parse(_url),
        ),
      );

      await operation.submitCode(code: _code);
      expect(process.stdin.text, "$_code\n");
      process.exit(code: 0);
      await done;

      expect(events.last, isA<PluginAuthenticationCompleted>());
      expect(processes.gracefulSignals, isEmpty);
    });

    test("fails when the CLI exits before printing a URL", () async {
      final logs = await _logsOf(
        body: () async {
          final processes = _LoginProcesses();
          final done = _operation(processes: processes).events.toList();
          final process = await processes.spawnedProcess();

          process.emitStderr(text: "Error: login is disabled by policy, see $_url\n");
          await _pump();
          process.exit(code: 1);

          expect(await done, [isA<PluginAuthenticationFailed>()]);
        },
      );

      expect(logs, contains("exited with code 1 before printing a sign-in URL"));
      expect(logs, contains("Error: login is disabled by policy, see <url>"));
      expect(logs, isNot(contains("claude.com")));
    });

    test("fails at once on an unusable URL token and stops the CLI", () async {
      final processes = _LoginProcesses();
      final done = _operation(processes: processes).events.toList();
      final process = await processes.spawnedProcess();

      process.emitStdout(bytes: utf8.encode("visit: https://[::1\n"));

      expect(await done, [isA<PluginAuthenticationFailed>()]);
      expect(processes.gracefulSignals, [process.pid]);
    });

    test("stops the CLI when no URL appears within the URL budget", () async {
      final processes = _LoginProcesses();
      final done = _operation(processes: processes, urlBudget: const Duration(milliseconds: 20)).events.toList();
      final process = await processes.spawnedProcess();

      expect(await done, [isA<PluginAuthenticationFailed>()]);
      expect(processes.gracefulSignals, [process.pid]);
    });

    test("stops the CLI when the overall budget ends after the challenge", () async {
      final processes = _LoginProcesses();
      final done = _operation(processes: processes, overallBudget: const Duration(milliseconds: 200)).events.toList();
      final process = await processes.spawnedProcess();

      process.emitStdout(bytes: utf8.encode("visit: $_url\n"));

      expect(await done, [isA<PluginAuthenticationPastedCodeChallenge>(), isA<PluginAuthenticationFailed>()]);
      expect(processes.gracefulSignals, [process.pid]);
    });

    test("does not signal a CLI that exited while a descendant holds its pipes", () async {
      final processes = _LoginProcesses();
      final events = <PluginAuthenticationEvent>[];
      final done = _operation(
        processes: processes,
        overallBudget: const Duration(milliseconds: 200),
      ).events.forEach(events.add);
      final process = await processes.spawnedProcess();
      process.emitStdout(bytes: utf8.encode("visit: $_url\n"));
      await _until(condition: () => events.isNotEmpty);

      process.reportExit(code: 0);
      await done;

      expect(events.last, isA<PluginAuthenticationFailed>());
      expect(processes.gracefulSignals, isEmpty);
      expect(process.hasListeners, isFalse);
    });

    test("fails on a non-zero exit after the code and logs the redacted stderr written as it exits", () async {
      final logs = await _logsOf(
        body: () async {
          final processes = _LoginProcesses();
          final operation = _operation(processes: processes);
          final events = <PluginAuthenticationEvent>[];
          final done = operation.events.forEach(events.add);
          final process = await processes.spawnedProcess();
          process.emitStdout(bytes: utf8.encode("visit: $_url\n"));
          await _until(condition: () => events.isNotEmpty);

          await operation.submitCode(code: _code);
          // The exit is reported before its last stderr line arrives.
          process.reportExit(code: 1);
          await _pump();
          process.emitStderr(text: "OAuth error: invalid_grant, retry at $_url\nread $_code\n");
          process.exit(code: 1);
          await done;

          expect(events.last, isA<PluginAuthenticationFailed>());
        },
      );

      expect(logs, contains("exited with code 1"));
      expect(logs, contains("OAuth error: invalid_grant, retry at <url>"));
      expect(logs, contains("read <code>#<code>"));
      expect(logs, isNot(contains("private-state")));
      expect(logs, isNot(contains("private-code")));
    });

    test("stops the CLI and cancels when aborted while waiting for the URL", () async {
      final processes = _LoginProcesses();
      final abort = StartAbortController();
      final done = _operation(processes: processes, aborted: abort.signal).events.toList();
      final process = await processes.spawnedProcess();

      abort.abort();

      await expectLater(done, throwsA(isA<PluginStartAbortedException>()));
      expect(processes.gracefulSignals, [process.pid]);
      // Signals leave the fake's pipes open, as a descendant holding them would.
      expect(process.hasListeners, isFalse);
    });

    test("stops the CLI and cancels when aborted during code submission", () async {
      final processes = _LoginProcesses();
      final abort = StartAbortController();
      final operation = _operation(processes: processes, aborted: abort.signal);
      final events = <PluginAuthenticationEvent>[];
      final done = operation.events.forEach(events.add);
      final process = await processes.spawnedProcess();
      process.emitStdout(bytes: utf8.encode("visit: $_url\n"));
      await _until(condition: () => events.isNotEmpty);
      final flush = Completer<void>();
      process.stdin.flushGate = flush.future;

      final submission = operation.submitCode(code: _code);
      abort.abort();

      await expectLater(done, throwsA(isA<PluginStartAbortedException>()));
      expect(processes.gracefulSignals, [process.pid]);
      flush.complete();
      await submission;
    });

    test("stops the CLI and fails the operation for a code of the wrong shape", () async {
      final logs = await _logsOf(
        body: () async {
          // The outcome must not depend on how the stopped CLI exits.
          final processes = _LoginProcesses()..gracefulExitCode = 0;
          final operation = _operation(processes: processes);
          final events = <PluginAuthenticationEvent>[];
          final done = operation.events.forEach(events.add);
          final process = await processes.spawnedProcess();
          process.emitStdout(bytes: utf8.encode("visit: $_url\n"));
          await _until(condition: () => events.isNotEmpty);

          await operation.submitCode(code: "private-code-without-state");
          await done;

          expect(events.last, isA<PluginAuthenticationFailed>());
          expect(processes.gracefulSignals, [process.pid]);
          expect(process.stdin.text, isEmpty);
        },
      );

      expect(logs, contains("not a code#state pair"));
      expect(logs, isNot(contains("private-code")));
    });

    test("forces a CLI that ignores the graceful stop", () async {
      final processes = _LoginProcesses()..gracefulExitCode = null;
      final done = _operation(
        processes: processes,
        urlBudget: const Duration(milliseconds: 20),
        killGrace: const Duration(milliseconds: 20),
      ).events.toList();
      final process = await processes.spawnedProcess();

      expect(await done, [isA<PluginAuthenticationFailed>()]);
      expect(processes.gracefulSignals, [process.pid]);
      expect(processes.forceSignals, [process.pid]);
    });

    test("fails when the CLI cannot be spawned", () async {
      final processes = _LoginProcesses()..spawnError = const ProcessException("claude", [], "missing", 2);

      expect(await _operation(processes: processes).events.toList(), [isA<PluginAuthenticationFailed>()]);
    });
  });
}

ClaudeAccountTokenRepository _accountTokens({required String authMethod, required HostJsonStore store}) =>
    ClaudeAccountTokenRepository(
      accountId: "account-a",
      statusApi: ClaudeAuthStatusApi(
        executor: _StatusExecutor(stdout: '{"loggedIn":true,"authMethod":"$authMethod"}'),
        binaryPath: "claude",
        environment: const {},
      ),
      storage: ClaudeAccountTokenStorage(store: store),
    );

final class _StatusExecutor({required final String _stdout}) implements CommandExecutor {
  @override
  Future<CommandResult> run({
    required String executable,
    required List<String> arguments,
    required String? workingDirectory,
    required Map<String, String>? environment,
    required Duration? timeout,
  }) async => CommandResult(exitCode: 0, stdout: _stdout, stderr: "");
}

PluginAuthenticationBrowserOrPastedCodeOperation _operation({
  required _LoginProcesses processes,
  ClaudeLoginCommand command = ClaudeLoginCommand.authLogin,
  ClaudeAccountTokenRepository? accountTokens,
  StartAbortSignal? aborted,
  Duration urlBudget = const Duration(seconds: 30),
  Duration overallBudget = const Duration(seconds: 30),
  Duration killGrace = const Duration(seconds: 5),
  ClaudeSignInBrowserApi? browserApi,
  Duration browserBudget = const Duration(seconds: 5),
  Duration tokenBudget = const Duration(seconds: 15),
}) {
  final operation = ClaudeAuthenticationService(
    repository: ClaudeAuthenticationRepository(
      command: command,
      processFactory: HostClaudeProcessFactory(processes: processes, environment: const {"PATH": "/bin"}),
      binaryPath: "claude",
      workingDirectory: "/state",
      environment: ClaudeLoginEnvironment.overrides,
      browserApi: browserApi,
      returnApi: ClaudeSignInReturnApi(),
      killGrace: killGrace,
      browserBudget: browserBudget,
      tokenBudget: tokenBudget,
    ),
    accountTokens: accountTokens,
    aborted: aborted ?? StartAbortSignal.never,
    urlBudget: urlBudget,
    overallBudget: overallBudget,
  ).authenticate();
  if (operation is! PluginAuthenticationBrowserOrPastedCodeOperation) fail("Claude login takes a return or a code");
  return operation;
}

/// The last event of an added account's sign-in whose CLI prints [token] and
/// keeps running.
Future<PluginAuthenticationEvent> _signInPrinting({
  required String token,
  required MemoryHostJsonStore store,
}) async {
  final processes = _LoginProcesses();
  final operation = _operation(
    processes: processes,
    command: ClaudeLoginCommand.setupToken,
    accountTokens: _accountTokens(authMethod: "oauth_token", store: store),
  );
  final done = operation.events.toList();
  final process = await processes.spawnedProcess();
  process.emitStdout(bytes: utf8.encode("visit: $_url\n"));
  await _pump();
  await operation.submitCode(code: _code);
  process.emitStdout(bytes: utf8.encode("Your token:\n$token\n\nStore this token securely.\n"));
  return (await done).last;
}

Future<String> _logsOf({required Future<void> Function() body}) async {
  final logs = BufferingStdout();
  await IOOverrides.runZoned(body, stderr: () => logs);
  return logs.text;
}

/// Waits for something that takes real time, such as a process.
Future<void> _eventually({required bool Function() condition}) async {
  for (var turn = 0; turn < 1000; turn++) {
    if (condition()) return;
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
  fail("condition was not reached");
}

final class _RealExecutor() implements CommandExecutor {
  @override
  Future<CommandResult> run({
    required String executable,
    required List<String> arguments,
    required String? workingDirectory,
    required Map<String, String>? environment,
    required Duration? timeout,
  }) async {
    final result = await Process.run(executable, arguments);
    return CommandResult(exitCode: result.exitCode, stdout: "${result.stdout}", stderr: "${result.stderr}");
  }
}

Future<void> _pump() async {
  for (var turn = 0; turn < 10; turn++) {
    await Future<void>.delayed(Duration.zero);
  }
}

Future<void> _until({required bool Function() condition}) async {
  for (var turn = 0; turn < 100; turn++) {
    if (condition()) return;
    await Future<void>.delayed(Duration.zero);
  }
  fail("condition was not reached");
}

final class _LoginProcesses() implements HostProcessService {
  final List<_LoginProcess> spawned = [];
  final List<String> executables = [];
  final List<List<String>> arguments = [];
  final List<Map<String, String>> environments = [];
  final List<int> gracefulSignals = [];
  final List<int> forceSignals = [];

  /// The exit code a graceful signal reports, or null for a CLI that ignores it.
  int? gracefulExitCode = -15;
  Object? spawnError;

  Future<_LoginProcess> spawnedProcess() async {
    await _until(condition: () => spawned.isNotEmpty);
    return spawned.single;
  }

  @override
  Future<SpawnedProcess> spawn({
    required String executable,
    required List<String> arguments,
    required Map<String, String>? environment,
    required String? workingDirectory,
    required bool runInShell,
    required bool includeParentEnvironment,
    required ProcessLifetime lifetime,
  }) async {
    if (spawnError case final error?) throw error;
    executables.add(executable);
    this.arguments.add(arguments);
    environments.add(environment ?? const {});
    final process = _LoginProcess(pid: 100 + spawned.length);
    spawned.add(process);
    return process;
  }

  @override
  Future<ProcessIdentity?> inspect({required int pid}) async => null;

  @override
  Future<SignalResult> signalGraceful({required int pid}) async {
    gracefulSignals.add(pid);
    if (gracefulExitCode case final code?) _process(pid: pid).reportExit(code: code);
    return _signalResult(pid: pid);
  }

  @override
  Future<SignalResult> signalForce({required int pid}) async {
    forceSignals.add(pid);
    _process(pid: pid).reportExit(code: -9);
    return _signalResult(pid: pid);
  }

  _LoginProcess _process({required int pid}) => spawned.singleWhere((process) => process.pid == pid);

  SignalResult _signalResult({required int pid}) => SignalResult(
    pid: pid,
    requestedSignal: ShutdownSignal.graceful,
    deliveredSignal: ProcessSignal.sigterm,
    wasRequested: true,
    attemptedAt: DateTime.utc(2026, 9, 16),
  );
}

final class _LoginProcess({@override required final int pid}) implements SpawnedProcess {
  final StreamController<List<int>> _stdout = StreamController();
  final StreamController<List<int>> _stderr = StreamController();
  final Completer<int> _exit = Completer();

  @override
  final _StdinSink stdin = _StdinSink();

  @override
  Stream<List<int>> get stdout => _stdout.stream;

  @override
  Stream<List<int>> get stderr => _stderr.stream;

  @override
  Future<int> get exitCode => _exit.future;

  @override
  ProcessIdentity get identity => throw UnimplementedError();

  bool get hasListeners => _stdout.hasListener || _stderr.hasListener;

  void emitStdout({required List<int> bytes}) => _stdout.add(bytes);

  void emitStderr({required String text}) => _stderr.add(utf8.encode(text));

  /// Reports the exit code but leaves both pipes open.
  void reportExit({required int code}) {
    if (!_exit.isCompleted) _exit.complete(code);
  }

  void exit({required int code}) {
    reportExit(code: code);
    unawaited(_stdout.close());
    unawaited(_stderr.close());
  }
}

/// Keeps the raw bytes written to the CLI, so a test sees exactly one line.
final class _StdinSink() implements IOSink {
  final List<int> _bytes = [];
  Future<void>? flushGate;

  String get text => utf8.decode(_bytes);

  @override
  void add(List<int> data) => _bytes.addAll(data);

  @override
  Future<void> flush() => flushGate ?? Future<void>.value();

  @override
  Future<void> get done => Completer<void>().future;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
