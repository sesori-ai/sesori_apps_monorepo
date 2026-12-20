import 'dart:async';
import 'dart:io';

import 'package:http/http.dart';
import 'package:sesori_bridge/src/updater/foundation/update_policy.dart';
import 'package:test/test.dart';

void main() {
  test('classifies transient network errors only', () {
    expect(isTransientNetworkError(error: const SocketException('offline')), isTrue);
    expect(isTransientNetworkError(error: TimeoutException('slow')), isTrue);
    expect(isTransientNetworkError(error: const HttpException('bad response')), isTrue);
    expect(isTransientNetworkError(error: ClientException('closed')), isTrue);
    expect(isTransientNetworkError(error: const HandshakeException('TLS interrupted')), isTrue);
    expect(isTransientNetworkError(error: const FileSystemException('disk')), isFalse);
    expect(isTransientNetworkError(error: StateError('bad state')), isFalse);
  });

  group('unsupportedPackageRuntimeMessage', () {
    test('returns null for managed executable path', () {
      expect(
        unsupportedPackageRuntimeMessage(
          executablePath: '/Users/alex/.local/share/sesori/bin/sesori-bridge',
          managedExecutablePath: '/Users/alex/.local/share/sesori/bin/sesori-bridge',
        ),
        isNull,
      );
    });

    test('returns null for non-npm unmanaged executable path', () {
      expect(
        unsupportedPackageRuntimeMessage(
          executablePath: '/tmp/custom/sesori-bridge',
          managedExecutablePath: '/Users/alex/.local/share/sesori/bin/sesori-bridge',
        ),
        isNull,
      );
    });

    test('returns guidance for direct npm-owned payload execution', () {
      final message = unsupportedPackageRuntimeMessage(
        executablePath: '/tmp/project/node_modules/@sesori/bridge-linux-x64/lib/runtime/bin/sesori-bridge',
        managedExecutablePath: '/Users/alex/.local/share/sesori/bin/sesori-bridge',
      );

      expect(message, isNotNull);
      expect(message, contains('Direct execution from npm-owned package payloads is unsupported'));
      expect(message, contains('Run `npx @sesori/bridge`'));
      expect(message, contains('`sesori-bridge` from your PATH'));
    });
  });

  group('shouldSkipUpdates', () {
    const managed = '/Users/alex/.local/share/sesori/bin/sesori-bridge';

    test('false for the managed binary in a normal environment', () {
      expect(
        shouldSkipUpdates(
          environment: const <String, String>{},
          executablePath: managed,
          managedExecutablePath: managed,
          isSupervised: false,
        ),
        isFalse,
      );
    });

    test('true when this is not the managed binary', () {
      expect(
        shouldSkipUpdates(
          environment: const <String, String>{},
          executablePath: '/tmp/custom/sesori-bridge',
          managedExecutablePath: managed,
          isSupervised: false,
        ),
        isTrue,
      );
    });

    test('true for an npm-owned payload', () {
      expect(
        shouldSkipUpdates(
          environment: const <String, String>{},
          executablePath: '/tmp/project/node_modules/@sesori/bridge-linux-x64/lib/runtime/bin/sesori-bridge',
          managedExecutablePath: managed,
          isSupervised: false,
        ),
        isTrue,
      );
    });

    test('true when updates are disabled or running in CI', () {
      expect(
        shouldSkipUpdates(
          environment: const <String, String>{'SESORI_NO_UPDATE': '1'},
          executablePath: managed,
          managedExecutablePath: managed,
          isSupervised: false,
        ),
        isTrue,
      );
      expect(
        shouldSkipUpdates(
          environment: const <String, String>{'CI': 'true'},
          executablePath: managed,
          managedExecutablePath: managed,
          isSupervised: false,
        ),
        isTrue,
      );
    });

    test('true when supervised, even for the managed binary', () {
      expect(
        shouldSkipUpdates(
          environment: const <String, String>{},
          executablePath: managed,
          managedExecutablePath: managed,
          isSupervised: true,
        ),
        isTrue,
      );
    });
  });

  group('managedInstallBlocker', () {
    const managed = '/home/u/.local/share/sesori/bin/sesori-bridge';

    test('allows the managed install', () {
      expect(managedInstallBlocker(executablePath: managed, managedExecutablePath: managed), isNull);
    });

    test('names an npm payload', () {
      expect(
        managedInstallBlocker(
          executablePath: '/tmp/node_modules/@sesori/bridge/bin/sesori-bridge',
          managedExecutablePath: managed,
        ),
        ManagedInstallBlocker.npmPackagePayload,
      );
    });

    test('names any other binary as not managed', () {
      expect(
        managedInstallBlocker(executablePath: '/somewhere/else/sesori-bridge', managedExecutablePath: managed),
        ManagedInstallBlocker.notManagedInstall,
      );
    });
  });
}
