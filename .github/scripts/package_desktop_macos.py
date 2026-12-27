"""Sign/notarize private macOS test artifacts; never publish or launch the GUI."""

import argparse
import hashlib
import json
import plistlib
import shlex
import shutil
import subprocess
import time
from enum import Enum
from pathlib import Path

from qualify_desktop import ROOT, inventory, run

ENTITLEMENTS = ROOT / "client/desktop/macos/Runner/Release.entitlements"
BRIDGE_ENTITLEMENTS = ROOT / "client/desktop/macos/Bridge.entitlements"
# Finder's layout of the installer window; its README says how to change it.
DMG_LAYOUT = ROOT / "client/desktop/macos/dmg/layout.DS_Store"
SPARKLE = Path("Contents/Frameworks/Sparkle.framework/Versions/B")
# Sparkle's nested executables, inside-out in its documented signing order.
SPARKLE_HELPERS = tuple(SPARKLE / name for name in (
    "XPCServices/Installer.xpc", "XPCServices/Downloader.xpc", "Autoupdate", "Updater.app"))
SPARKLE_DOWNLOADER = SPARKLE / "XPCServices/Downloader.xpc"


class NotaryStatus(Enum):
    ACCEPTED = "Accepted"
    INVALID = "Invalid"
    IN_PROGRESS = "In Progress"
    UNKNOWN = "Unknown"

    @classmethod
    def _missing_(cls, value):
        return cls.UNKNOWN


def execute(*, command: list[str], log: Path) -> str:
    # Authentication uses a temporary Keychain profile, never password arguments.
    with log.open("a", encoding="utf-8") as stream:
        stream.write("$ " + shlex.join(command) + "\n")
        try:
            output = run(command=command)
        except subprocess.CalledProcessError as error:
            stream.write(error.output or "")
            raise
        stream.write(output + "\n")
    return output


def signing_order(*, app: Path, arch: str) -> list[Path]:
    """Leaf native code, Sparkle's helpers, versioned frameworks, then the enclosing application."""
    entries = inventory(root=app, target_os="macos", arch=arch)
    frameworks = sorted((p for p in app.rglob("*.framework") if p.is_dir() and not p.is_symlink()),
                        key=lambda p: len(p.parts), reverse=True)
    container_executables = set()
    for framework in frameworks:
        with (framework / "Resources/Info.plist").open("rb") as stream:
            executable = plistlib.load(stream)["CFBundleExecutable"]
        container_executables.add((framework / executable).resolve())
    with (app / "Contents/Info.plist").open("rb") as stream:
        executable = plistlib.load(stream)["CFBundleExecutable"]
    container_executables.add((app / "Contents/MacOS" / executable).resolve())
    sparkle_helpers = [app / helper for helper in SPARKLE_HELPERS]
    for helper in sparkle_helpers:
        executable = helper
        if helper.suffix:  # An .xpc or .app bundle; Autoupdate is a bare executable.
            with (helper / "Contents/Info.plist").open("rb") as stream:
                executable = helper / "Contents/MacOS" / plistlib.load(stream)["CFBundleExecutable"]
        container_executables.add(executable.resolve())
    leaves = [app / row["path"] for row in entries if (app / row["path"]).resolve() not in container_executables]
    return sorted(leaves, key=lambda p: len(p.parts), reverse=True) + sparkle_helpers + frameworks + [app]


# The bridge's keychain release check (`releaseRequirement` in os_secret_storage_api.dart).
BRIDGE_RELEASE_REQUIREMENT = ('identifier "sesori-bridge" and anchor apple generic and '
                              'certificate leaf[subject.OU] = "AQNCF7663C"')


def sign_app(*, app: Path, arch: str, identity: str, keychain: Path, log: Path) -> None:
    helper = app / "Contents/Helpers/bridge/bin/bridge"
    sparkle_helpers = {app / path for path in SPARKLE_HELPERS}
    for target in signing_order(app=app, arch=arch):
        command = ["codesign", "--force", "--timestamp", "--sign", identity, "--keychain", str(keychain)]
        if target in (app, helper) or target in sparkle_helpers:
            command += ["--options", "runtime"]
        if target == app / SPARKLE_DOWNLOADER:
            command += ["--preserve-metadata=entitlements"]
        elif target == app:
            command += ["--entitlements", str(ENTITLEMENTS)]
        elif target == helper:
            # The CLI's identity, so the helper passes the bridge's keychain check.
            command += ["--identifier", "sesori-bridge", "--entitlements", str(BRIDGE_ENTITLEMENTS)]
        execute(command=command + [str(target)], log=log)


def notarize(*, artifact: Path, profile: str, keychain: Path, evidence: Path, log: Path) -> None:
    credentials = ["--keychain-profile", profile, "--keychain", str(keychain)]
    result = execute(command=["xcrun", "notarytool", "submit", str(artifact), *credentials,
                              "--wait", "--timeout", "20m", "--output-format", "json"], log=log)
    evidence.write_text(result, encoding="utf-8")
    response = json.loads(result)
    details = evidence.with_name(evidence.stem + "-details.json")
    try:
        execute(command=["xcrun", "notarytool", "log", response["id"], str(details), *credentials], log=log)
    except subprocess.CalledProcessError as error:
        # The submission result remains authoritative; retain this secondary failure in the local log.
        print(f"Could not retrieve notarization details (exit {error.returncode}); see {log}")
    if NotaryStatus(response["status"]) != NotaryStatus.ACCEPTED:
        # A rejected submission is not a failed command on every notarytool version.
        raise RuntimeError(f"Notarization {response['id']} returned {response['status']}; see {evidence}")


def verify_app(*, app: Path, arch: str, log: Path) -> dict:
    entries = inventory(root=app, target_os="macos", arch=arch)
    # Explicitly verify helper dylibs too: the bin/lib layout is not a nested app bundle.
    for row in entries:
        execute(command=["codesign", "--verify", "--strict", str(app / row["path"])], log=log)
    execute(command=["codesign", "--verify", "--deep", "--strict", str(app)], log=log)
    # Without it the helper's bridge can't keep persistent secrets in the keychain.
    execute(command=["codesign", "--verify", "-R", f"={BRIDGE_RELEASE_REQUIREMENT}",
                     str(app / "Contents/Helpers/bridge/bin/bridge")], log=log)
    execute(command=["xcrun", "stapler", "validate", str(app)], log=log)
    execute(command=["spctl", "--assess", "--type", "execute", "--verbose=2", str(app)], log=log)
    version = execute(command=[str(app / "Contents/Helpers/bridge/bin/bridge"), "--version"], log=log).strip()
    return {"binaries": entries, "helperVersion": version}


DMG_CREATE_ATTEMPTS = 3
DMG_CREATE_RETRY_SECONDS = 15
# Only this final diagnostic is retried; a busy warning before a different failure is not.
DMG_CREATE_BUSY = "hdiutil: create failed - Resource busy"


def create_dmg(*, volume: Path, dmg: Path, log: Path) -> None:
    """hdiutil on hosted runners sometimes ends with "Resource busy"; only that final failure is retried."""
    for attempt in range(1, DMG_CREATE_ATTEMPTS + 1):
        try:
            execute(command=["hdiutil", "create", "-volname", "Sesori", "-srcfolder", str(volume),
                             "-format", "UDZO", "-fs", "HFS+", str(dmg)], log=log)
            return
        except subprocess.CalledProcessError as error:
            lines = (error.output or "").strip().splitlines()
            if attempt == DMG_CREATE_ATTEMPTS or not lines or lines[-1].strip() != DMG_CREATE_BUSY:
                raise
            dmg.unlink(missing_ok=True)
            print(f"hdiutil create: resource busy, retrying ({attempt}/{DMG_CREATE_ATTEMPTS})")
            time.sleep(DMG_CREATE_RETRY_SECONDS)


def package(*, app: Path, output: Path, arch: str, identity: str, keychain: Path, profile: str) -> None:
    output.mkdir(parents=True)  # Refuse an existing destination; preserve failed output for diagnosis.
    work = output / "work"
    work.mkdir()
    log = output / "packaging.log"
    staged = work / "Sesori.app"
    execute(command=["ditto", str(app), str(staged)], log=log)
    sign_app(app=staged, arch=arch, identity=identity, keychain=keychain, log=log)
    submission = work / "notary-input.zip"
    execute(command=["ditto", "-c", "-k", "--keepParent", str(staged), str(submission)], log=log)
    notarize(artifact=submission, profile=profile, keychain=keychain,
             evidence=output / "app-notarization.json", log=log)
    execute(command=["xcrun", "stapler", "staple", str(staged)], log=log)

    # Rebuild the final ZIP only after the app carries its ticket.
    archive = output / f"Sesori-macos-{arch}.zip"
    execute(command=["ditto", "-c", "-k", "--keepParent", str(staged), str(archive)], log=log)
    volume = work / "volume"
    volume.mkdir()
    execute(command=["ditto", str(staged), str(volume / "Sesori.app")], log=log)
    (volume / "Applications").symlink_to("/Applications", target_is_directory=True)
    shutil.copyfile(DMG_LAYOUT, volume / ".DS_Store")
    dmg = output / f"Sesori-macos-{arch}.dmg"
    create_dmg(volume=volume, dmg=dmg, log=log)
    execute(command=["codesign", "--sign", identity, "--keychain", str(keychain), "--timestamp", str(dmg)], log=log)
    notarize(artifact=dmg, profile=profile, keychain=keychain,
             evidence=output / "dmg-notarization.json", log=log)
    execute(command=["xcrun", "stapler", "staple", str(dmg)], log=log)
    execute(command=["xcrun", "stapler", "validate", str(dmg)], log=log)
    execute(command=["codesign", "--verify", "--strict", str(dmg)], log=log)
    execute(command=["spctl", "--assess", "--type", "open", "--context", "context:primary-signature",
                     "--verbose=2", str(dmg)], log=log)
    execute(command=["hdiutil", "verify", str(dmg)], log=log)

    extracted = output / "verified-zip"
    execute(command=["ditto", "-x", "-k", str(archive), str(extracted)], log=log)
    zip_evidence = verify_app(app=extracted / "Sesori.app", arch=arch, log=log)
    mount = work / "mounted volume"
    mount.mkdir()
    execute(command=["hdiutil", "attach", "-readonly", "-nobrowse", "-mountpoint", str(mount), str(dmg)],
            log=log)
    try:
        dmg_evidence = verify_app(app=mount / "Sesori.app", arch=arch, log=log)
    finally:
        execute(command=["hdiutil", "detach", str(mount)], log=log)
    if dmg_evidence != zip_evidence:
        raise RuntimeError("ZIP and DMG extracted payload evidence differ")
    shutil.copyfile(extracted / "Sesori.app/Contents/Resources/desktop-bundle.json",
                    output / "desktop-bundle.json")
    digests = {}
    for artifact in (archive, dmg):
        with artifact.open("rb") as stream:
            digests[artifact.name] = hashlib.file_digest(stream, "sha256").hexdigest()
    report = {"packagerSourceSha": run(command=["git", "rev-parse", "HEAD"]).strip(), "architecture": arch,
              "artifacts": digests, "zip": zip_evidence, "dmg": dmg_evidence,
              "proofBoundary": "Signed/notarized payloads, extracted native inventory, Gatekeeper assessment and helper "
                               "version; not installed GUI, account, minimum-OS, update or public-release QA"}
    (output / "packaging.json").write_text(json.dumps(report, indent=2) + "\n", encoding="utf-8")
    print(f"Verified private native macOS/{arch} ZIP and DMG: {output}")


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--app", type=Path, required=True)
    parser.add_argument("--output", type=Path, required=True)
    parser.add_argument("--arch", choices=("x64", "arm64"), required=True)
    parser.add_argument("--identity", required=True)
    parser.add_argument("--keychain", type=Path, required=True)
    parser.add_argument("--notary-profile", required=True)
    args = parser.parse_args()
    package(app=args.app.resolve(), output=args.output.resolve(), arch=args.arch, identity=args.identity,
            keychain=args.keychain.resolve(), profile=args.notary_profile)


if __name__ == "__main__":
    main()
