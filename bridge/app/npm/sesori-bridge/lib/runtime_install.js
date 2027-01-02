"use strict";

var child_process = require("child_process");
var fs = require("fs");
var os = require("os");
var path = require("path");
var ui = require("./ui").shared();

function fail(message) {
  console.error(message);
  process.exit(1);
}

function stripUtf8Bom(value) {
  return typeof value === "string" && value.charCodeAt(0) === 0xFEFF ? value.slice(1) : value;
}

function readJson(filePath) { return JSON.parse(stripUtf8Bom(fs.readFileSync(filePath, "utf8"))); }
function exists(filePath) { return fs.existsSync(filePath); }

function managedInstallRoot() {
  if (process.platform === "win32") {
    var localAppData = process.env.LOCALAPPDATA;
    if (!localAppData) {
      fail("sesori-bridge: LOCALAPPDATA must be set to bootstrap the managed runtime.");
    }
    return path.join(localAppData, "sesori");
  }
  var home = process.env.HOME;
  if (!home) {
    fail("sesori-bridge: HOME must be set to bootstrap the managed runtime.");
  }
  return path.join(home, ".local", "share", "sesori");
}

function managedBinaryPath(installRoot) {
  return path.join(installRoot, "bin", process.platform === "win32" ? "sesori-bridge.exe" : "sesori-bridge");
}

function managedManifestPath(installRoot) { return path.join(installRoot, ".managed-runtime.json"); }
function managedLibPath(installRoot) { return path.join(installRoot, "lib"); }

function isManagedRuntimeReady(installRoot) {
  return exists(managedBinaryPath(installRoot)) && exists(managedLibPath(installRoot));
}

function readManagedVersion(installRoot) {
  var manifestPath = managedManifestPath(installRoot);
  if (!exists(manifestPath)) {
    return null;
  }
  try {
    var manifest = readJson(manifestPath);
    return typeof manifest.version === "string" ? manifest.version : null;
  } catch (_) {
    return null;
  }
}

function splitVersion(version) {
  var index = version.indexOf("-");
  return {
    core: index === -1 ? version : version.slice(0, index),
    prerelease: index === -1 ? null : version.slice(index + 1),
  };
}

function parseCore(version) {
  return splitVersion(version).core.split(".").map(function(part) { return Number(part); });
}

function compareVersions(left, right) {
  var leftParts = parseCore(left);
  var rightParts = parseCore(right);
  var length = Math.max(leftParts.length, rightParts.length);
  for (var i = 0; i < length; i++) {
    var leftValue = leftParts[i] || 0;
    var rightValue = rightParts[i] || 0;
    if (leftValue !== rightValue) {
      return leftValue > rightValue ? 1 : -1;
    }
  }
  var leftPre = splitVersion(left).prerelease;
  var rightPre = splitVersion(right).prerelease;
  if (leftPre === rightPre) { return 0; }
  if (leftPre === null) { return 1; }
  if (rightPre === null) { return -1; }
  return leftPre > rightPre ? 1 : -1;
}

function removeRecursive(filePath) {
  fs.rmSync(filePath, { force: true, recursive: true });
}

function copyRecursive(sourcePath, targetPath) {
  var stat = fs.statSync(sourcePath);
  if (stat.isDirectory()) {
    fs.mkdirSync(targetPath, { recursive: true });
    fs.readdirSync(sourcePath).forEach(function(entry) {
      copyRecursive(path.join(sourcePath, entry), path.join(targetPath, entry));
    });
    return;
  }
  fs.mkdirSync(path.dirname(targetPath), { recursive: true });
  fs.copyFileSync(sourcePath, targetPath);
  fs.chmodSync(targetPath, stat.mode);
}

function packageRootFor(pkgName) {
  var packageRoot;
  try {
    packageRoot = path.dirname(require.resolve(pkgName + "/package.json"));
  } catch (_) {
    return null;
  }
  return packageRoot;
}

function payloadFromPackageRoot(packageRoot) {
  var manifest = readJson(path.join(packageRoot, "package.json"));
  return {
    runtimeBundlePath: path.join(
      packageRoot,
      manifest.sesoriBridge && manifest.sesoriBridge.runtimeBundlePath
        ? manifest.sesoriBridge.runtimeBundlePath
        : path.join("lib", "runtime")
    ),
    version: manifest.version,
  };
}

function resolvePayload(pkgName) {
  var packageRoot = packageRootFor(pkgName);
  if (!packageRoot) {
    fail(
      "sesori-bridge: Failed to find platform package '" + pkgName + "'.\n" +
      "Try installing it manually:\n  npm install " + pkgName
    );
  }
  return payloadFromPackageRoot(packageRoot);
}

function tryResolvePayload(pkgName) {
  var packageRoot = packageRootFor(pkgName);
  if (!packageRoot) {
    return null;
  }
  return payloadFromPackageRoot(packageRoot);
}

function writeManagedManifest(installRoot, version) {
  fs.writeFileSync(managedManifestPath(installRoot), JSON.stringify({ version: version }) + os.EOL, "utf8");
}

// Whether `sesori-bridge` is linked. Windows needs no link, only the PATH entry.
function createManagedSymlink(installRoot) {
  if (process.platform === "win32") {
    return true;
  }
  var home = process.env.HOME;
  if (!home) {
    return false;
  }
  var binaryPath = managedBinaryPath(installRoot);
  var symlinkDir = path.join(home, ".local", "bin");
  var symlinkPath = path.join(symlinkDir, "sesori-bridge");

  try {
    fs.mkdirSync(symlinkDir, { recursive: true });
    try {
      fs.unlinkSync(symlinkPath);
    } catch (_) {
    }
    fs.symlinkSync(binaryPath, symlinkPath);
    return true;
  } catch (error) {
    ui.warn("Failed to create symlink at " + symlinkPath + ".");
    ui.hint("You may need to add " + path.dirname(binaryPath) + " to PATH manually.");
    return false;
  }
}

function stripMacOSAttributes(installRoot) {
  if (process.platform !== "darwin") {
    return;
  }
  var attrs = ["com.apple.quarantine", "com.apple.provenance"];
  attrs.forEach(function(attr) {
    try {
      child_process.execFileSync("xattr", ["-dr", attr, installRoot], { stdio: "pipe" });
    } catch (error) {
      ui.warn("Failed to strip " + attr + " from " + installRoot + ": " + error.message);
    }
  });
}

// Leftovers harm nothing, and the next install clears them. So failing to delete
// them, as a virus scanner can cause on Windows, must not change the outcome.
function tryRemoveRecursive(filePath) {
  try { removeRecursive(filePath); } catch (_) {}
}

// The install root is also the bridge's data directory: its sign-in and database
// live beside the runtime. Only the payload's own entries may be replaced there.
function installManagedRuntime(payload, installRoot, options) {
  // Fixed names: the bootstrap lock allows one install at a time, and the next
  // one clears what a killed install left here.
  var stageRoot = path.join(installRoot, ".sesori-stage");
  var backupRoot = path.join(installRoot, ".sesori-backup");
  var manifestPath = managedManifestPath(installRoot);
  var manifestBackupPath = managedManifestPath(backupRoot);
  var started = [];
  removeRecursive(stageRoot);
  removeRecursive(backupRoot);
  try {
    copyRecursive(payload.runtimeBundlePath, stageRoot);
    writeManagedManifest(stageRoot, payload.version);
    if (!isManagedRuntimeReady(stageRoot)) {
      throw new Error("Bootstrap payload is incomplete. Expected lib/runtime/{bin,lib}.");
    }
    if (options && typeof options.beforeInstallSwap === "function") {
      options.beforeInstallSwap();
    }
    fs.mkdirSync(backupRoot);
    // The manifest leaves first and arrives last, so a killed swap claims no
    // version and the next run installs again.
    if (exists(manifestPath)) {
      fs.renameSync(manifestPath, manifestBackupPath);
    }
    fs.readdirSync(stageRoot).forEach(function(entry) {
      if (entry === path.basename(manifestPath)) { return; }
      var target = path.join(installRoot, entry);
      if (exists(target)) {
        fs.renameSync(target, path.join(backupRoot, entry));
      }
      started.push(entry);
      fs.renameSync(path.join(stageRoot, entry), target);
    });
    fs.renameSync(managedManifestPath(stageRoot), manifestPath);
  } catch (error) {
    started.forEach(function(entry) {
      var target = path.join(installRoot, entry);
      var backup = path.join(backupRoot, entry);
      removeRecursive(target);
      if (exists(backup)) {
        fs.renameSync(backup, target);
      }
    });
    if (exists(manifestBackupPath)) {
      fs.renameSync(manifestBackupPath, manifestPath);
    }
    tryRemoveRecursive(stageRoot);
    tryRemoveRecursive(backupRoot);
    throw error;
  }
  tryRemoveRecursive(stageRoot);
  tryRemoveRecursive(backupRoot);
  stripMacOSAttributes(installRoot);
}

module.exports = {
  compareVersions: compareVersions,
  createManagedSymlink: createManagedSymlink,
  installManagedRuntime: installManagedRuntime,
  managedBinaryPath: managedBinaryPath,
  managedInstallRoot: managedInstallRoot,
  readManagedVersion: readManagedVersion,
  resolvePayload: resolvePayload,
  tryResolvePayload: tryResolvePayload,
  isManagedRuntimeReady: isManagedRuntimeReady,
};
