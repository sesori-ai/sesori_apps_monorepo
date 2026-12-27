import 'dart:io';

import 'package:sesori_bridge/src/server/api/terminal_prompt_api.dart';

/// Asks one question, then waits. Run by terminal_prompt_api_test.dart.
Future<void> main() async {
  await TerminalPromptApi(stdin: stdin, stdout: stdout).readLine(message: 'Email: ');
  stdout.writeln('answered');
  await Future<void>.delayed(const Duration(seconds: 30));
}
