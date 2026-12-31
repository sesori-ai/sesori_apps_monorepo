import "dart:io";

import "package:sesori_bridge/src/persistence/bridge_crash_record_storage.dart";
import "package:sesori_bridge/src/runtime/bridge_crash_listener.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";

/// Prints after its output was closed, then cleans up into the folder it is given.
Future<void> main(List<String> args) =>
    BridgeCrashListener(
      storage: BridgeCrashRecordStorage()..useDataDirectory(directory: args.single),
      now: DateTime.now,
      failureReporter: () => null,
    ).run(
      body: () async {
        stdin.readLineSync();
        Future<void> print() async {
          for (var i = 0; i < 3; i++) {
            Log.w("log line");
            Console.message("message");
            await Future<void>.delayed(const Duration(milliseconds: 50));
          }
        }

        await print();
        final worker = await Log.runInIsolate(() async {
          await print();
          return "worker done";
        });
        File("${args.single}/cleaned-up").writeAsStringSync(worker);
        exit(0);
      },
    );
