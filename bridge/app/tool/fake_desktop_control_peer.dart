// Stands in for Sesori Desktop's loopback control channel, so a source bridge
// can run supervised (`--control-url`) in a live test without the desktop app.
//
// It runs only inside an L3 sandbox (`l3-sandbox.sh init` under /private/tmp):
// HOME must be the sandbox HOME, and the data dir and token file must sit
// inside it. It refuses anything else, so it never reads or rotates a real
// token or lets the bridge read a real HOME's settings. From `bridge/app`:
//
//   SB=/private/tmp/<sandbox>   # l3-sandbox.sh init $SB; l3-sandbox.sh check $SB
//   env -i $(l3-sandbox.sh env $SB) GH_TOKEN= PUB_CACHE=$HOME/.pub-cache \
//     dart run tool/fake_desktop_control_peer.dart \
//     --data-dir $SB/home/.local/share/sesori-dev-<slot> \
//     --token-file $SB/home/.local/share/sesori-dev-<slot>/token.json \
//     --check-result ready --ready-version 2.0.1 -- <bridge command and args>
//
// The peer starts the bridge itself with `--data-dir` and `--control-url`
// appended, writes the per-spawn secret to its stdin and forwards its output.
// It answers token requests by refreshing the tokens in `--token-file` (the
// `token.json` a standalone sandbox run left in the same data dir, for a dev
// slot account) and writes the rotated pair back. That standalone run also
// registered the bridge's identity key, which Desktop would do. It pushes
// `update_availability(null)` on connect, and answers `check_for_updates` with
// `--check-result`. For `ready` it first pushes `update_availability` with
// `--ready-version`, as Desktop does. Every control message it receives,
// except status and token traffic, is printed as `PEER <- <json>`.
import "dart:async";
import "dart:convert";
import "dart:io";
import "dart:math";

import "package:args/args.dart";
import "package:path/path.dart" as p;
import "package:sesori_shared/sesori_shared.dart";

Future<void> main(List<String> arguments) async {
  final parser = ArgParser()
    ..addOption("data-dir", mandatory: true, help: "The bridge's data dir, inside the sandbox HOME")
    ..addOption("token-file", mandatory: true, help: "token.json in --data-dir holding the tokens to refresh")
    ..addOption(
      "check-result",
      mandatory: true,
      allowed: DesktopUpdateCheckResult.values.map((result) => result.name),
      help: "How a client-started update check ends",
    )
    ..addOption("ready-version", defaultsTo: "2.0.1", help: "The Desktop version offered for a ready result");
  final ArgResults options;
  try {
    options = parser.parse(arguments);
  } on FormatException catch (error) {
    stderr.writeln("${error.message}\n${parser.usage}");
    exit(64);
  }
  final bridgeCommand = options.rest;
  if (bridgeCommand.isEmpty) {
    stderr.writeln("Pass the bridge command after `--`.\n${parser.usage}");
    exit(64);
  }
  final sandboxHome = _sandboxHome();
  if (sandboxHome == null) {
    stderr.writeln(
      r"HOME must be an l3-sandbox.sh HOME under /private/tmp. Run this under `env -i $(l3-sandbox.sh env …)`.",
    );
    exit(77);
  }
  final dataDirOption = options.option("data-dir") ?? "";
  final tokenOption = options.option("token-file") ?? "";
  if (!Directory(dataDirOption).existsSync() || !File(tokenOption).existsSync()) {
    stderr.writeln("--data-dir and --token-file must exist; log the slot account in first.");
    exit(66);
  }
  final dataDir = _resolve(dataDirOption);
  final tokenPath = _resolve(tokenOption);
  if (!p.isWithin(sandboxHome, dataDir) || !p.isWithin(dataDir, tokenPath)) {
    stderr.writeln("--data-dir must be inside the sandbox HOME ($sandboxHome), and --token-file inside --data-dir.");
    exit(77);
  }
  final tokenFile = File(tokenPath);
  // One refresh at a time: the server rotates the refresh token.
  Future<String?> lastRefresh = Future.value(null);
  final checkResult = DesktopUpdateCheckResult.values.byName(options.option("check-result") ?? "");
  final readyVersion = DesktopUpdateVersion(version: options.option("ready-version") ?? "", internalBuildNumber: null);

  final random = Random.secure();
  final secret = base64Url.encode(List<int>.generate(32, (_) => random.nextInt(256)));
  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
  server.listen((request) async {
    if (request.headers.value(HttpHeaders.authorizationHeader) != "Bearer $secret" ||
        !WebSocketTransformer.isUpgradeRequest(request)) {
      request.response.statusCode = HttpStatus.unauthorized;
      await request.response.close();
      return;
    }
    final socket = await WebSocketTransformer.upgrade(request);
    void send(ControlMessage message) {
      if (message is! ControlTokenResponse) stdout.writeln("PEER -> ${jsonEncode(message.toJson())}");
      socket.add(jsonEncode(message.toJson()));
    }

    send(const ControlMessage.updateAvailability(ready: null));
    socket.listen((dynamic data) {
      if (data is! String) return;
      final message = ControlMessage.fromJson(jsonDecodeMap(data));
      if (message is! ControlStatus && message is! ControlTokenRequest) stdout.writeln("PEER <- $data");
      switch (message) {
        case ControlTokenRequest(:final id):
          lastRefresh = lastRefresh.then((_) => _refreshTokens(tokenFile: tokenFile));
          unawaited(
            lastRefresh.then((accessToken) => send(ControlMessage.tokenResponse(id: id, accessToken: accessToken))),
          );
        case ControlPromptRequest(:final id):
          send(ControlMessage.promptResponse(id: id, accepted: true));
        case ControlCheckForUpdates():
          if (checkResult == DesktopUpdateCheckResult.ready) {
            send(ControlMessage.updateAvailability(ready: readyVersion));
          }
          send(ControlMessage.updateCheckFinished(result: checkResult));
        case ControlStatus() ||
            ControlRegistered() ||
            ControlRestartToUpdate() ||
            ControlRestartImpactRequest() ||
            ControlRestartImpactResponse() ||
            ControlRestartWhenIdle() ||
            ControlCancelScheduledRestart() ||
            ControlUpdateOffer() ||
            ControlTokenResponse() ||
            ControlTokenRetryLater() ||
            ControlPromptResponse() ||
            ControlShutdown() ||
            ControlUnregisterAndExit() ||
            ControlUpdateAvailability() ||
            ControlUpdateCheckFinished():
          break;
      }
    });
  });

  final bridge = await Process.start(bridgeCommand.first, [
    ...bridgeCommand.skip(1),
    "--data-dir",
    dataDir,
    "--control-url",
    "ws://127.0.0.1:${server.port}",
  ]);
  // Line by line, so the peer's own `PEER` lines can share stdout.
  bridge.stdout.transform(utf8.decoder).transform(const LineSplitter()).listen(stdout.writeln);
  bridge.stderr.transform(utf8.decoder).transform(const LineSplitter()).listen(stderr.writeln);
  bridge.stdin.writeln(secret);
  await bridge.stdin.flush();
  for (final signal in [ProcessSignal.sigint, ProcessSignal.sigterm]) {
    signal.watch().listen((_) => bridge.kill(signal));
  }
  final code = await bridge.exitCode;
  await server.close(force: true);
  exit(code);
}

/// Refreshes the token pair in [tokenFile] against the production auth server
/// (the slot accounts live there), writes the rotated pair back and returns the
/// new access token, or null when the refresh fails.
Future<String?> _refreshTokens({required File tokenFile}) async {
  final stored = jsonDecodeMap(tokenFile.readAsStringSync());
  final client = HttpClient();
  try {
    final request = await client.postUrl(Uri.parse("https://api.sesori.com/auth/refresh"));
    request.headers.contentType = ContentType.json;
    request.write(jsonEncode({"refreshToken": stored["refreshToken"]}));
    final response = await request.close();
    final body = await response.transform(utf8.decoder).join();
    if (response.statusCode != HttpStatus.ok) {
      stderr.writeln("PEER token refresh failed with HTTP ${response.statusCode}");
      return null;
    }
    final refreshed = AuthResponse.fromJson(jsonDecodeMap(body));
    tokenFile.writeAsStringSync(
      jsonEncode({...stored, "accessToken": refreshed.accessToken, "refreshToken": refreshed.refreshToken}),
    );
    return refreshed.accessToken;
  } finally {
    client.close();
  }
}

/// The resolved HOME when it is an `l3-sandbox.sh` HOME (`<dir>/home` under
/// /private/tmp, next to the sandbox's `gh-token-path` marker), else null.
String? _sandboxHome() {
  final home = Platform.environment["HOME"];
  if (home == null || home.isEmpty || !Directory(home).existsSync()) return null;
  final resolved = _resolve(home);
  final sandbox = p.dirname(resolved);
  final isSandbox =
      p.isWithin("/private/tmp", resolved) &&
      p.basename(resolved) == "home" &&
      File(p.join(sandbox, "gh-token-path")).existsSync();
  return isSandbox ? resolved : null;
}

/// [path] with symlinks and `..` resolved, so `/tmp` and `..` can't step
/// outside the sandbox. Throws when [path] doesn't exist.
String _resolve(String path) => File(path).resolveSymbolicLinksSync();
