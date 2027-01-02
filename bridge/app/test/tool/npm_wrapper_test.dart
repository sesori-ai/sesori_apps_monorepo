import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

String _currentPlatformPackage() {
  const packages = <String, String>{
    'darwin arm64': '@sesori/bridge-darwin-arm64',
    'darwin x64': '@sesori/bridge-darwin-x64',
    'linux x64': '@sesori/bridge-linux-x64',
    'linux arm64': '@sesori/bridge-linux-arm64',
    'win32 x64': '@sesori/bridge-win32-x64',
    'win32 arm64': '@sesori/bridge-win32-arm64',
  };

  if (Platform.isWindows) {
    final nodeArchResult = Process.runSync('node', ['-p', 'process.arch']);
    final nodeArch = nodeArchResult.exitCode == 0 ? (nodeArchResult.stdout as String).trim() : 'x64';
    return nodeArch == 'arm64' ? '@sesori/bridge-win32-arm64' : '@sesori/bridge-win32-x64';
  }

  final uname = Process.runSync('uname', ['-m']);
  final machine = '${uname.stdout}'.toLowerCase().trim();
  final arch = machine.contains('arm64') || machine.contains('aarch64') ? 'arm64' : 'x64';
  final platform = Platform.isMacOS ? 'darwin' : Platform.operatingSystem;
  return packages['$platform $arch'] ?? fail('no npm package for $platform $arch');
}

String _wrapperPackageRoot() {
  return p.join(Directory.current.path, 'npm', 'sesori-bridge');
}

String _currentPlatformAssetName() {
  const assets = <String, String>{
    'darwin arm64': 'sesori-bridge-macos-arm64.tar.gz',
    'darwin x64': 'sesori-bridge-macos-x64.tar.gz',
    'linux x64': 'sesori-bridge-linux-x64.tar.gz',
    'linux arm64': 'sesori-bridge-linux-arm64.tar.gz',
    'win32 x64': 'sesori-bridge-windows-x64.zip',
    'win32 arm64': 'sesori-bridge-windows-arm64.zip',
  };

  if (Platform.isWindows) {
    final nodeArchResult = Process.runSync('node', ['-p', 'process.arch']);
    final nodeArch = nodeArchResult.exitCode == 0 ? (nodeArchResult.stdout as String).trim() : 'x64';
    return nodeArch == 'arm64' ? 'sesori-bridge-windows-arm64.zip' : 'sesori-bridge-windows-x64.zip';
  }

  final uname = Process.runSync('uname', ['-m']);
  final machine = '${uname.stdout}'.toLowerCase().trim();
  final arch = machine.contains('arm64') || machine.contains('aarch64') ? 'arm64' : 'x64';
  final platform = Platform.isMacOS ? 'darwin' : Platform.operatingSystem;
  return assets['$platform $arch'] ?? fail('no release asset for $platform $arch');
}

String _managedInstallRoot({required String homePath}) {
  return Platform.isWindows
      ? p.join(homePath, 'AppData', 'Local', 'sesori')
      : p.join(homePath, '.local', 'share', 'sesori');
}

String _managedBinaryPath({required String homePath}) {
  return p.join(
    _managedInstallRoot(homePath: homePath),
    'bin',
    Platform.isWindows ? 'sesori-bridge.exe' : 'sesori-bridge',
  );
}

String _bootstrapLockPath({required String homePath}) {
  return p.join(p.dirname(_managedInstallRoot(homePath: homePath)), '.sesori-bootstrap.lock');
}

Future<ProcessResult> _runNodeHarness({required String source}) async {
  final tempDir = await Directory.systemTemp.createTemp('npm-wrapper-harness-');
  addTearDown(() => tempDir.delete(recursive: true));
  final harnessPath = p.join(tempDir.path, 'harness.js');
  await File(harnessPath).writeAsString(source);
  return await Process.run('node', [harnessPath], workingDirectory: tempDir.path);
}

Future<ProcessResult> _runWrapperProcess({
  required Directory packageRoot,
  required String homePath,
  List<String> args = const [],
  Map<String, String> environment = const {},
}) {
  return Process.run(
    'node',
    [p.join(packageRoot.path, 'bin', 'bridge.js'), ...args],
    environment: {
      'HOME': homePath,
      if (Platform.isWindows) 'LOCALAPPDATA': p.join(homePath, 'AppData', 'Local'),
      ...environment,
    },
  );
}

Future<ProcessResult> _runManagedBinary({
  required String homePath,
  required List<String> args,
  Map<String, String> environment = const {},
}) {
  return Process.run(
    _managedBinaryPath(homePath: homePath),
    args,
    environment: {
      'HOME': homePath,
      if (Platform.isWindows) 'LOCALAPPDATA': p.join(homePath, 'AppData', 'Local'),
      ...environment,
    },
  );
}

Future<Process> _startWrapperProcess({
  required Directory packageRoot,
  required String homePath,
  List<String> args = const [],
  Map<String, String> environment = const {},
}) {
  return Process.start(
    'node',
    [p.join(packageRoot.path, 'bin', 'bridge.js'), ...args],
    environment: {
      'HOME': homePath,
      if (Platform.isWindows) 'LOCALAPPDATA': p.join(homePath, 'AppData', 'Local'),
      ...environment,
    },
  );
}

Future<Directory> _createWrapperFixture() async {
  final tempDir = await Directory.systemTemp.createTemp('npm-wrapper-fixture-');
  addTearDown(() => tempDir.delete(recursive: true));

  final wrapperRoot = Directory(p.join(tempDir.path, 'wrapper'));
  await _copyRecursive(
    sourcePath: _wrapperPackageRoot(),
    targetPath: wrapperRoot.path,
  );
  return wrapperRoot;
}

Future<void> _copyRecursive({
  required String sourcePath,
  required String targetPath,
}) async {
  final entityType = FileSystemEntity.typeSync(sourcePath);
  switch (entityType) {
    case FileSystemEntityType.directory:
      await Directory(targetPath).create(recursive: true);
      await for (final entity in Directory(sourcePath).list()) {
        await _copyRecursive(
          sourcePath: entity.path,
          targetPath: p.join(targetPath, p.basename(entity.path)),
        );
      }
      return;
    case FileSystemEntityType.file:
      await File(targetPath).parent.create(recursive: true);
      await File(sourcePath).copy(targetPath);
      return;
    case FileSystemEntityType.notFound:
    case FileSystemEntityType.link:
    case FileSystemEntityType.unixDomainSock:
    case FileSystemEntityType.pipe:
      throw StateError('Unsupported fixture entity: $sourcePath');
  }
}

Future<void> _createPlatformPayload({
  required Directory wrapperRoot,
  required String version,
  required String binaryMarker,
  required String libMarker,
}) async {
  final packageName = _currentPlatformPackage();
  final packageDir = Directory(
    p.joinAll([wrapperRoot.path, 'node_modules', ...packageName.split('/')]),
  );
  final runtimeRoot = p.join(packageDir.path, 'lib', 'runtime');
  final binaryPath = p.join(
    runtimeRoot,
    'bin',
    Platform.isWindows ? 'sesori-bridge.exe' : 'sesori-bridge',
  );
  final libPath = p.join(runtimeRoot, 'lib', 'runtime-marker.txt');

  await Directory(p.dirname(binaryPath)).create(recursive: true);
  await Directory(p.dirname(libPath)).create(recursive: true);
  await File(p.join(packageDir.path, 'package.json')).writeAsString(
    jsonEncode({
      'name': packageName,
      'version': version,
      'sesoriBridge': {'runtimeBundlePath': 'lib/runtime'},
    }),
  );
  await File(libPath).writeAsString(libMarker);
  await File(binaryPath).writeAsString(_runtimeBinarySource(marker: binaryMarker));
  final chmod = await Process.run('chmod', ['+x', binaryPath]);
  expect(chmod.exitCode, equals(0), reason: '${chmod.stdout}\n${chmod.stderr}');
}

Future<({String assetName, String archivePath, String checksumsPath})> _createReleaseAsset({
  required String version,
  required String binaryMarker,
  required String libMarker,
}) async {
  final tempDir = await Directory.systemTemp.createTemp('npm-wrapper-release-asset-');
  addTearDown(() => tempDir.delete(recursive: true));
  final payloadRoot = Directory(p.join(tempDir.path, 'payload'));
  final assetName = _currentPlatformAssetName();
  final binaryPath = p.join(
    payloadRoot.path,
    'bin',
    Platform.isWindows ? 'sesori-bridge.exe' : 'sesori-bridge',
  );
  final libPath = p.join(payloadRoot.path, 'lib', 'runtime-marker.txt');

  await Directory(p.dirname(binaryPath)).create(recursive: true);
  await Directory(p.dirname(libPath)).create(recursive: true);
  await File(binaryPath).writeAsString(_runtimeBinarySource(marker: binaryMarker));
  await File(libPath).writeAsString(libMarker);
  if (!Platform.isWindows) {
    final chmod = await Process.run('chmod', ['+x', binaryPath]);
    expect(chmod.exitCode, equals(0), reason: '${chmod.stdout}\n${chmod.stderr}');
  }

  final archivePath = p.join(tempDir.path, assetName);
  late ProcessResult archiveResult;
  if (assetName.endsWith('.zip')) {
    archiveResult = await Process.run(
      'powershell.exe',
      [
        '-NoProfile',
        '-Command',
        r'Compress-Archive -LiteralPath $args[0] -DestinationPath $args[1] -Force',
        payloadRoot.path,
        archivePath,
      ],
    );
  } else {
    archiveResult = await Process.run(
      'tar',
      ['-czf', archivePath, '-C', payloadRoot.path, '.'],
    );
  }
  expect(archiveResult.exitCode, equals(0), reason: '${archiveResult.stdout}\n${archiveResult.stderr}');

  final checksum = sha256.convert(await File(archivePath).readAsBytes()).toString();
  final checksumsPath = p.join(tempDir.path, 'checksums.txt');
  await File(checksumsPath).writeAsString('$checksum  $assetName\n');

  return (assetName: assetName, archivePath: archivePath, checksumsPath: checksumsPath);
}

Future<String> _serveReleaseAssets({
  required String version,
  required String archivePath,
  required String checksumsPath,
}) async {
  final assetName = p.basename(archivePath);
  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
  addTearDown(() => server.close(force: true));
  server.listen((request) async {
    final expectedPrefix = '/releases/download/v$version/';
    if (!request.uri.path.startsWith(expectedPrefix)) {
      request.response.statusCode = HttpStatus.notFound;
      await request.response.close();
      return;
    }
    final fileName = request.uri.path.substring(expectedPrefix.length);
    final filePath = switch (fileName) {
      'checksums.txt' => checksumsPath,
      _ when fileName == assetName => archivePath,
      _ => '',
    };
    if (filePath.isEmpty) {
      request.response.statusCode = HttpStatus.notFound;
      await request.response.close();
      return;
    }
    request.response.statusCode = HttpStatus.ok;
    await request.response.addStream(File(filePath).openRead());
    await request.response.close();
  });
  return 'http://${server.address.host}:${server.port}/releases/download';
}

Future<String> _serveInvalidRedirectReleaseAssets({required String version}) async {
  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
  addTearDown(() => server.close(force: true));
  server.listen((request) async {
    final expectedPrefix = '/releases/download/v$version/';
    if (!request.uri.path.startsWith(expectedPrefix)) {
      request.response.statusCode = HttpStatus.notFound;
      await request.response.close();
      return;
    }

    request.response.statusCode = HttpStatus.found;
    request.response.headers.set(HttpHeaders.locationHeader, 'http://[invalid');
    await request.response.close();
  });
  return 'http://${server.address.host}:${server.port}/releases/download';
}

String _runtimeBinarySource({required String marker}) {
  return '''
#!/usr/bin/env node
const fs = require('fs');
const path = require('path');
const executablePath = process.argv[1];
if (executablePath.includes('node_modules')) {
  console.error('sesori-bridge: Direct execution from npm-owned package payloads is unsupported. Run `npx @sesori/bridge` to bootstrap or refresh the managed install, then use `sesori-bridge` from your PATH.');
  process.exit(1);
}
const recordPath = process.env.SESORI_BRIDGE_RECORD_PATH;
const libMarkerPath = path.join(__dirname, '..', 'lib', 'runtime-marker.txt');
const payload = {
  marker: ${jsonEncode(marker)},
  executedPath: executablePath,
  args: process.argv.slice(2),
  path: process.env.PATH,
  libMarker: fs.readFileSync(libMarkerPath, 'utf8'),
};
if (recordPath) {
  fs.writeFileSync(recordPath, JSON.stringify(payload));
}
''';
}

Future<void> _seedManagedRuntime({
  required String homePath,
  required String version,
  required String binaryMarker,
  required String libMarker,
  required bool includeBinary,
  required bool includeLib,
}) async {
  final installRoot = _managedInstallRoot(homePath: homePath);
  await Directory(installRoot).create(recursive: true);
  await File(p.join(installRoot, '.managed-runtime.json')).writeAsString(
    jsonEncode({'version': version}),
  );

  if (includeBinary) {
    final binaryPath = _managedBinaryPath(homePath: homePath);
    await File(binaryPath).parent.create(recursive: true);
    await File(binaryPath).writeAsString(_runtimeBinarySource(marker: binaryMarker));
    final chmod = await Process.run('chmod', ['+x', binaryPath]);
    expect(chmod.exitCode, equals(0), reason: '${chmod.stdout}\n${chmod.stderr}');
  }

  if (includeLib) {
    final libPath = p.join(installRoot, 'lib', 'runtime-marker.txt');
    await File(libPath).parent.create(recursive: true);
    await File(libPath).writeAsString(libMarker);
  }
}

/// Files the npm package knows nothing about, as the bridge keeps them in the
/// install root, plus one it might add later.
const Map<String, String> _bridgeData = {
  'token.json': 'sign-in',
  'sesori.db': 'database',
  'added-later/nested/file.bin': 'unknown',
};

Future<void> _seedBridgeData({required String homePath}) async {
  for (final MapEntry(key: name, value: content) in _bridgeData.entries) {
    final file = File(p.join(_managedInstallRoot(homePath: homePath), name));
    await file.parent.create(recursive: true);
    await file.writeAsString(content);
  }
}

/// The data is unchanged and the install left nothing else behind.
void _expectOnlyRuntimeAndBridgeData({required String homePath}) {
  final root = _managedInstallRoot(homePath: homePath);
  for (final MapEntry(key: name, value: content) in _bridgeData.entries) {
    final file = File(p.join(root, name));
    expect(file.existsSync(), isTrue, reason: '$name was deleted');
    expect(file.readAsStringSync(), equals(content));
  }
  expect(
    Directory(root).listSync().map((entry) => p.basename(entry.path)),
    unorderedEquals(['.managed-runtime.json', 'bin', 'lib', 'token.json', 'sesori.db', 'added-later']),
  );
}

Map<String, String?> _readRuntime({required String homePath}) {
  final root = _managedInstallRoot(homePath: homePath);
  String? read(String path) => File(path).existsSync() ? File(path).readAsStringSync() : null;
  return {
    'binary': read(_managedBinaryPath(homePath: homePath)),
    'lib': read(p.join(root, 'lib', 'runtime-marker.txt')),
    'manifest': read(p.join(root, '.managed-runtime.json')),
  };
}

/// Runs [action] instead of moving the new `lib` into place, when `bin` has
/// already been replaced.
Future<Map<String, String>> _interruptSwap({required Directory directory, required String action}) async {
  final hook = File(p.join(directory.path, 'interrupt.js'));
  await hook.writeAsString('''
const fs = require("fs");
const path = require("path");
const rename = fs.renameSync;
let done = false;
fs.renameSync = function (from, to) {
  if (!done && path.basename(from) === "lib" && from.includes(".sesori-stage")) {
    done = true;
    $action
  }
  return rename.apply(fs, arguments);
};
''');
  return {'NODE_OPTIONS': '--require ${hook.path.replaceAll(r'\', '/')}'};
}

Future<Map<String, dynamic>> _readRecordedInvocation({required String recordPath}) async {
  return jsonDecode(await File(recordPath).readAsString()) as Map<String, dynamic>;
}

Future<String> _readWrapperVersion() async {
  final packageJson = jsonDecode(
    await File(p.join(_wrapperPackageRoot(), 'package.json')).readAsString(),
  ) as Map<String, dynamic>;
  return packageJson['version'] as String;
}

void _expectInstallSummary({
  required ProcessResult result,
  required String homePath,
}) {
  // The bootstrap only installs; it never forwards arguments to the bridge, so
  // the next-step command never has any. The completion
  // output is styled (banner + boxed "Next steps"); assert on stable substrings
  // rather than full styled lines. Color is off here (piped, no FORCE_COLOR).
  expect(result.stdout, contains('Sesori Bridge v'));
  expect(result.stdout, contains('installed'));
  expect(result.stdout, contains('Next steps'));
  expect(result.stdout, contains('Start the bridge'));
  expect(result.stdout, contains('sesori-bridge'));
}

Future<({int exitCode, String stdout, String stderr})> _waitForProcess(Process process) async {
  final stdoutFuture = process.stdout.transform(utf8.decoder).join();
  final stderrFuture = process.stderr.transform(utf8.decoder).join();
  final exitCode = await process.exitCode;
  return (exitCode: exitCode, stdout: await stdoutFuture, stderr: await stderrFuture);
}

Future<void> main() async {
  final wrapperVersion = await _readWrapperVersion();
  group('bridge.js', () {
    test('fails with a clear message for unsupported platforms', () async {
      final scriptPath = p.join(_wrapperPackageRoot(), 'bin', 'bridge.js');
      final bootstrapPath = p.join(_wrapperPackageRoot(), 'lib', 'bootstrap.js');
      final uiPath = p.join(_wrapperPackageRoot(), 'lib', 'ui.js');
      final result = await _runNodeHarness(
        source:
            '''
const fs = require('fs');
const vm = require('vm');
const path = require('path');
const source = fs.readFileSync(${jsonEncode(scriptPath)}, 'utf8');
const stderr = [];
let exitCode = null;
const sandbox = {
  require(name) {
    if (name === '../lib/bootstrap') {
      return require(${jsonEncode(bootstrapPath)});
    }
    if (name === '../lib/ui') {
      return require(${jsonEncode(uiPath)});
    }
    throw new Error('unexpected require: ' + name);
  },
  process: {
    platform: 'sunos',
    arch: 'sparc',
    argv: ['node', 'bridge.js'],
    env: {},
    // The styled UI writes through process.stderr; capture it here.
    stderr: { write(chunk) { stderr.push(String(chunk)); } },
    stdout: { write() {} },
    exit(code) { exitCode = code; throw new Error('__EXIT__'); },
  },
  console: { error(message) { stderr.push(String(message)); } },
};
try {
  vm.runInNewContext(source, sandbox, { filename: 'bridge.js' });
} catch (error) {
  if (error.message !== '__EXIT__') throw error;
}
console.log(JSON.stringify({ exitCode, stderr: stderr.join('') }));
''',
      );

      expect(result.exitCode, equals(0), reason: '${result.stdout}\n${result.stderr}');
      final decoded = jsonDecode((result.stdout as String).trim()) as Map<String, dynamic>;
      expect(decoded['exitCode'], equals(1));
      final stderr = decoded['stderr'] as String;
      expect(stderr, contains('Unsupported platform: sunos sparc'));
      expect(
        stderr,
        contains('Supported platforms: darwin arm64, darwin x64, linux x64, linux arm64, win32 x64, win32 arm64'),
      );
      // The hint points at the bootstrap entry point (npx), not direct installs
      // of the internal per-platform payload packages.
      expect(stderr, contains('npx @sesori/bridge'));
    });

    test('bootstrap source renders Windows managed fallback commands via PowerShell invocation', () async {
      final source = await File(p.join(_wrapperPackageRoot(), 'lib', 'bootstrap.js')).readAsString();

      expect(source, contains('function powershellQuote(value)'));
      // The bootstrap forwards no arguments, so the managed fallback command is
      // just the binary path, quoted and invoked via PowerShell's call operator
      // when it has to be. windows-installer-ci.yml runs it.
      expect(source, contains('"& " + powershellQuote(binaryPath)'));
    });

    test('falls back to the tagged GitHub release asset when the platform package is missing', () async {
      final wrapperRoot = await _createWrapperFixture();
      final homeDir = await Directory.systemTemp.createTemp('npm-wrapper-home-');
      addTearDown(() => homeDir.delete(recursive: true));
      final bootstrapRecordPath = p.join(homeDir.path, 'bootstrap-record.json');
      final recordPath = p.join(homeDir.path, 'record.json');
      final releaseAsset = await _createReleaseAsset(
        version: wrapperVersion,
        binaryMarker: 'release-runtime',
        libMarker: 'release-lib',
      );
      final releasesBaseUrl = await _serveReleaseAssets(
        version: wrapperVersion,
        archivePath: releaseAsset.archivePath,
        checksumsPath: releaseAsset.checksumsPath,
      );

      final result = await _runWrapperProcess(
        packageRoot: wrapperRoot,
        homePath: homeDir.path,
        environment: {
          'SESORI_BRIDGE_RECORD_PATH': bootstrapRecordPath,
          'SESORI_BRIDGE_RELEASES_BASE_URL': releasesBaseUrl,
        },
      );

      expect(result.exitCode, equals(0), reason: '${result.stdout}\n${result.stderr}');
      _expectInstallSummary(result: result, homePath: homeDir.path);
      expect(File(bootstrapRecordPath).existsSync(), isFalse);
      final directRun = await _runManagedBinary(
        homePath: homeDir.path,
        args: ['doctor'],
        environment: {'SESORI_BRIDGE_RECORD_PATH': recordPath},
      );
      expect(directRun.exitCode, equals(0), reason: '${directRun.stdout}\n${directRun.stderr}');
      final recorded = await _readRecordedInvocation(recordPath: recordPath);
      expect(recorded['marker'], equals('release-runtime'));
      expect(recorded['libMarker'], equals('release-lib'));
      expect(recorded['executedPath'], equals(_managedBinaryPath(homePath: homeDir.path)));
    });

    test('fails closed when release asset checksums do not match', () async {
      final wrapperRoot = await _createWrapperFixture();
      final homeDir = await Directory.systemTemp.createTemp('npm-wrapper-home-');
      addTearDown(() => homeDir.delete(recursive: true));
      final releaseAsset = await _createReleaseAsset(
        version: wrapperVersion,
        binaryMarker: 'release-runtime',
        libMarker: 'release-lib',
      );
      await File(releaseAsset.checksumsPath).writeAsString('deadbeef  ${releaseAsset.assetName}\n');
      final releasesBaseUrl = await _serveReleaseAssets(
        version: wrapperVersion,
        archivePath: releaseAsset.archivePath,
        checksumsPath: releaseAsset.checksumsPath,
      );

      final result = await _runWrapperProcess(
        packageRoot: wrapperRoot,
        homePath: homeDir.path,
        environment: {'SESORI_BRIDGE_RELEASES_BASE_URL': releasesBaseUrl},
      );

      expect(result.exitCode, equals(1));
      expect(
        result.stderr,
        contains('Failed to download managed runtime from GitHub release assets for v$wrapperVersion'),
      );
      expect(result.stderr, contains('Checksum mismatch for ${releaseAsset.assetName}'));
    });

    test('fails closed when a redirect location is malformed', () async {
      final wrapperRoot = await _createWrapperFixture();
      final homeDir = await Directory.systemTemp.createTemp('npm-wrapper-home-');
      addTearDown(() => homeDir.delete(recursive: true));
      final releasesBaseUrl = await _serveInvalidRedirectReleaseAssets(version: wrapperVersion);

      final result = await _runWrapperProcess(
        packageRoot: wrapperRoot,
        homePath: homeDir.path,
        environment: {'SESORI_BRIDGE_RELEASES_BASE_URL': releasesBaseUrl},
      );

      expect(result.exitCode, equals(1));
      expect(
        result.stderr,
        contains('Failed to download managed runtime from GitHub release assets for v$wrapperVersion'),
      );
      expect(result.stderr, contains('Invalid redirect URL'));
    });

    test('bootstraps a missing managed install without launching it', () async {
      final wrapperRoot = await _createWrapperFixture();
      final homeDir = await Directory.systemTemp.createTemp('npm-wrapper-home-');
      addTearDown(() => homeDir.delete(recursive: true));
      final recordPath = p.join(homeDir.path, 'record.json');

      await _createPlatformPayload(
        wrapperRoot: wrapperRoot,
        version: '1.2.3',
        binaryMarker: 'payload-runtime',
        libMarker: 'payload-lib',
      );

      final result = await _runWrapperProcess(
        packageRoot: wrapperRoot,
        homePath: homeDir.path,
      );

      expect(result.exitCode, equals(0), reason: '${result.stdout}\n${result.stderr}');
      _expectInstallSummary(result: result, homePath: homeDir.path);
      expect(File(recordPath).existsSync(), isFalse);
      final managedBinary = _managedBinaryPath(homePath: homeDir.path);
      final directRun = await _runManagedBinary(
        homePath: homeDir.path,
        args: ['serve', '--port', '4096'],
        environment: {'SESORI_BRIDGE_RECORD_PATH': recordPath},
      );
      expect(directRun.exitCode, equals(0), reason: '${directRun.stdout}\n${directRun.stderr}');
      final recorded = await _readRecordedInvocation(recordPath: recordPath);
      expect(recorded['marker'], equals('payload-runtime'));
      expect(recorded['executedPath'], equals(managedBinary));
      expect(recorded['args'], equals(['serve', '--port', '4096']));
      expect(recorded['libMarker'], equals('payload-lib'));
      expect(File(p.join(_managedInstallRoot(homePath: homeDir.path), '.managed-runtime.json')).existsSync(), isTrue);
    });

    test('bootstrap makes sesori-bridge discoverable in a fresh shell', () async {
      final wrapperRoot = await _createWrapperFixture();
      final homeDir = await Directory.systemTemp.createTemp('npm-wrapper-home-');
      addTearDown(() => homeDir.delete(recursive: true));
      final freshShellRecordPath = p.join(homeDir.path, 'fresh-shell-record.json');

      await _createPlatformPayload(
        wrapperRoot: wrapperRoot,
        version: '1.2.3',
        binaryMarker: 'payload-runtime',
        libMarker: 'payload-lib',
      );

      final bootstrapResult = await _runWrapperProcess(
        packageRoot: wrapperRoot,
        homePath: homeDir.path,
        environment: {
          'SHELL': '/bin/bash',
        },
      );

      expect(bootstrapResult.exitCode, equals(0), reason: '${bootstrapResult.stdout}\n${bootstrapResult.stderr}');
      _expectInstallSummary(result: bootstrapResult, homePath: homeDir.path);
      // The styled completion no longer echoes a "PATH update" status line; the
      // PATH persistence is asserted directly against the shell rc files below.
      expect(
        File(p.join(homeDir.path, '.bashrc')).readAsStringSync(),
        contains(r'export PATH="$HOME/.local/bin:$PATH"'),
      );
      expect(
        File(p.join(homeDir.path, '.profile')).readAsStringSync(),
        contains(r'export PATH="$HOME/.local/bin:$PATH"'),
      );

      final shellResult = await Process.run(
        '/bin/bash',
        [
          '--rcfile',
          p.join(homeDir.path, '.bashrc'),
          '-i',
          '-c',
          'command -v sesori-bridge && sesori-bridge fresh-shell',
        ],
        environment: {
          'HOME': homeDir.path,
          'PATH': Platform.environment['PATH'] ?? '/usr/bin:/bin',
          'SESORI_BRIDGE_RECORD_PATH': freshShellRecordPath,
        },
      );

      final symlinkPath = p.join(homeDir.path, '.local', 'bin', 'sesori-bridge');
      expect(shellResult.exitCode, equals(0), reason: '${shellResult.stdout}\n${shellResult.stderr}');
      expect(shellResult.stdout as String, contains(symlinkPath));
      final recorded = await _readRecordedInvocation(recordPath: freshShellRecordPath);
      expect(recorded['marker'], equals('payload-runtime'));
      expect(recorded['executedPath'], equals(symlinkPath));
      expect(recorded['args'], equals(['fresh-shell']));
    });

    test('same-version managed runtime is a no-op', () async {
      final wrapperRoot = await _createWrapperFixture();
      final homeDir = await Directory.systemTemp.createTemp('npm-wrapper-home-');
      addTearDown(() => homeDir.delete(recursive: true));
      final recordPath = p.join(homeDir.path, 'record.json');

      await _createPlatformPayload(
        wrapperRoot: wrapperRoot,
        version: '1.2.3',
        binaryMarker: 'payload-runtime',
        libMarker: 'payload-lib',
      );
      await _seedManagedRuntime(
        homePath: homeDir.path,
        version: '1.2.3',
        binaryMarker: 'existing-managed',
        libMarker: 'existing-lib',
        includeBinary: true,
        includeLib: true,
      );

      final result = await _runWrapperProcess(
        packageRoot: wrapperRoot,
        homePath: homeDir.path,
      );

      expect(result.exitCode, equals(0), reason: '${result.stdout}\n${result.stderr}');
      final directRun = await _runManagedBinary(
        homePath: homeDir.path,
        args: ['status'],
        environment: {'SESORI_BRIDGE_RECORD_PATH': recordPath},
      );
      expect(directRun.exitCode, equals(0), reason: '${directRun.stdout}\n${directRun.stderr}');
      final recorded = await _readRecordedInvocation(recordPath: recordPath);
      expect(recorded['marker'], equals('existing-managed'));
      expect(recorded['libMarker'], equals('existing-lib'));
    });

    test('no-op bootstrap still shows next-steps when the command is not yet usable', () async {
      // The runtime is already current (no reinstall), but the bare command is
      // not resolvable in this shell (~/.local/bin is not on PATH). The bootstrap
      // recreates the symlink / may persist PATH, so the user must still be told
      // the path that works here — the completion panel must not be suppressed.
      final wrapperRoot = await _createWrapperFixture();
      final homeDir = await Directory.systemTemp.createTemp('npm-wrapper-home-');
      addTearDown(() => homeDir.delete(recursive: true));

      await _createPlatformPayload(
        wrapperRoot: wrapperRoot,
        version: '1.2.3',
        binaryMarker: 'payload-runtime',
        libMarker: 'payload-lib',
      );
      await _seedManagedRuntime(
        homePath: homeDir.path,
        version: '1.2.3',
        binaryMarker: 'existing-managed',
        libMarker: 'existing-lib',
        includeBinary: true,
        includeLib: true,
      );

      // The temp HOME's ~/.local/bin is never on the inherited PATH, so the bare
      // command is not yet usable — exactly the "no-op but not ready" scenario.
      final result = await _runWrapperProcess(
        packageRoot: wrapperRoot,
        homePath: homeDir.path,
        environment: {
          'SHELL': '/bin/bash',
        },
      );

      expect(result.exitCode, equals(0), reason: '${result.stdout}\n${result.stderr}');
      expect(result.stdout, contains('Next steps'));
      expect(result.stdout, matches(RegExp(r'Start the bridge +\S\n +\S ~/\.local/bin/sesori-bridge +\S\n')));
      expect(result.stdout, contains('In new terminal windows, sesori-bridge is enough.'));
    });

    test('bare no-op still confirms install and next-steps when already set up', () async {
      // The exact `npx @sesori/bridge` (no args) scenario after a prior install:
      // runtime current, command already on PATH, nothing changes. The bootstrap
      // never execs the managed binary, so it must still print confirmation +
      // next-steps rather than exiting silently.
      final wrapperRoot = await _createWrapperFixture();
      final homeDir = await Directory.systemTemp.createTemp('npm-wrapper-home-');
      addTearDown(() => homeDir.delete(recursive: true));

      await _createPlatformPayload(
        wrapperRoot: wrapperRoot,
        version: '1.2.3',
        binaryMarker: 'payload-runtime',
        libMarker: 'payload-lib',
      );
      await _seedManagedRuntime(
        homePath: homeDir.path,
        version: '1.2.3',
        binaryMarker: 'existing-managed',
        libMarker: 'existing-lib',
        includeBinary: true,
        includeLib: true,
      );

      // First run creates the ~/.local/bin/sesori-bridge symlink.
      await _runWrapperProcess(
        packageRoot: wrapperRoot,
        homePath: homeDir.path,
        args: const [],
        environment: const {'SHELL': '/bin/bash'},
      );

      // Second run: put ~/.local/bin on PATH so the command is "ready". Keep the
      // node binary resolvable by appending the inherited PATH.
      final localBin = p.join(homeDir.path, '.local', 'bin');
      final inheritedPath = Platform.environment['PATH'] ?? '';
      final result = await _runWrapperProcess(
        packageRoot: wrapperRoot,
        homePath: homeDir.path,
        args: const [],
        environment: {
          'SHELL': '/bin/bash',
          'PATH': '$localBin:$inheritedPath',
        },
      );

      expect(result.exitCode, equals(0), reason: '${result.stdout}\n${result.stderr}');
      // Confirmation + next-steps are shown even though nothing was installed and
      // the command is already usable; the line about new terminals is omitted
      // because the command already resolves.
      expect(result.stdout, contains('Sesori Bridge v'));
      expect(result.stdout, contains('installed'));
      expect(result.stdout, contains('Next steps'));
      expect(result.stdout, matches(RegExp(r'Start the bridge +\S\n +\S sesori-bridge +\S\n')));
      expect(result.stdout, isNot(contains('new terminal')));
    });

    test('same-version managed runtime does not require release download fallback', () async {
      final wrapperRoot = await _createWrapperFixture();
      final homeDir = await Directory.systemTemp.createTemp('npm-wrapper-home-');
      addTearDown(() => homeDir.delete(recursive: true));
      final recordPath = p.join(homeDir.path, 'record.json');

      await _seedManagedRuntime(
        homePath: homeDir.path,
        version: wrapperVersion,
        binaryMarker: 'existing-managed',
        libMarker: 'existing-lib',
        includeBinary: true,
        includeLib: true,
      );

      final result = await _runWrapperProcess(
        packageRoot: wrapperRoot,
        homePath: homeDir.path,
        environment: {
          'SESORI_BRIDGE_RELEASES_BASE_URL': 'http://127.0.0.1:1/releases/download',
        },
      );

      expect(result.exitCode, equals(0), reason: '${result.stdout}\n${result.stderr}');
      final directRun = await _runManagedBinary(
        homePath: homeDir.path,
        args: ['status'],
        environment: {'SESORI_BRIDGE_RECORD_PATH': recordPath},
      );
      expect(directRun.exitCode, equals(0), reason: '${directRun.stdout}\n${directRun.stderr}');
      final recorded = await _readRecordedInvocation(recordPath: recordPath);
      expect(recorded['marker'], equals('existing-managed'));
      expect(recorded['libMarker'], equals('existing-lib'));
    });

    test('newer managed runtime is not downgraded by an older npm payload', () async {
      final wrapperRoot = await _createWrapperFixture();
      final homeDir = await Directory.systemTemp.createTemp('npm-wrapper-home-');
      addTearDown(() => homeDir.delete(recursive: true));
      final recordPath = p.join(homeDir.path, 'record.json');

      await _createPlatformPayload(
        wrapperRoot: wrapperRoot,
        version: '1.2.3',
        binaryMarker: 'payload-runtime',
        libMarker: 'payload-lib',
      );
      await _seedManagedRuntime(
        homePath: homeDir.path,
        version: '9.9.9',
        binaryMarker: 'newer-managed',
        libMarker: 'newer-lib',
        includeBinary: true,
        includeLib: true,
      );

      final result = await _runWrapperProcess(
        packageRoot: wrapperRoot,
        homePath: homeDir.path,
      );

      expect(result.exitCode, equals(0), reason: '${result.stdout}\n${result.stderr}');
      final directRun = await _runManagedBinary(
        homePath: homeDir.path,
        args: ['doctor'],
        environment: {'SESORI_BRIDGE_RECORD_PATH': recordPath},
      );
      expect(directRun.exitCode, equals(0), reason: '${directRun.stdout}\n${directRun.stderr}');
      final recorded = await _readRecordedInvocation(recordPath: recordPath);
      expect(recorded['marker'], equals('newer-managed'));
      expect(recorded['libMarker'], equals('newer-lib'));
      final manifest = jsonDecode(
        await File(p.join(_managedInstallRoot(homePath: homeDir.path), '.managed-runtime.json')).readAsString(),
      ) as Map<String, dynamic>;
      expect(manifest['version'], equals('9.9.9'));
    });

    test('newer managed runtime does not require release download fallback', () async {
      final wrapperRoot = await _createWrapperFixture();
      final homeDir = await Directory.systemTemp.createTemp('npm-wrapper-home-');
      addTearDown(() => homeDir.delete(recursive: true));
      final recordPath = p.join(homeDir.path, 'record.json');

      await _seedManagedRuntime(
        homePath: homeDir.path,
        version: '9.9.9',
        binaryMarker: 'newer-managed',
        libMarker: 'newer-lib',
        includeBinary: true,
        includeLib: true,
      );

      final result = await _runWrapperProcess(
        packageRoot: wrapperRoot,
        homePath: homeDir.path,
        environment: {
          'SESORI_BRIDGE_RELEASES_BASE_URL': 'http://127.0.0.1:1/releases/download',
        },
      );

      expect(result.exitCode, equals(0), reason: '${result.stdout}\n${result.stderr}');
      final directRun = await _runManagedBinary(
        homePath: homeDir.path,
        args: ['doctor'],
        environment: {'SESORI_BRIDGE_RECORD_PATH': recordPath},
      );
      expect(directRun.exitCode, equals(0), reason: '${directRun.stdout}\n${directRun.stderr}');
      final recorded = await _readRecordedInvocation(recordPath: recordPath);
      expect(recorded['marker'], equals('newer-managed'));
      expect(recorded['libMarker'], equals('newer-lib'));
    });

    test('older managed runtime is upgraded to the npm payload version', () async {
      final wrapperRoot = await _createWrapperFixture();
      final homeDir = await Directory.systemTemp.createTemp('npm-wrapper-home-');
      addTearDown(() => homeDir.delete(recursive: true));
      final recordPath = p.join(homeDir.path, 'record.json');

      await _createPlatformPayload(
        wrapperRoot: wrapperRoot,
        version: '1.2.3',
        binaryMarker: 'payload-runtime',
        libMarker: 'payload-lib',
      );
      await _seedManagedRuntime(
        homePath: homeDir.path,
        version: '1.0.0',
        binaryMarker: 'older-managed',
        libMarker: 'older-lib',
        includeBinary: true,
        includeLib: true,
      );

      final result = await _runWrapperProcess(
        packageRoot: wrapperRoot,
        homePath: homeDir.path,
      );

      expect(result.exitCode, equals(0), reason: '${result.stdout}\n${result.stderr}');
      final directRun = await _runManagedBinary(
        homePath: homeDir.path,
        args: ['status'],
        environment: {'SESORI_BRIDGE_RECORD_PATH': recordPath},
      );
      expect(directRun.exitCode, equals(0), reason: '${directRun.stdout}\n${directRun.stderr}');
      final recorded = await _readRecordedInvocation(recordPath: recordPath);
      expect(recorded['marker'], equals('payload-runtime'));
      expect(recorded['libMarker'], equals('payload-lib'));
      final manifest = jsonDecode(
        await File(p.join(_managedInstallRoot(homePath: homeDir.path), '.managed-runtime.json')).readAsString(),
      ) as Map<String, dynamic>;
      expect(manifest['version'], equals('1.2.3'));
    });

    test('repairs an incomplete same-version managed runtime', () async {
      final wrapperRoot = await _createWrapperFixture();
      final homeDir = await Directory.systemTemp.createTemp('npm-wrapper-home-');
      addTearDown(() => homeDir.delete(recursive: true));
      final recordPath = p.join(homeDir.path, 'record.json');

      await _createPlatformPayload(
        wrapperRoot: wrapperRoot,
        version: '1.2.3',
        binaryMarker: 'payload-runtime',
        libMarker: 'payload-lib',
      );
      await _seedManagedRuntime(
        homePath: homeDir.path,
        version: '1.2.3',
        binaryMarker: 'broken-managed',
        libMarker: 'broken-lib',
        includeBinary: true,
        includeLib: false,
      );

      final result = await _runWrapperProcess(
        packageRoot: wrapperRoot,
        homePath: homeDir.path,
      );

      expect(result.exitCode, equals(0), reason: '${result.stdout}\n${result.stderr}');
      final directRun = await _runManagedBinary(
        homePath: homeDir.path,
        args: ['status'],
        environment: {'SESORI_BRIDGE_RECORD_PATH': recordPath},
      );
      expect(directRun.exitCode, equals(0), reason: '${directRun.stdout}\n${directRun.stderr}');
      final recorded = await _readRecordedInvocation(recordPath: recordPath);
      expect(recorded['marker'], equals('payload-runtime'));
      expect(recorded['libMarker'], equals('payload-lib'));
    });

    test('fails closed when a newer managed runtime is incomplete', () async {
      final wrapperRoot = await _createWrapperFixture();
      final homeDir = await Directory.systemTemp.createTemp('npm-wrapper-home-');
      addTearDown(() => homeDir.delete(recursive: true));
      final recordPath = p.join(homeDir.path, 'record.json');

      await _createPlatformPayload(
        wrapperRoot: wrapperRoot,
        version: '1.2.3',
        binaryMarker: 'payload-runtime',
        libMarker: 'payload-lib',
      );
      await _seedManagedRuntime(
        homePath: homeDir.path,
        version: '9.9.9',
        binaryMarker: 'broken-newer-managed',
        libMarker: 'broken-lib',
        includeBinary: true,
        includeLib: false,
      );

      final result = await _runWrapperProcess(
        packageRoot: wrapperRoot,
        homePath: homeDir.path,
        environment: {'SESORI_BRIDGE_RECORD_PATH': recordPath},
      );

      expect(result.exitCode, equals(1));
      expect(result.stderr, contains('Managed runtime 9.9.9 is incomplete/corrupt and newer than npm payload 1.2.3'));
      expect(result.stderr, contains('Refusing to repair it with an older npm payload'));
      // The remediation now points at --force (and the manual-delete fallback).
      expect(result.stderr, contains('npx @sesori/bridge --force'));
      expect(Directory(_bootstrapLockPath(homePath: homeDir.path)).existsSync(), isFalse);
      expect(File(recordPath).existsSync(), isFalse);
    });

    test('--force overwrites a newer incomplete managed runtime with the payload', () async {
      // Same setup as "fails closed when a newer managed runtime is incomplete",
      // but --force bypasses the guard and reinstalls the bundled version.
      final wrapperRoot = await _createWrapperFixture();
      final homeDir = await Directory.systemTemp.createTemp('npm-wrapper-home-');
      addTearDown(() => homeDir.delete(recursive: true));
      final recordPath = p.join(homeDir.path, 'record.json');

      await _createPlatformPayload(
        wrapperRoot: wrapperRoot,
        version: '1.2.3',
        binaryMarker: 'payload-runtime',
        libMarker: 'payload-lib',
      );
      await _seedManagedRuntime(
        homePath: homeDir.path,
        version: '9.9.9',
        binaryMarker: 'broken-newer-managed',
        libMarker: 'broken-lib',
        includeBinary: true,
        includeLib: false,
      );

      final result = await _runWrapperProcess(
        packageRoot: wrapperRoot,
        homePath: homeDir.path,
        args: const ['--force'],
      );

      expect(result.exitCode, equals(0), reason: '${result.stdout}\n${result.stderr}');
      // The newer-but-broken 9.9.9 runtime is overwritten by the 1.2.3 payload.
      final directRun = await _runManagedBinary(
        homePath: homeDir.path,
        args: const ['status'],
        environment: {'SESORI_BRIDGE_RECORD_PATH': recordPath},
      );
      expect(directRun.exitCode, equals(0), reason: '${directRun.stdout}\n${directRun.stderr}');
      final recorded = await _readRecordedInvocation(recordPath: recordPath);
      expect(recorded['marker'], equals('payload-runtime'));
      expect(recorded['libMarker'], equals('payload-lib'));
    });

    test('--force reinstalls even when the same version is already healthy', () async {
      final wrapperRoot = await _createWrapperFixture();
      final homeDir = await Directory.systemTemp.createTemp('npm-wrapper-home-');
      addTearDown(() => homeDir.delete(recursive: true));

      await _createPlatformPayload(
        wrapperRoot: wrapperRoot,
        version: '1.2.3',
        binaryMarker: 'payload-runtime',
        libMarker: 'payload-lib',
      );
      await _seedManagedRuntime(
        homePath: homeDir.path,
        version: '1.2.3',
        binaryMarker: 'existing-managed',
        libMarker: 'existing-lib',
        includeBinary: true,
        includeLib: true,
      );

      final result = await _runWrapperProcess(
        packageRoot: wrapperRoot,
        homePath: homeDir.path,
        args: const ['-f'],
      );

      expect(result.exitCode, equals(0), reason: '${result.stdout}\n${result.stderr}');
      // A no-op would have kept 'existing-managed'; --force reinstalls the payload.
      final recordPath = p.join(homeDir.path, 'record.json');
      final directRun = await _runManagedBinary(
        homePath: homeDir.path,
        args: const ['status'],
        environment: {'SESORI_BRIDGE_RECORD_PATH': recordPath},
      );
      expect(directRun.exitCode, equals(0), reason: '${directRun.stdout}\n${directRun.stderr}');
      final recorded = await _readRecordedInvocation(recordPath: recordPath);
      expect(recorded['marker'], equals('payload-runtime'));
    });

    test('--help prints usage and exits 0 without installing', () async {
      final wrapperRoot = await _createWrapperFixture();
      final homeDir = await Directory.systemTemp.createTemp('npm-wrapper-home-');
      addTearDown(() => homeDir.delete(recursive: true));

      await _createPlatformPayload(
        wrapperRoot: wrapperRoot,
        version: '1.2.3',
        binaryMarker: 'payload-runtime',
        libMarker: 'payload-lib',
      );

      final result = await _runWrapperProcess(
        packageRoot: wrapperRoot,
        homePath: homeDir.path,
        args: const ['--help'],
      );

      expect(result.exitCode, equals(0), reason: '${result.stdout}\n${result.stderr}');
      expect(result.stdout, contains('Usage: npx @sesori/bridge'));
      expect(result.stdout, contains('--force'));
      // No install happened: the managed runtime was never created.
      expect(File(_managedBinaryPath(homePath: homeDir.path)).existsSync(), isFalse);
    });

    test('rejects unknown options with usage and a non-zero exit', () async {
      final wrapperRoot = await _createWrapperFixture();
      final homeDir = await Directory.systemTemp.createTemp('npm-wrapper-home-');
      addTearDown(() => homeDir.delete(recursive: true));

      await _createPlatformPayload(
        wrapperRoot: wrapperRoot,
        version: '1.2.3',
        binaryMarker: 'payload-runtime',
        libMarker: 'payload-lib',
      );

      final result = await _runWrapperProcess(
        packageRoot: wrapperRoot,
        homePath: homeDir.path,
        args: const ['--bogus'],
      );

      expect(result.exitCode, equals(1));
      expect(result.stderr, contains('Unknown option: --bogus'));
      expect(result.stderr, contains('Usage: npx @sesori/bridge'));
      // Nothing was installed.
      expect(File(_managedBinaryPath(homePath: homeDir.path)).existsSync(), isFalse);
    });

    group("the bridge's data in the install root", () {
      late Directory wrapperRoot;
      late Directory homeDir;

      setUp(() async {
        wrapperRoot = await _createWrapperFixture();
        homeDir = await Directory.systemTemp.createTemp('npm-wrapper-home-');
        addTearDown(() => homeDir.delete(recursive: true));
        await _createPlatformPayload(
          wrapperRoot: wrapperRoot,
          version: '1.2.3',
          binaryMarker: 'payload-runtime',
          libMarker: 'payload-lib',
        );
        await _seedBridgeData(homePath: homeDir.path);
      });

      Future<void> seedRuntime({required String version}) => _seedManagedRuntime(
        homePath: homeDir.path,
        version: version,
        binaryMarker: 'older-managed',
        libMarker: 'older-lib',
        includeBinary: true,
        includeLib: true,
      );

      void expectNewRuntime() {
        final runtime = _readRuntime(homePath: homeDir.path);
        expect(runtime['binary'], contains('payload-runtime'));
        expect(runtime['lib'], equals('payload-lib'));
        expect(runtime['manifest'], contains('1.2.3'));
      }

      for (final (:name, :installedVersion, :args) in const [
        (name: 'a first install', installedVersion: null, args: <String>[]),
        (name: 'an update', installedVersion: '1.0.0', args: <String>[]),
        (name: '--force', installedVersion: '9.9.9', args: ['--force']),
      ]) {
        test('survives $name', () async {
          if (installedVersion != null) await seedRuntime(version: installedVersion);

          final result = await _runWrapperProcess(packageRoot: wrapperRoot, homePath: homeDir.path, args: args);

          expect(result.exitCode, equals(0), reason: '${result.stdout}\n${result.stderr}');
          expectNewRuntime();
          _expectOnlyRuntimeAndBridgeData(homePath: homeDir.path);
        });
      }

      test('survives a swap that fails halfway, which restores the old runtime', () async {
        await seedRuntime(version: '1.0.0');
        final before = _readRuntime(homePath: homeDir.path);

        final result = await _runWrapperProcess(
          packageRoot: wrapperRoot,
          homePath: homeDir.path,
          environment: await _interruptSwap(directory: wrapperRoot, action: 'throw new Error("rename refused");'),
        );

        expect(result.exitCode, equals(1));
        expect(result.stderr, contains('rename refused'));
        expect(_readRuntime(homePath: homeDir.path), equals(before));
        _expectOnlyRuntimeAndBridgeData(homePath: homeDir.path);
      });

      for (final (:installedVersion, :args) in const [
        (installedVersion: '1.0.0', args: <String>[]),
        (installedVersion: '9.9.9', args: ['--force']),
      ]) {
        test('survives a swap over $installedVersion killed halfway, which the next run repairs', () async {
          await seedRuntime(version: installedVersion);
          final killed = await _runWrapperProcess(
            packageRoot: wrapperRoot,
            homePath: homeDir.path,
            args: args,
            environment: await _interruptSwap(directory: wrapperRoot, action: 'process.kill(process.pid, "SIGKILL");'),
          );
          expect(killed.exitCode, isNot(0));
          expect(_readRuntime(homePath: homeDir.path)['binary'], contains('payload-runtime'));
          expect(_readRuntime(homePath: homeDir.path)['lib'], isNull);
          // As after a kill between the two renames of `lib`, when only the old one is there.
          await Directory(
            p.join(_managedInstallRoot(homePath: homeDir.path), '.sesori-backup', 'lib'),
          ).rename(p.join(_managedInstallRoot(homePath: homeDir.path), 'lib'));

          final result = await _runWrapperProcess(
            packageRoot: wrapperRoot,
            homePath: homeDir.path,
            // The killed install leaves its lock behind.
            environment: const {'SESORI_BRIDGE_TEST_BOOTSTRAP_LOCK_STALE_MS': '200'},
          );

          expect(result.exitCode, equals(0), reason: '${result.stdout}\n${result.stderr}');
          expectNewRuntime();
          _expectOnlyRuntimeAndBridgeData(homePath: homeDir.path);
        });
      }

      test('reports a finished install as finished when its leftovers cannot be deleted', () async {
        await seedRuntime(version: '1.0.0');
        final hook = File(p.join(wrapperRoot.path, 'refuse.js'));
        await hook.writeAsString('''
const fs = require("fs");
const remove = fs.rmSync;
fs.rmSync = function (target) {
  if (String(target).endsWith(".sesori-backup") && fs.existsSync(target)) throw new Error("delete refused");
  return remove.apply(fs, arguments);
};
''');

        final result = await _runWrapperProcess(
          packageRoot: wrapperRoot,
          homePath: homeDir.path,
          environment: {'NODE_OPTIONS': '--require ${hook.path.replaceAll(r'\', '/')}'},
        );

        expect(result.exitCode, equals(0), reason: '${result.stdout}\n${result.stderr}');
        expectNewRuntime();
      });
    });

    test('fails closed on managed install write failure', () async {
      final wrapperRoot = await _createWrapperFixture();
      final homeDir = await Directory.systemTemp.createTemp('npm-wrapper-home-');
      addTearDown(() => homeDir.delete(recursive: true));
      final recordPath = p.join(homeDir.path, 'record.json');

      await _createPlatformPayload(
        wrapperRoot: wrapperRoot,
        version: '1.2.3',
        binaryMarker: 'payload-runtime',
        libMarker: 'payload-lib',
      );

      final result = await _runWrapperProcess(
        packageRoot: wrapperRoot,
        homePath: homeDir.path,
        environment: {
          'SESORI_BRIDGE_TEST_WRITE_FAIL': '1',
        },
      );

      expect(result.exitCode, equals(1));
      expect(result.stderr, contains('Failed to install the managed runtime'));
      expect(result.stderr, contains('Refusing to run runtime binaries from npm-owned paths'));
      expect(result.stderr, contains('Run `npx @sesori/bridge --force` to replace the managed runtime'));
      expect(Directory(_bootstrapLockPath(homePath: homeDir.path)).existsSync(), isFalse);
      expect(File(recordPath).existsSync(), isFalse);
    });

    test('warns and continues when PATH persistence fails', () async {
      final wrapperRoot = await _createWrapperFixture();
      final homeDir = await Directory.systemTemp.createTemp('npm-wrapper-home-');
      addTearDown(() => homeDir.delete(recursive: true));
      final recordPath = p.join(homeDir.path, 'record.json');

      await _createPlatformPayload(
        wrapperRoot: wrapperRoot,
        version: '1.2.3',
        binaryMarker: 'payload-runtime',
        libMarker: 'payload-lib',
      );
      await File(p.join(homeDir.path, '.config')).writeAsString('not-a-directory');

      final result = await _runWrapperProcess(
        packageRoot: wrapperRoot,
        homePath: homeDir.path,
        environment: {
          'SHELL': '/usr/bin/fish',
        },
      );

      expect(result.exitCode, equals(0), reason: '${result.stdout}\n${result.stderr}');
      expect(result.stderr, contains('Failed to persist the managed command path'));
      expect(result.stderr, contains('The managed runtime is installed, but you may need to add it to PATH manually.'));
      expect(result.stdout, contains('~/.local/bin/sesori-bridge'));
      expect(result.stdout, isNot(contains('In new terminal windows')));
      final directRun = await _runManagedBinary(
        homePath: homeDir.path,
        args: ['status'],
        environment: {'SESORI_BRIDGE_RECORD_PATH': recordPath},
      );
      expect(directRun.exitCode, equals(0), reason: '${directRun.stdout}\n${directRun.stderr}');
      final recorded = await _readRecordedInvocation(recordPath: recordPath);
      expect(recorded['marker'], equals('payload-runtime'));
    });

    test('does not report a link it could not make', () async {
      final wrapperRoot = await _createWrapperFixture();
      final homeDir = await Directory.systemTemp.createTemp('npm-wrapper-home-');
      addTearDown(() => homeDir.delete(recursive: true));
      await _createPlatformPayload(
        wrapperRoot: wrapperRoot,
        version: '1.2.3',
        binaryMarker: 'payload-runtime',
        libMarker: 'payload-lib',
      );
      // A folder in the link's place.
      await Directory(p.join(homeDir.path, '.local', 'bin', 'sesori-bridge')).create(recursive: true);

      final result = await _runWrapperProcess(
        packageRoot: wrapperRoot,
        homePath: homeDir.path,
        environment: {'SHELL': '/bin/bash'},
      );

      expect(result.exitCode, equals(0), reason: '${result.stdout}\n${result.stderr}');
      expect(result.stderr, contains('Failed to create symlink'));
      expect(result.stdout, isNot(contains('Linked')));
    });

    test('managed runtime stays runnable after the npm package is removed', () async {
      final wrapperRoot = await _createWrapperFixture();
      final homeDir = await Directory.systemTemp.createTemp('npm-wrapper-home-');
      addTearDown(() => homeDir.delete(recursive: true));
      final directRecordPath = p.join(homeDir.path, 'direct-record.json');

      await _createPlatformPayload(
        wrapperRoot: wrapperRoot,
        version: '1.2.3',
        binaryMarker: 'payload-runtime',
        libMarker: 'payload-lib',
      );

      final bootstrapResult = await _runWrapperProcess(
        packageRoot: wrapperRoot,
        homePath: homeDir.path,
      );
      expect(bootstrapResult.exitCode, equals(0), reason: '${bootstrapResult.stdout}\n${bootstrapResult.stderr}');

      await Directory(p.join(wrapperRoot.path, 'node_modules')).delete(recursive: true);
      final managedBinary = _managedBinaryPath(homePath: homeDir.path);
      final directRun = await Process.run(
        managedBinary,
        ['after-npm-removal'],
        environment: {
          'HOME': homeDir.path,
          if (Platform.isWindows) 'LOCALAPPDATA': p.join(homeDir.path, 'AppData', 'Local'),
          'SESORI_BRIDGE_RECORD_PATH': directRecordPath,
        },
      );

      expect(directRun.exitCode, equals(0), reason: '${directRun.stdout}\n${directRun.stderr}');
      final recorded = await _readRecordedInvocation(recordPath: directRecordPath);
      expect(recorded['marker'], equals('payload-runtime'));
      expect(recorded['args'], equals(['after-npm-removal']));
      expect(recorded['libMarker'], equals('payload-lib'));
    });

    test('direct execution of package payload binary fails with guidance', () async {
      final wrapperRoot = await _createWrapperFixture();
      final homeDir = await Directory.systemTemp.createTemp('npm-wrapper-home-');
      addTearDown(() => homeDir.delete(recursive: true));

      await _createPlatformPayload(
        wrapperRoot: wrapperRoot,
        version: '1.2.3',
        binaryMarker: 'payload-runtime',
        libMarker: 'payload-lib',
      );

      final packageName = _currentPlatformPackage();
      final packageDir = Directory(
        p.joinAll([wrapperRoot.path, 'node_modules', ...packageName.split('/')]),
      );
      final directBinary = p.join(
        packageDir.path,
        'lib',
        'runtime',
        'bin',
        Platform.isWindows ? 'sesori-bridge.exe' : 'sesori-bridge',
      );

      final result = await Process.run(
        directBinary,
        ['status'],
        environment: {
          'HOME': homeDir.path,
          if (Platform.isWindows) 'LOCALAPPDATA': p.join(homeDir.path, 'AppData', 'Local'),
        },
      );

      expect(result.exitCode, equals(1));
      expect(
        result.stderr,
        contains('Direct execution from npm-owned package payloads is unsupported'),
      );
      expect(result.stderr, contains('Run `npx @sesori/bridge`'));
      expect(result.stderr, contains('then use `sesori-bridge` from your PATH'));
    });

    test('concurrent bootstrap attempts share a managed install lock', () async {
      final wrapperRoot = await _createWrapperFixture();
      final homeDir = await Directory.systemTemp.createTemp('npm-wrapper-home-');
      addTearDown(() => homeDir.delete(recursive: true));
      final installCounterPath = p.join(homeDir.path, 'install-count.txt');

      await _createPlatformPayload(
        wrapperRoot: wrapperRoot,
        version: '1.2.3',
        binaryMarker: 'payload-runtime',
        libMarker: 'payload-lib',
      );

      final firstProcess = await _startWrapperProcess(
        packageRoot: wrapperRoot,
        homePath: homeDir.path,
        environment: {
          'SESORI_BRIDGE_TEST_BOOTSTRAP_HOLD_MS': '800',
          'SESORI_BRIDGE_TEST_INSTALL_COUNTER_PATH': installCounterPath,
        },
      );

      await Future<void>.delayed(const Duration(milliseconds: 150));

      final secondProcess = await _startWrapperProcess(
        packageRoot: wrapperRoot,
        homePath: homeDir.path,
        environment: {
          'SESORI_BRIDGE_TEST_INSTALL_COUNTER_PATH': installCounterPath,
        },
      );

      final firstResult = await _waitForProcess(firstProcess);
      final secondResult = await _waitForProcess(secondProcess);

      expect(firstResult.exitCode, equals(0), reason: '${firstResult.stdout}\n${firstResult.stderr}');
      expect(secondResult.exitCode, equals(0), reason: '${secondResult.stdout}\n${secondResult.stderr}');
      expect(
        secondResult.stderr,
        contains('Another bootstrap is already in progress. Waiting for the managed install lock'),
      );
      expect(await File(installCounterPath).readAsString(), equals('1'));
      expect(File(_managedBinaryPath(homePath: homeDir.path)).existsSync(), isTrue);
    });

    test('active bootstrap holder is not evicted after crossing the stale threshold', () async {
      final wrapperRoot = await _createWrapperFixture();
      final homeDir = await Directory.systemTemp.createTemp('npm-wrapper-home-');
      addTearDown(() => homeDir.delete(recursive: true));
      final installCounterPath = p.join(homeDir.path, 'install-count.txt');

      await _createPlatformPayload(
        wrapperRoot: wrapperRoot,
        version: '1.2.3',
        binaryMarker: 'payload-runtime',
        libMarker: 'payload-lib',
      );

      final firstProcess = await _startWrapperProcess(
        packageRoot: wrapperRoot,
        homePath: homeDir.path,
        environment: {
          'SESORI_BRIDGE_TEST_BOOTSTRAP_HOLD_MS': '1200',
          'SESORI_BRIDGE_TEST_BOOTSTRAP_LOCK_STALE_MS': '300',
          'SESORI_BRIDGE_TEST_INSTALL_COUNTER_PATH': installCounterPath,
        },
      );

      await Future<void>.delayed(const Duration(milliseconds: 500));

      final secondProcess = await _startWrapperProcess(
        packageRoot: wrapperRoot,
        homePath: homeDir.path,
        environment: {
          'SESORI_BRIDGE_TEST_BOOTSTRAP_LOCK_STALE_MS': '300',
          'SESORI_BRIDGE_TEST_INSTALL_COUNTER_PATH': installCounterPath,
        },
      );

      final firstResult = await _waitForProcess(firstProcess);
      final secondResult = await _waitForProcess(secondProcess);

      expect(firstResult.exitCode, equals(0), reason: '${firstResult.stdout}\n${firstResult.stderr}');
      expect(secondResult.exitCode, equals(0), reason: '${secondResult.stdout}\n${secondResult.stderr}');
      expect(
        secondResult.stderr,
        contains('Another bootstrap is already in progress. Waiting for the managed install lock'),
      );
      expect(await File(installCounterPath).readAsString(), equals('1'));
      expect(File(_managedBinaryPath(homePath: homeDir.path)).existsSync(), isTrue);
    });

    test('stale abandoned bootstrap locks are reclaimed', () async {
      final wrapperRoot = await _createWrapperFixture();
      final homeDir = await Directory.systemTemp.createTemp('npm-wrapper-home-');
      addTearDown(() => homeDir.delete(recursive: true));
      final recordPath = p.join(homeDir.path, 'record.json');
      final lockDir = Directory(_bootstrapLockPath(homePath: homeDir.path));
      final ownerFile = File(p.join(lockDir.path, 'owner.json'));
      final heartbeatFile = File(p.join(lockDir.path, 'heartbeat'));

      await _createPlatformPayload(
        wrapperRoot: wrapperRoot,
        version: '1.2.3',
        binaryMarker: 'payload-runtime',
        libMarker: 'payload-lib',
      );
      await lockDir.create(recursive: true);
      await ownerFile.writeAsString(jsonEncode({'pid': 999999, 'createdAt': '2026-04-14T00:00:00.000Z'}));
      await heartbeatFile.writeAsString('stale');
      final staleTime = DateTime.now().subtract(const Duration(seconds: 5));
      ownerFile.setLastModifiedSync(staleTime);
      heartbeatFile.setLastModifiedSync(staleTime);

      final result = await _runWrapperProcess(
        packageRoot: wrapperRoot,
        homePath: homeDir.path,
        environment: {
          'SESORI_BRIDGE_TEST_BOOTSTRAP_LOCK_STALE_MS': '200',
          'SESORI_BRIDGE_TEST_BOOTSTRAP_LOCK_TIMEOUT_MS': '2000',
        },
      );

      expect(result.exitCode, equals(0), reason: '${result.stdout}\n${result.stderr}');
      final directRun = await _runManagedBinary(
        homePath: homeDir.path,
        args: ['status'],
        environment: {'SESORI_BRIDGE_RECORD_PATH': recordPath},
      );
      expect(directRun.exitCode, equals(0), reason: '${directRun.stdout}\n${directRun.stderr}');
      final recorded = await _readRecordedInvocation(recordPath: recordPath);
      expect(recorded['marker'], equals('payload-runtime'));
      expect(recorded['executedPath'], equals(_managedBinaryPath(homePath: homeDir.path)));
      expect(lockDir.existsSync(), isFalse);
    });
  });

  group('ui.js', () {
    // Drives lib/ui.js directly with an in-memory capture stream and an explicit
    // env, so we can assert the shared visual spec's degradation behavior without
    // a real terminal. Matches the install.sh color/no-color/ASCII tests.
    final uiPath = p.join(_wrapperPackageRoot(), 'lib', 'ui.js');

    Future<String> renderUi({required Map<String, String> env}) async {
      final result = await _runNodeHarness(
        source:
            '''
const ui = require(${jsonEncode(uiPath)});
const chunks = [];
const stream = { isTTY: true, write(s) { chunks.push(String(s)); } };
const env = ${jsonEncode(env)};
const u = new ui.Ui({ stream, errStream: stream, env });
u.banner();
u.summary("darwin/arm64", "v1.2.3");
u.step(1, "Downloading release");
u.ok("Downloaded sesori-bridge-macos-arm64.tar.gz");
u.completion({ version: "1.2.3", location: "~/.local/share/sesori", newTerminals: "required" });
process.stdout.write(JSON.stringify({ out: chunks.join("") }));
''',
      );
      expect(result.exitCode, equals(0), reason: '${result.stdout}\n${result.stderr}');
      final decoded = jsonDecode((result.stdout as String).trim()) as Map<String, dynamic>;
      return decoded['out'] as String;
    }

    test('emits ANSI color and Unicode glyphs under FORCE_COLOR + UTF-8', () async {
      final out = await renderUi(env: {'FORCE_COLOR': '1', 'LANG': 'en_US.UTF-8'});
      // Brand-blue step counter and green check escapes.
      expect(out, contains('\u001b[38;5;39m[1/4]'));
      expect(out, contains('\u001b[38;5;42m'));
      // Unicode wordmark + check glyph + box-drawing.
      expect(out, contains('\u2588'));
      expect(out, contains('\u2713'));
      expect(out, contains('\u250c'));
      expect(out, contains('Installing the Sesori Bridge'));
      expect(out, contains('Start the bridge'));
    });

    test('suppresses ANSI escapes under NO_COLOR', () async {
      final out = await renderUi(env: {'NO_COLOR': '1', 'LANG': 'en_US.UTF-8'});
      // Windows, where the command works only in a new terminal.
      expect(out, contains('In a new terminal window, run:'));
      expect(out, isNot(contains('\u001b[')));
      expect(out, contains('[1/4] Downloading release'));
      expect(out, contains('Next steps'));
    });

    test('suppresses ANSI escapes under FORCE_COLOR=0 and FORCE_COLOR=false on a terminal', () async {
      for (final value in ['0', 'false']) {
        final out = await renderUi(env: {'FORCE_COLOR': value, 'TERM': 'xterm-256color', 'LANG': 'en_US.UTF-8'});
        expect(out, isNot(contains('\u001b[')), reason: 'FORCE_COLOR=$value');
        expect(out, contains('Downloading release'));
      }
    });

    test('falls back to ASCII glyphs in a non-UTF-8 locale', () async {
      final out = await renderUi(env: {'FORCE_COLOR': '1', 'LANG': 'C', 'LC_ALL': 'C'});
      // ASCII success marker + ASCII box, no Unicode block/check chars.
      expect(out, contains('[OK]'));
      expect(out, contains('+--'));
      expect(out, isNot(contains('\u2713')));
      expect(out, isNot(contains('\u2588')));
    });

    test('keeps a long runnable command intact (printed below the box, not truncated)', () async {
      const longCommand = '/var/folders/very/long/managed/path/.local/share/sesori/bin/sesori-bridge status --verbose';
      final result = await _runNodeHarness(
        source:
            '''
const ui = require(${jsonEncode(uiPath)});
const chunks = [];
const stream = { isTTY: true, write(s) { chunks.push(String(s)); } };
const u = new ui.Ui({ stream, errStream: stream, env: { FORCE_COLOR: '1', LANG: 'en_US.UTF-8' } });
u.completion({ version: "1.2.3", location: "x", newTerminals: null, command: ${jsonEncode(longCommand)} });
process.stdout.write(JSON.stringify({ out: chunks.join("") }));
''',
      );
      expect(result.exitCode, equals(0), reason: '${result.stdout}\n${result.stderr}');
      final out = (jsonDecode((result.stdout as String).trim()) as Map<String, dynamic>)['out'] as String;
      // The full command appears verbatim (copy/paste-able) and is never ellipsized.
      expect(out, contains(longCommand));
      expect(out, isNot(contains('\u2026')));
    });
  });
}
