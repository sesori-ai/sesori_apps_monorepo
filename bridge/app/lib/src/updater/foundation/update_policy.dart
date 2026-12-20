import 'dart:async';
import 'dart:io';

import 'package:http/http.dart' show ClientException;
import 'package:meta/meta.dart' show visibleForTesting;
import 'package:path/path.dart' as p;

import '../../foundation/filesystem_permission_validator.dart';

bool isNpmInstall({required String executablePath}) {
  return executablePath.contains('node_modules');
}

bool isManagedInstall({
  required String executablePath,
  required String managedExecutablePath,
}) {
  if (executablePath.isEmpty || managedExecutablePath.isEmpty) {
    return false;
  }

  final String normalizedExecutablePath = p.normalize(p.absolute(executablePath));
  final String normalizedManagedExecutablePath = p.normalize(
    p.absolute(managedExecutablePath),
  );

  if (Platform.isWindows) {
    return normalizedExecutablePath.toLowerCase() == normalizedManagedExecutablePath.toLowerCase();
  }

  return normalizedExecutablePath == normalizedManagedExecutablePath;
}

/// Why a binary can't update itself in place, whatever the environment says.
enum ManagedInstallBlocker() {
  /// Run directly from an npm-owned package payload.
  npmPackagePayload,

  /// Not the managed install: a dev build, a source run or a copied binary.
  notManagedInstall,
}

/// The gate `sesori-bridge update` and a client's update check share: null
/// when [executablePath] is the managed install it may update in place.
ManagedInstallBlocker? managedInstallBlocker({
  required String executablePath,
  required String managedExecutablePath,
}) {
  if (unsupportedPackageRuntimeMessage(executablePath: executablePath, managedExecutablePath: managedExecutablePath) !=
      null) {
    return ManagedInstallBlocker.npmPackagePayload;
  }
  if (!isManagedInstall(executablePath: executablePath, managedExecutablePath: managedExecutablePath)) {
    return ManagedInstallBlocker.notManagedInstall;
  }
  return null;
}

bool isCiEnvironment({required Map<String, String> environment}) {
  const ciVars = [
    'CI',
    'GITHUB_ACTIONS',
    'JENKINS_URL',
    'CIRCLECI',
    'GITLAB_CI',
    'CODESPACES',
    'TF_BUILD',
  ];

  return ciVars.any((varName) => environment.containsKey(varName));
}

bool isUpdateDisabled({required Map<String, String> environment}) {
  return environment.containsKey('SESORI_NO_UPDATE');
}

/// Whether the updater must not run for this install: supervised by the
/// desktop GUI, explicitly disabled, a CI environment, an npm-owned payload,
/// or simply not the managed binary. Gates BOTH the periodic update cycle and
/// startup reconciliation so neither touches the managed install's state when
/// this process is not the managed runtime.
///
/// A supervised (GUI-spawned, bundled) bridge must never rewrite itself — the
/// GUI's own updater owns updating the bundle, and an in-place swap under a
/// running supervisor would produce a mixed-version install.
bool shouldSkipUpdates({
  required Map<String, String> environment,
  required String executablePath,
  required String managedExecutablePath,
  required bool isSupervised,
}) {
  return isSupervised ||
      isUpdateDisabled(environment: environment) ||
      isCiEnvironment(environment: environment) ||
      isNpmInstall(executablePath: executablePath) ||
      !isManagedInstall(
        executablePath: executablePath,
        managedExecutablePath: managedExecutablePath,
      );
}

/// Whether a filesystem error means the updater cannot write the install.
/// The shared validator covers EPERM(1)/EACCES(13) and permission messages.
/// Code 5 is ERROR_ACCESS_DENIED on Windows and EIO on POSIX; the updater
/// aborts on both just like a permission error. A read-only install is a
/// denial too, since no retry can fix it: EROFS (30) on POSIX and
/// ERROR_WRITE_PROTECT (19) on Windows.
bool isUpdatePermissionDenied({required FileSystemException error}) =>
    isUpdatePermissionDeniedOn(error: error, isWindows: Platform.isWindows);

@visibleForTesting
bool isUpdatePermissionDeniedOn({required FileSystemException error, required bool isWindows}) {
  final code = error.osError?.errorCode;
  return const FilesystemPermissionValidator().isPermissionDenied(error: error) ||
      code == 5 ||
      code == (isWindows ? 19 : 30);
}

/// Whether an HTTP status from a release check or artifact download is a
/// transient, retryable outage (server-side errors, request timeout, or
/// throttling) rather than a genuine failure. The best-effort updater stays
/// quiet on these and retries on the next cycle; other non-2xx statuses (404,
/// auth rejections, etc.) are genuine and surfaced with reinstall guidance.
bool isRetryableHttpStatus({required int statusCode}) {
  return statusCode >= 500 || statusCode == 429 || statusCode == 408;
}

bool isTransientNetworkError({required Object error}) {
  return error is SocketException ||
      error is HandshakeException ||
      error is TimeoutException ||
      error is HttpException ||
      error is ClientException;
}

String? unsupportedPackageRuntimeMessage({
  required String executablePath,
  required String managedExecutablePath,
}) {
  if (!isNpmInstall(executablePath: executablePath) ||
      isManagedInstall(
        executablePath: executablePath,
        managedExecutablePath: managedExecutablePath,
      )) {
    return null;
  }

  return 'sesori-bridge: Direct execution from npm-owned package payloads is unsupported. '
      'Run `npx @sesori/bridge` to bootstrap or refresh the managed install, then use '
      '`sesori-bridge` from your PATH.';
}
