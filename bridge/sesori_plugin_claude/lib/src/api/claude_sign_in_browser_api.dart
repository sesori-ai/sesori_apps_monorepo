import "dart:async";
import "dart:convert";
import "dart:io" as io;
import "dart:math";
import "dart:typed_data";

import "package:path/path.dart" as p;
import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";

/// Takes the browser's place during a sign-in. Claude Code starts the program
/// `BROWSER` names with the sign-in address. Ours is a small script that hands
/// the address to the bridge over a local connection, so it is never stored.
class ClaudeSignInBrowserApi({required final CommandExecutor _executor, required final String _directory}) {
  static const _script = r'''
#!/usr/bin/env bash
exec 3<>"/dev/tcp/127.0.0.1/$SESORI_SIGN_IN_PORT" && printf '%s\n%s\n' "$SESORI_SIGN_IN_KEY" "$1" >&3
''';

  Future<ClaudeSignInBrowser> open() async {
    final script = io.File(p.join(_directory, "claude-sign-in-browser.sh"));
    await script.writeAsString(_script, flush: true);
    final chmod = await _executor.run(
      executable: "chmod",
      arguments: ["700", script.path],
      workingDirectory: null,
      environment: null,
      timeout: null,
    );
    if (chmod.exitCode != 0) throw StateError("chmod exited with code ${chmod.exitCode}");
    return ClaudeSignInBrowser._(
      server: await io.ServerSocket.bind(io.InternetAddress.loopbackIPv4, 0),
      scriptPath: script.path,
    );
  }
}

/// The open local connection of one sign-in.
class ClaudeSignInBrowser._({required final io.ServerSocket _server, required final String _scriptPath}) {
  static const int _maxLength = 20000;
  static const Duration _readTimeout = Duration(seconds: 5);

  final String _key = base64Url.encode(List.generate(32, (_) => Random.secure().nextInt(256)));
  final Completer<String> _address = Completer<String>();

  this {
    _server.listen((socket) => unawaited(_read(socket: socket)));
  }

  /// What the Claude Code process needs to reach this connection.
  Map<String, String> get environment => {
    "BROWSER": _scriptPath,
    "SESORI_SIGN_IN_PORT": "${_server.port}",
    "SESORI_SIGN_IN_KEY": _key,
  };

  /// The first address handed over with the right key.
  Future<String> get address => _address.future;

  Future<void> close() async {
    await _server.close();
  }

  Future<void> _read({required io.Socket socket}) async {
    try {
      final received = BytesBuilder(copy: false);
      await for (final chunk in socket.timeout(_readTimeout)) {
        received.add(chunk);
        if (received.length > _maxLength) return;
      }
      final lines = utf8.decode(received.takeBytes(), allowMalformed: true).split("\n");
      if (lines.length == 3 && lines[0] == _key && !_address.isCompleted) _address.complete(lines[1]);
    } on Object catch (error, stackTrace) {
      Log.w("[claude] could not read the sign-in address", error, stackTrace);
    } finally {
      socket.destroy();
    }
  }
}
