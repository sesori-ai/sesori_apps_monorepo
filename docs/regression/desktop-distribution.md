# Desktop distribution and updates

## Supported behavior

Desktop Settings → General includes app-update controls, separate from bridge configuration and
supervision. macOS (Sparkle), Windows and AppImage (Velopack) builds update in place (below).
On `https://sesori.com/desktop/`, unshipped sections explicitly contain no public download; they never link private CI artifacts or infer desktop assets from Latest.
The website preserves all eight macOS/Windows channel/CPU anchors and `linux-package-managers`,
plus `<stable|internal>-linux-<x64|arm64>-<deb|rpm|appimage>` anchors. Every generated app fragment
lands on its own section; Linux preview navigation opens its channel and platform.
The repository download document is a content/anchor specification, not an alternate
user-facing destination. Source builds show development guidance; Linux packages show
package-manager guidance.

The deployed website resolves completed public macOS and Linux stable/internal
releases independently. It follows all release pages on the fixed GitHub repository
endpoint under one five-second timeout. A five-minute cache coalesces lookups and logged
failures; no credentials, background polling or persistent release pointer is used.
macOS completion requires its manifest/checksums and both native DMGs. Linux completion
requires its own marker, all four version/build-matched DEB/RPM files, both signed checksum
pairs and desktop public key. All need positive sizes and valid SHA-256 index digests.
Publishers upload each marker last; runtime discovery does not parse it, rehash installers
or verify OpenPGP. URLs use validated tags and expected filenames. A newer core-only or
other-platform release cannot replace the last completed preview for this platform.
Preview navigation stays visible beside stable downloads. Linux-only availability cannot
claim macOS notarization; preview metadata never creates stable schema/offer availability.
The preview group leaves 32px before the selector and wraps without mobile overflow.
Linux builds are not labelled experimental; the page lists their tested environments.
Linux rows describe how each package format updates. Actual-widget demo imagery
discloses native-control differences, not native account QA.

Staging accepts `--channel stable|internal` (default stable) and emits
`SESORI_DESKTOP_RELEASE_CHANNEL` beside the compiled bundle identity. Channel is
build metadata, not helper identity, persisted state or a client/bridge contract.
Malformed present metadata does not select a guessed download destination.

macOS updates through Sparkle, Windows and AppImage installs through Velopack (below), and
Linux DEB/RPM upgrades remain package-manager-owned. Closing a tray-backed window is not Quit.
A failed helper stop retains the existing refusal to Quit. Shared CLI data is not update cleanup.

In Settings, **Check for updates** shows a spinner and "Checking for updates…" while the feed is
read, then "You're up to date" or "Couldn't check for updates. Try again later." for 4 seconds;
DEB/RPM installs return to the system-updater description instead, since their check sees only the
installed bundle. Once a newer version is found, the row reads "Update found: <version>" with one
line per stage, also for a download the background check started: "Downloading…" with a spinner
while no size is known, "Downloading 12 / 47 MB" with a ring filling over a pale circle, and
"Finishing up…" while the updater verifies and unpacks it. A failed download or verification says
"Couldn't download the update. Try again later." for 4 seconds, after a check the user started.
On macOS the runner decides which of the two failed by whether Sparkle had found an update, because
Sparkle's download error (2001) also stands for a feed it couldn't fetch.
Velopack installs (Windows and AppImage) always report bytes. On macOS a check from the row or the
app menu reports bytes; the automatic check downloads in the background without a size, and so
does a check that joins it. When macOS asks for a password first and the user cancels, the row
goes back to its description. The row keeps one height through every stage. Once an update is ready, **Restart to update** cross-fades into the same row slot, so the rows above stay put; it
stays while a newer build downloads behind it.
Internal builds show the build number beside the version ("1.10.0 (build 1066)"); stable builds
show the version only. Failure signals: the row shows no progress, says
"Checking for updates…" while a package downloads, says up to date after a failed check,
or the rows jump when a stage or the restart row arrives.
A remote client's check (`check_for_updates`, see `desktop-bridge-supervision.md`) runs the same
single `check()` through the background path, so it downloads silently even with Automatic
updates off and never asks for a password; Settings and the app menu use the interactive path.

An always-on window never quits, so a ready update is also offered in the main window: a quiet
**Restart to update** button (brand-coloured icon and label) on the title line, after the
computer button and Settings, on every page. Its tooltip names the version as the Settings row
does, and page toolbars keep clear of it. It runs the same restart to update as the Settings
row: Sesori and its agents, when mid-turn or with open work, get a restart notice that continues their
work, and paused agents stay paused. While another action
locks the controls (bridge turning on or off, sign-out, launch at login change, quitting) it
greys out, and a tap shows the reason in its tooltip instead of restarting. The Settings row
answers a locked tap the same way, with the same reason. The button is absent while no update
is ready, on DEB/RPM until a new bundle is installed, and on development builds.
Every way to it here (this button, the Settings row, the tray and the macOS menu) first asks this
computer's own bridge what a restart stops (`restart_impact_request` over the control channel, at
most 5 seconds; the Settings row is busy meanwhile). When that is nothing, or the bridge is off,
Sesori restarts at once. Otherwise the window comes up with **Restart to update?**, which lists what
stops as the phone's sheet does (see `bridge-installation-and-updates.md`), with **Restart now**,
**Restart when idle** and **Cancel**; the bridge's answer also says what a waiting restart would wait
for, and with nothing to wait for **Restart when idle** is left out. A bridge that can't say gets
"Commands that are still running may stop." and no **Restart when idle**. When only one of its harnesses didn't
say what it runs, that line joins the ones that are known, and **Restart when idle** stays. While a restart waits, asked for here or on another device,
the Settings row names what it waits for, or just that it waits when the bridge couldn't say, and every
way above opens the sheet with **Cancel scheduled restart** and **Keep waiting**, also when nothing
would be lost. When the bridge drops before the click,
a notice says "Bridge disconnected", or "Couldn't cancel the scheduled restart. Try again." A restart
asked for on another device was confirmed there and asks nothing here. Quit while the bridge still
answers quits. Failure signals: a restart from the tray that ends a background command without a
question, two questions at once, or a question about the other computer the window shows.
After the restart starts the button shows a spinner (a still one with reduced motion) and "Stopping 2
agents…" (live count; "Restarting…" with none running), and page toolbars follow its new width.
The Settings row says the same, with "Sesori's agents go on after the restart. Then Sesori
installs <version> and reopens." Another click on either answers "Already restarting. Sesori reopens on
its own." in the tooltip. After the relaunch into the update, the connection pill says "Updated
to Sesori <version> · Starting the bridge…" with a spinner until the app connects or the start
ends, then "Updated to Sesori <version>" for 5 seconds. A bridge left off shows only the latter.
A connection problem keeps the pill for itself. Restart to update records the version it leaves
from; the next launch says it was updated only when it runs another version, on every engine
(Sparkle, Velopack, DEB/RPM), and clears the record. An ordinary launch, or a restart whose
update failed and reopened the same version, says nothing. A plain Quit with an update ready
records it too on Sparkle and Velopack, which install it on exit, so the next launch says
"Updated to Sesori <version>" the same way; a quit with nothing ready, or one whose updater fails
to start, records nothing.
Failure signals: the button never appears once Settings offers the restart, a page title slides
under it, a locked tap on either does nothing visible, a tap restarts without the update, the
relaunched window never says it was updated or keeps saying the bridge is starting, or an
ordinary launch says it was updated.

A phone connected to this computer's bridge can also restart into a ready update (see
`bridge-installation-and-updates.md`). That request runs the same restart to update as the
Settings row, for each install kind below.

## Linux package restart to update

After the package manager installs a new DEB/RPM bundle, the running app shows
**Restart to update** in Settings and in the tray. Restarting starts
`/usr/bin/sesori-desktop --after-update` detached, then stops the helper and quits; the
new process waits up to 90 s for the primary lock instead of activating the old instance.
If the relaunch fails, the app keeps running with its helper untouched. Failure signals:
the helper is left stopped, two primaries run, or no new instance starts.

## Velopack updates (Windows and AppImage)

Velopack installs check at startup and every 6 hours while Automatic updates is on, and on
**Check for updates**. The app fetches `releases.<channel>.json` and its `.sig` from
`https://storage.googleapis.com/sesori-ai-linux-packages/desktop-updates/k1/<channel>/<os>-<arch>/`
and verifies the Ed25519 signature over the exact feed bytes against the compiled update key.
Only a verified feed is staged, in `velopack-feed/` under the app's support directory, as
Velopack's file source. Only when Velopack finds a newer full package does the app download it
there; Velopack then copies it into its own packages directory and refuses it unless size and
SHA-256 match the feed. The app then shows **Restart to update** in Settings and the tray.
Later checks still fetch and verify the feed while an update waits: a newer build downloads and
replaces the waiting one, so a single restart reaches the latest build, and a build already
waiting is not downloaded again.
Quit stops the helper, then starts Velopack's updater silently without relaunch; Restart to
update does the same and relaunches. The updater waits for the app to exit. A failed updater
start keeps the app running on restart, restores a helper that was on, and still quits on Quit.
An unreachable, unsigned or tampered feed, or a package with a wrong SHA-256, is logged locally
and leaves the state idle, or Ready for a package already waiting, which still installs on
Restart or Quit. Velopack never applies an update at app startup.
Failure signals: an unsigned feed or wrong package is applied, a background feed failure shows
an error, a waiting package loses **Restart to update** while offline,
the helper outlives the updater, or the update applies with the app still running.

## Sparkle updates (macOS)

Sparkle checks every 6 hours while Automatic updates is on, and on **Check for updates**, from
`.../desktop-updates/k1/<channel>/macos-<arch>/appcast.xml` (the app supplies the URL), and
verifies the archive's EdDSA signature against the compiled `SUPublicEDKey` before extracting.
It never shows its own permission prompt or update window for a normal update; downloads are
silent. A downloaded update shows **Restart to update**. Once one has downloaded, Sparkle's
checks resume its waiting installer instead of reading the appcast, so a build published
meanwhile arrives with the first check after the restart (two restarts). The app menu has
**Check for Updates…** under About; it shows the main window, opens Settings on General at the
Sesori updates row and checks there, reusing a Settings window that is already open. Signed out
there is no Settings, so it shows the window and checks in the background. The item becomes
**Restart to Update** once an update has downloaded. Sparkle's own window appears only when a
background update needs the user, such as a password for a folder Sesori can't write to. Sparkle
usually holds that window back until the user leaves the app and returns, so it doesn't interrupt
them, and the row is back at **Check for updates** meanwhile. **Check now** or the app menu's item then brings the
window forward at once; a check nobody at this computer started ends without showing it. When the
user joins a background download that turns out to need a password, macOS asks for it directly.
Restart to update stops the helper, then Sparkle installs and relaunches; a plain Quit installs on
normal termination.
Every system quit (Cmd+Q, Dock Quit, logout, Sparkle's own quit request) runs the same exit as
tray Quit: the helper stops before the app exits. A quit request during a running quit is
declined at once. A failed helper stop keeps the app running and declines the quit request.
Failure signals: an unsigned or tampered archive installs, **Check now** stays on "Checking for
updates…" while Sparkle's window waits, the app menu's check opens an alert or
a second Settings window, Cmd+Q leaves the helper running,
an update prompt appears during a normal writable install, or Restart to update installs without relaunching.

## Update feed publication

`desktop-update-feed.yml` publishes the feeds the updaters read. The internal cycle
(`release-all-platforms.yml`) and production `submit-release.yml` call it per platform after
that platform's assets are public: Linux AppImage Velopack feeds after `publish-desktop-linux`,
macOS appcasts after `publish-desktop`.
Windows feeds wait for public Windows releases. A `sign` job in the main-only
`desktop-update-signing` environment is the only holder of the update key; it refuses a key
that is not the compiled public key, a feed whose version is not the release's, and a Linux set
missing a CPU. Appcast items reuse the published, digest-checked release ZIP with its EdDSA
signature and `Info.plist` versions. A separate `publish` job holds only the `linux-packages`
federation, writes nothing outside `desktop-updates/k1/<channel>/`, re-verifies every `.sig`,
uploads packages (generation-zero) before feeds and signatures, and reads every object back
over anonymous HTTPS. Channels never mix; a source without Velopack output publishes nothing.
Failure signals: an internal build in a stable feed, a feed signed by another key, an object
outside the prefix, or a feed visible before its package.

## Client storage boundary

Desktop uses the shared SQLite preferences/encrypted-value store and one native
master item. Replacement must preserve both; file sentinels alone do not prove
that secrets decrypt or local auth restores. Plaintext preference operations must
not acquire native authorization. See [client persistence](client-persistence.md).

An internal preview from before the shared-store cutover stored each value natively; it
requires explicit sign-out before replacement and one new sign-in, with no migration.
New-format N→N+1 preservation needs two shared-store builds; pre-cutover package evidence
does not prove shared-store roundtrip, cold reopen, replacement or authorization.

## Private Windows installer qualification

Manual `windows-packaging` qualification builds unsigned x64 and ARM64 per-user
installers from exact native staged bundles with Velopack's `vpk pack` (`--packId sesori-desktop`,
the compiled channel, pack version `<version>` for stable and `<version>-internal.<build>` for
internal). The `vpk` 1.2.161 tool package is pinned by SHA-256 and installed only from that
verified file. vpk's `sesori-desktop-<channel>-Setup.exe` is renamed to
`Sesori-windows-<arch>-<version>.exe`. Its full `.nupkg` and `releases.<channel>.json` are kept
as the unpublished `desktop-velopack-windows-<arch>` artifact. The package must contain the exact
staged bundle plus Velopack's updater, launcher stub, `sq.version` and the app's
`velopack_libc.dll` (from the SHA-256-pinned `velopack_libc_1.2.161.zip`), every binary native to the
target CPU (the Setup and updater included), and the Setup must embed that package.

Setup installs into `%LOCALAPPDATA%\sesori-desktop`: the bundle in `current\`, beside
`Update.exe`, a `Sesori.exe` launcher and `packages\`. It creates only the Start menu
`Sesori\Sesori` shortcut and a `sesori-desktop` uninstall entry with the app icon. An
interactive install starts Sesori when it finishes; a silent one does not. Setup, reinstall
and uninstall stop running Sesori processes under the install folder instead of refusing.
Velopack runs `sesori_desktop.exe --veloapp-<hook> <version>` at install, update and
uninstall; the Windows runner answers every hook before starting Flutter, and the uninstall
hook removes only the `Sesori` login value. Install never enables login launch. Uninstall
deletes the whole install folder; shared credentials, runtimes, databases, history and
projects outside it remain.

Isolated runner probes install silently into a temporary folder, reinstall the same version,
verify the `current\` inventory, and compare every staged relative file path and SHA-256
with it; only `sq.version` and `velopack_libc.dll` are allowed as extra files. After silent uninstall no recorded
payload, uninstall entry or login value remains, and a pre-existing login value survives
install and reinstall. They do not start the product and prove silent fixture behavior only.
Output remains private, unsigned CI evidence:
it does not establish publisher trust, SmartScreen reputation, interactive behavior,
account restoration, upgrades, or release readiness.

## Linux tray reachability

On a functioning StatusNotifier host, Linux configures the native click trigger before
publishing the menu and showing the icon. The host must receive a usable menu containing
normal Show/Quit actions; an icon alone is not reachability. Manual `openContextMenu`
is unsupported by the Linux backend and cannot substitute for exporting the menu.
GNOME without a host retains its no-tray behavior. macOS/Windows keep their existing
manual click callbacks. Adapter tests cover Linux configuration order and non-Linux
isolation; real menu/normal-Quit proof still requires fresh native signed builds.

## Private Linux package qualification and signing

Manual main-only `linux-packaging` qualification first builds unsigned DEB and RPM packages from
complete native x64 and ARM64 staged bundles. Both formats own the complete unchanged
GUI/helper payload below `/opt/sesori-desktop` plus only three system-integration files:
the `sesori-desktop` launcher, one desktop entry and the existing 512x512 application
icon. They leave the standalone `sesori-bridge` launcher untouched. Version, build,
source, OS and CPU come from the
staged identity. DEB dependencies come from `dpkg-shlibdeps`; RPM requirements come
from Fedora's native `rpmbuild` ELF scanning. Current locked Linux plugin sources are
checked for explicit dynamic loading before packaging; no guessed explicit runtime
requirement is added when those sources contain none. The one known exception is the
Flutter GTK embedder itself, which dlopens EGL and GLES through libepoxy: DEBs also
depend on `libegl1, libgles2`, and RPMs require `libEGL.so.1()(64bit)` and
`libGLESv2.so.2()(64bit)`. Without them the app aborts at first frame on clean Debian 13
and Fedora 44 with `Couldn't open libEGL.so.1` / `libGLESv2.so.2`.

The same job also builds a portable `Sesori-linux-<arch>-<version>-<build>.AppImage` from the
unchanged bundle with Velopack's `vpk pack` (`--packId sesori-desktop`, the compiled channel,
pack version `<version>` for stable and `<version>-internal.<build>` for internal). The
`vpk` 1.2.161 tool package is pinned by SHA-256 and installed only from that verified file; it
carries the static type2 AppImage runtime and Velopack's `UpdateNix`. A mismatched download
refuses. vpk generates the AppDir: the bundle in `usr/bin` beside `UpdateNix` and `sq.version`,
a shell `AppRun`, the `sesori-desktop` desktop entry (`Exec=sesori_desktop`,
`Categories=Development;Utility;`) and the existing icon, packed as a root-owned gzip squashfs.
The image is read back with `unsquashfs` at the runtime's ELF offset; its `usr/bin` must match
the staged bundle plus `lib/libvelopack_libc.so` (from the pinned library archive) exactly
and its icon the application icon. Packaging never executes it. vpk's
full `.nupkg` and `releases.<channel>.json` are kept as the unpublished
`desktop-velopack-linux-<arch>` artifact.
The AppImage is unchanged by signing and covered only by the signed checksums. It needs
host GTK 3, libsecret, EGL/GLES and glibc 2.39 or newer (the Ubuntu 24.04 build host), plus FUSE.
It installs no menu entry, and launch at login autostarts the
image file named by `APPIMAGE`, not its transient mount. Repositories serve only the DEB/RPM rows.

`linux-session` replaces the AppImage natively on Arch Linux (x64: the pinned official
image; ARM64: the Arch Linux ARM community rootfs, verified against its pinned signing key)
under a headless Plasma 6 Wayland session with the StatusNotifier host. As user `qa`
it installs the previous image at `~/Applications/Sesori.AppImage` and launches it over FUSE.
It requires a render, the mounted bundle identity and a pid-matched tray. It enables launch
at login and requires `Exec="<image>" "--hidden"`. It quits from the tray menu and requires
exit 0, unmount and no helper. It then replaces the image at the same path, relaunches
hidden, and requires `Launch at login: On` and preserved probe data. A registration naming
the transient mount fails this row.

Native Ubuntu 24.04 and Debian 13 containers install, same-version reinstall and
remove the DEB. Their official multi-architecture base-image indexes are pinned, as is
the Fedora 45 base that builds, installs, same-version reinstalls and removes the RPM
on matching native host CPUs. Package repositories and dependencies fetched by
`apt`/`dnf` remain rolling, so these pins do not claim bit-reproducible future runs.
Fixtures compare installed payload paths/hashes with staging,
require root ownership, reject maintainer scripts/scriptlets, and preserve realistic
configuration, credentials, database, runtime, attachment and project sentinels.
They never launch the GUI or helper. Same-version reinstall is not N→N+1 proof.
Container package mechanics do not establish desktop-session behavior, account
restoration, Secret Service/tray behavior, repository trust or publication.

After construction, a signing step checks the input evidence and matching identities,
adds a native RPM OpenPGP signature, and signs checksums covering the final RPM and
unchanged DEB and AppImage. The full configured primary fingerprint must match the imported key.
Only this step receives the `linux-signing` secrets. Tools install before secret
exposure; the network-disabled signing container uses a temporary private GnuPG home
and passphrase file, removes secret variables from child environments and cleans up
its agent/key material. Public-only verification must pass before fixture installation
and artifact upload. RPM fixtures enable local-package signature checking; all three
distribution fixtures verify signed checksums. Digest-only RPM verification is not
accepted as a signature. Wrong key/passphrase, changed input, altered payload and
signature failures refuse completion. No private key material enters artifacts/logs.

The final RPM digest differs from its unsigned source report; `signing.json` records
both. DEB checksums are detached artifact authentication, not an APT `InRelease`
claim. PR CI's disposable-key fixtures also check GPGV and DNF's signature-required
install/reinstall/remove flow in an isolated install root, including unsigned-RPM refusal.
Installed DEB/RPM packages register their compiled channel's signed repository
(`sesori.list` with its key, or `sesori.repo` with its key). The native fixtures
verify those files byte for byte and require that the registered key has the
fingerprints of the key that signed the package checksums (and, for RPM, the package
itself). Removal deletes the files. Failure signal: a downloaded package that never
receives updates, or a second Sesori APT source with a different `signed-by` value.
Expected, not a failure: `apt update` errors on the stable source only between the
first stable release going public and its repository publication minutes later.
Main-only native runs establish production-key access separately. These fixtures do
not run the real application. Historical unsigned package runs remain unsigned
proof; new tooling alone does not relabel them. Public repositories and
N→N+1/desktop-session checks remain separate from internal-preview publication.
The manual workflow's build number is not the shared release sequence.
See [key setup and backup guidance](../desktop/linux-signing.md).

## Signed Linux repository preparation

`build_linux_repository.py` consumes a prepared desktop release, not unqualified build
outputs. It authenticates both signed checksum inventories against the separately
pinned primary, verifies all four package digests and DEB/RPM identity headers, and
requires native RPM signatures. Repository generation never modifies package bytes.
`apt-ftparchive` supplies both CPU indexes and `createrepo_c` supplies each RPM index;
internal/stable roots stay separate. The existing temporary signing owner creates
APT `Release.gpg`/`InRelease` and RPM `repomd.xml.asc`, verifies with public material,
and removes private state before writing the completed inventory.

APT advertises only SHA-256 by-hash indexes and a UTC `Date`/`Valid-Until` window of
30 days. A correctly signed but expired APT index is refused; regenerating metadata
from the same accepted packages restores access without disabling client expiry checks.
The repository workflow supplies protected signing and weekly metadata-only refresh
for quiet channels through the same publisher. This is not a second product release cycle and
must never rebuild apps, change release completion or dispatch stores. RPM metadata
signatures do not provide APT's expiry guarantee; its filenames contain checksums.
Publishing must retain objects the current signed entrypoints reference and place
payloads/indexes before those entrypoints. Internal publication then prunes packages older
than the newest five builds of each target, so a client holding an older index gets a 404
until it refreshes. A failed prune never blocks the release, and stable packages are never
pruned. RPM's separate XML/signature update can safely refuse a concurrent refresh
rather than install unauthenticated data. This tooling does not publish or replace
compiled-identity/native qualification in release preparation.

Disposable-key APT/DNF fixtures exercise repository trust and inert package installation,
version upgrade and removal inside fresh roots, with unrelated state preserved.
Channel mismatch, absent CPUs, wrong signer, altered packages/checksums/signatures and
unverifiable metadata refuse completion. These fixtures do not establish native GUI,
account/keyring, tray, login-launch, real application upgrades or public HTTPS delivery.

## Hosted Linux repositories

`linux-repository.yml` follows each channel's newest completed public Linux release
(internal pre-releases; stable non-draft `v<X.Y.Z>`, promoted or not) and supports weekly
metadata-only refresh/manual repair. Every run refreshes every channel that has one in
independent matrix legs; a channel without a completed release (stable before its first
Linux release) is skipped and the run succeeds. Signing runs in the existing protected environment,
with tools installed first and no container network. A separate publisher uses GitHub
federation restricted to this repository, main and the named workflow; its service
account owns object access only on the dedicated package bucket, not project IAM,
Firebase, source storage or signing keys. Only that bucket receives the authorized
public-sharing exception tag; untagged resources retain their previous domain restriction.

Before any write, verify independent key trust, signed index/package references and
exact public inventory. Altering a producer inventory must not conceal modified package
or index bytes. Reject expired APT metadata, immutable conflicts and rollback from a
retried older run, each per channel; only a stable release fails on rollback. Internal,
and a channel the run did not release, keep a newer published build with a job-summary
notice instead of failing (a patch release while internal holds a newer build). The
unreleased channel's failures never block the released channel's AppImage feeds. Retain previous content, publish dependencies first and InRelease
last; verify anonymous SHA-256 delivery and do not publish the private CI inventory.

L2 covers real signed references, ordered writes, retry/failure behavior and existing
inert client fixtures. L3 requires the merged workflow's production-key/federation run,
anonymous public files and real APT/DNF refresh against HTTPS. Bucket access alone is
not repository delivery. Neither level substitutes for native desktop/account upgrades.
See [operations](../desktop/linux-repositories.md).

### Native Linux desktop sessions

`Submit Release` runs this test on its own stable packages before it publishes them, so nothing
has to be started beforehand. A failed test holds back only Linux; "Re-run failed jobs" repeats
it. A stable `Desktop Linux Release` dispatch for another run tests that run's packages first.
To test other builds, run `Desktop Native Qualification` in manual `linux-session` mode with
`packaging_run`. The older build comes from the newest retained release run on `main` that
published its Linux packages, started earlier, has a lower package version and verifies;
`previous_packaging_run` overrides it and may also name a test build.
The reusable `desktop-linux-session.yml` uses disposable native Ubuntu 24.04 x64
GNOME/Wayland without a tray host and ARM64 KDE/X11 with StatusNotifier. Automatic
PR tooling/SDK checks do not download these finite-retention inputs.
Both use real GNOME Keyring Secret Service;
this does not claim KWallet-provider coverage. Sessions use isolated runner homes and
virtual displays, not CPU emulation. No account credentials or signing/publishing
permissions are available to this workflow.

The credential-free sequence verifies original signed producer artifacts, builds nonshipping
storage probes against each corresponding source, installs the old real package, renders
its anonymous window, performs normal close/native tray Quit, then installs and exercises
the newer package. KDE identifies the app-owned StatusNotifier title, locates its visible
Plasma icon through accessibility and right-clicks it. The visible popup must belong to
that Plasma PID and advertise the native popup window type; OCR reads its actual Quit
label and bounds before a primary pointer click. Preserve the popup image and OCR output
alongside the full-screen menu capture; do not substitute fixed row coordinates.
Plasma 5.27 forwards primary icon clicks as Activate; primary-click menu opening is not
qualified by this scenario. A captured visible menu is required, not just direct DBusMenu
event delivery. Preserve the post-click capture on lookup failure for diagnosis.
Encrypted fixture values must survive replacement; login registration
must create/read/remove correctly. Inspect the captured anonymous windows before accepting
native UI evidence. A window PID or passing mocked driver test is not a rendered-app pass.
Public internal release objects roll away; QA binds to retained successful main producer
runs instead. The log names both runs. When no older retained run verifies, the test fails: it
never changes release retention or falls back to the same version.
Separately compiled signed builds from the same source may verify increasing package
versions and persistence; report that source did not change and do not claim code/schema
migration coverage from that case.

Unavailable Secret Service: after the upgrade the job stops its keyring, and a user D-Bus
service override stops it from being re-activated. The probe's encrypted read must fail
typed at `readMasterKey`, and the signed app must still render and Quit normally. After the
same keyring returns, the original value must read back unchanged. Nothing may replace,
reset or delete the encrypted row or master key while the store is absent.

Debian 13 and Fedora 45 run on the same native CPU in their digest-pinned producer images.
Each installs the previous signed package, upgrades to the current one with the distro
package manager, and checks installed identity. An ordinary user then writes encrypted
probe data through real GNOME Keyring, and the job repeats the absent-store refusal and
the later read-back. The signed app must render on Xvfb against that distro's libraries
with the store both absent and present. Removal must leave no package path or process.
The kernel and display stack are the runner's, so these rows are distro-userspace
coverage, not distro-kernel or Wayland-compositor coverage.

Login autostart: the job installs the current signed package. It enables linger and a
pre-unlocked GNOME Keyring on the user bus, because autologin cannot unlock one with a
password, and writes the exact `IoLaunchAtLogin` registration. Then it starts real
GDM (GNOME/Wayland, x64) or SDDM (Plasma/X11, ARM64) autologin. The app must start as
`--hidden` from the session's own autostart (a gnome-session app scope or a
systemd-xdg-autostart unit), inside an active `user`-class logind session of the
expected type. GNOME has no tray, so the hidden launch keeps its window visible. KDE must
register the app's tray item with no window. A session-manager logout must end the app
with no remaining Sesori process. Authenticated replacement separately proves that
signed first-run defaults write exactly that registration and that it survives the
upgrade. Helper-On restoration at OS login is not separately qualified.

Real account restoration and helper On/Off behavior are separate gates. This workflow
does not publish releases.

### Authenticated Linux replacement

Manual `linux-authenticated-upgrade-probe` in `Desktop Native Qualification` owns
`desktop-linux-authenticated-upgrade.yml`. Both caller and runtime require a main-only
manual dispatch. Use explicit `previous_packaging_run` and `packaging_run` selecting
retained successful original signed internal producers; independent primary-key trust,
byte identity and strictly increasing package versions are unchanged. There is no
signing/publication role or new approval environment. Ordinary PR checks do not execute
this credential-bearing path.

The existing repository QA email/password secrets appear only in the exercise step.
Consume/remove them before starting even the session-bus daemon; pass fixture input
through stdin, never argv, child environments or files. Native x64 GNOME/Wayland and
ARM64 KDE/X11 run serially with real GNOME Keyring. The parent also queues macOS and
Linux authenticated jobs together because they share one account/relay bridge slot.
Both jobs use the same `queue: max` concurrency group with cancellation disabled;
GitHub retains up to 100 pending jobs and rejects further arrivals rather than replacing
older waiters. Authenticated outer workflows use per-run groups so their default pending
slot cannot discard those requests. Other qualification modes keep existing cancellation.
No authenticated capture, OCR, remote desktop, raw app/bridge/auth log or home upload.
The artifact allowlist contains only bounded `result.json` and `failure.json`.
Native fixture failures add a closed `probeFailureReason` check/logout-outcome code to
the failure envelope. Match the whole phase-bound receipt; malformed or unknown receipts
map to `unexpected`, never copied text. The nonshipping fixture observes the existing
bridge repository's deletion response/error without changing requests, idempotent 404
handling or production logout ownership. A retained registration reports
`bridgeDeletionPending` if the repository operation is still awaiting a result after
local logout completes; this observes an unfinished operation, not a specific timeout
or transport cause, and adds no duplicate deadline or timer. A settled deletion error
can expose a closed unauthenticated, HTTP, invalid-response, transport or
unexpected-deletion category.
HTTP rejection receipts may add `probeHttpStatus`, a whole 100–599 integer; reject
wrong phases, appended content and malformed/out-of-range statuses. Original typed
causes and stacks remain private. Distinguish missing registration, incomplete logout,
retained registration and rejected deletion without uploading account identity, URLs,
response bodies, error messages or log excerpts. None of these diagnostics accepts a
failed cleanup, and no extra deletion request is issued.

The current qualification checkout's nonshipping fixture is compiled separately
against each candidate's locked product source/APIs, using its `AuthSession` and
desktop intent service. This is not a historical fixture from each producer, handwritten
token rows or a replacement GUI. A production transport fix requires a new signed current
producer that contains it; a newer qualification checkout against unchanged candidate
libraries cannot qualify that fix. Initial email login returns the stable `AuthUser.id`;
later phases compare that private id, not the opaque provider id or email. Identity
metadata stays inside the owned home and travels through stdin, never uploaded.
Login seeds only the older version and leaves bridge intent unset. The old signed GUI's
genuine first-run defaults must then admit On, serve the relay and write the exact login
registration that the credential-free login job boots. Every helper-On launch, including
the one after replacement, rechecks those registration bytes. Exercise signed
old GUI On then Off, normal close/native tray Quit and no orphan helper; install the
new package and, on the acceptance path, launch its signed GUI with preserved Off
**before** the fixture built against that candidate may write anything. Verify local account/Off preservation, set On and exercise
the new signed GUI's authenticated packaged helper/relay readiness and normal Quit.
Only the initial fixture may perform email login; preservation checks are local and
never refresh or reseed. Cleanup loads the existing registration tracker and invokes
`DesktopLogoutOrchestrator`. Successful post-helper cleanup requires the persisted,
account-matching registration before logout and its confirmed removal afterward;
a missing record is not proof that nothing needs deletion. After initial seeding,
in-process completion, errors and `SystemExit` unwind through the cleanup scope:
stop only owned GUI groups and attempt unregistration while bus/keyring/home remain.
Only successful cleanup and package removal permit success JSON. Never invalidate
all account sessions. Failed cleanup, Actions cancellation, step timeout or VM loss
can bypass or interrupt that scope and leave a QA-only bridge registration; no guaranteed teardown
is claimed. Failed disposable-VM package residue also remains bounded. Never accept
an interrupted or failed job as evidence.

GNOME closes the process-owned native window without a tray host. KDE right-clicks
the actual accessible app tray icon and requires a visible Plasma-PID-owned popup.
Read-only advertised menu metadata must end in enabled `Quit Sesori`, including the
DBusMenu protocol's `enabled=true` default when that property is omitted. Normal
End/Return keyboard navigation activates that host action. Do not capture authenticated pixels,
use copied row coordinates, inject DBusMenu events or substitute forced termination.
This is keyboard-activation evidence, not a new pointer/visual qualification claim.
Record the existing tray-disposed diagnostic as a boolean if observed; passing Quit
must not conceal it as a warning-free run.

Accept only successful post-merge native results from both CPUs. Mocked contracts,
fixture analysis or a green PR do not qualify account restoration. These virtual
Ubuntu sessions do not cover OS-login autostart, unavailable Secret Service or other
distros (the credential-free `linux-session` rows above do), nor KWallet. Same-source
packages establish replacement and persistence, not code/schema migration.
No OAuth/browser/MFA login-flow qualification is claimed.

### Private interactive Linux diagnostics

`Desktop Native Qualification` has a manual-only `linux-interactive-debug` mode for
native x64 or ARM64 KDE/X11 runners. It verifies one explicitly selected retained
signed internal producer before network admission; no rebuild, publishing, account
credentials or signing secrets are involved. This mode is not a qualification pass.

The `desktop-linux-debug` environment permits only `main` and the dedicated QA branch.
GitHub OIDC binds the repository/environment subject, workflow name and
`workflow_dispatch` claim to `tag:sesori-ci-debug`; its only configured variables are
non-secret `TAILSCALE_CLIENT_ID` and `TAILSCALE_AUDIENCE`. Tailnet policy permits admins
to reach tagged runners on SSH port 22 as `runner`, with no runner-initiated tailnet
grant. Preserve unrelated policy rules when configuring this access. No long-lived
auth key or client secret is used.

VNC listens only on loopback and requires an SSH tunnel. Advertise readiness only
once the VNC process is alive and its loopback listener accepts connections.
The desktop has a disposable home and real GNOME Keyring, a 20-minute ready window, an explicit stop pipe and a
40-minute job ceiling. Disable Plasma's idle lock only in that disposable home before
starting the desktop; do not unlock or reconfigure the operator's workstation. Cleanup terminates owned process groups, removes the fixture
installation/home and logs the ephemeral node out. Diagnostic concurrency is separate
from packaging; it must never cancel a shared release. Reusable callers admit the
callee's OIDC scope even though the debug job is skipped; ordinary callee jobs retain
the read-only default token. Interactive screenshots, homes and session log files are
not uploaded as artifacts. CI run metadata and step logs retain the connection summary.
Operators must not log into a real account or introduce credentials; deliberately
collected evidence needs privacy review. Interactive success does not replace automated
native/account/upgrade/stable acceptance.

## Linux internal-preview publication

The shared internal cycle builds both native Linux CPUs with its source/build number
and compiled `internal` channel. The existing native workflow also accepts those same
inputs for bootstrap against an already-published shared tag; its own run number is not
an aligned release number. Retained compiled defines must match the sealed identity.
Product SDK, icon, plugin dependencies and package construction come from the selected
main-ancestor source. Signing and container qualification use the trusted workflow
checkout. Parallel Linux/macOS reusable calls have distinct concurrency groups.

The Linux publisher requires both native package sets, matching signed/unsigned
provenance, clean source and all six package fixtures. Both signer reports and checksum
signatures must match the repository's approved primary fingerprint, independently of
producer configuration or downloaded key material. Its `--channel` must equal the compiled
channel; binaries are never relabeled. Internal requires an existing public
`v<X.Y.Z>-internal.<N>` pre-release; stable requires the existing non-draft approved
`v<X.Y.Z>`, promoted or still a pre-release, exactly as macOS does. Either tag must resolve
to that exact source. Production builds stable packages from the approved source/build
after the release approval and attaches them only after `submit-release.yml`'s `release` job;
`bridge-only` skips Linux, and a Linux failure leaves the release, tag and macOS unchanged.
Core CLI and macOS assets remain untouched. Each public asset is anonymously hash-checked;
identical retries are allowed, conflicting bytes are never overwritten.
`desktop-linux-release.json` is uploaded last and does not depend on macOS completion.
Per-CPU `desktop-linux-<arch>-checksums.txt`/`.asc` pairs retain their original signed
bytes. `desktop-linux-public.asc` is separate from the core CLI owner's replaceable key
asset, even though both use the same signing key. Private evidence never becomes a
release asset. The publisher cannot create/promote releases, move tags or change Latest.

Native GUI/login/keyring/tray and N→N+1 upgrades were qualified on earlier signed builds,
not per release; the manifest's `proofBoundary` says so. Fixture tests alone do not
establish production-key access or public retrieval.

## Shared release cycle and private preparation

Private `macos-packaging` and `linux-packaging` accept immutable `source_sha` and `build_number`
overrides, validating main ancestry before building. This qualifies the exact selected
production source/build without enabling publication or submitting anything to stores.
The workflow's toolchain-selector action stays at its own revision; product SDK and
packaging scripts come from the selected source. Its helper checkout is excluded only
from CI's Git untracked-file check, not by weakening source cleanliness validation.

Internal macOS desktop builds participate in the existing bridge/mobile release cycle
with the same source commit and resolved build number. Desktop-only product changes
now qualify for that cycle. Native x64 and arm64 signing, notarization, extracted-helper
and GUI-fixture checks remain required. Stable submissions rebuild the selected source
with the stable channel rather than relabeling an internal binary. Beta and explicit
`bridge-only` submissions retain their scope.

Reusable native-desktop callers
must grant `contents: read`, `actions: read` and `pull-requests: read`: GitHub validates
the nested upgrade jobs' PR-provenance permission even when those jobs are skipped.
A missing scope rejects the entire caller before its release gate can execute.

Desktop attachment follows the existing shared release finalizer; production already
passed the approval at the start of `submit-release.yml`. Desktop failure does not change bridge/mobile success conditions.
Internal rollover retains the newest completed public prerelease independently for
macOS (`desktop-release.json`) and Linux (`desktop-linux-release.json`), alongside the
current core release. Older previews retire only after their platform has a newer completion.
A failed build or attachment on one platform preserves its last downloadable preview,
even when the other platform advances. Markers are the publishers' last-uploaded signals,
not persistent pointers or another release owner.
Stable bridge/npm cleanup skips completed desktop previews even when stable desktop
assets exist: an internal channel must not be forced onto stable. This also preserves
previews during bridge-only production or pending/failed stable desktop attachment.
macOS publication was admitted on 2026-09-26 and Linux internal previews on 2026-10-13.
Both are wired through the internal cycle and production without a separate variable;
`v1.10.1` was the first live stable Linux release. Windows remains unadmitted.

macOS publication attaches four installers, `desktop-checksums.txt` and
`desktop-release.json` to existing product tags. It never creates/promotes a release,
changes Latest, or replaces bridge assets/checksums. Each asset is retrieved without
authentication and hash-verified. Retries reuse identical assets and refuse conflicting
bytes; metadata is last, and website links wait for public retrieval/trust acceptance.
Private evidence/logs/screenshots are never release assets.

The manual Desktop Release Preparation workflow consumes both native macOS package
artifacts from one successful qualification/shared release run. It checks source/version/build,
compiled channel, clean-source evidence, accepted notarization receipts, inventory
agreement and payload hashes before producing private metadata and checksums.
Preparation, producer workflow and package sources are recorded separately. A shared
finalizer can validate its own in-progress run only after the native build dependency
succeeds; another selected run must be successful. Old producer runs without channel
evidence are rejected rather than assigned a guessed channel.

Preparation has read-only repository/Actions permissions and never signs, executes
packages, creates tags/releases, edits website links, or triggers CLI/mobile release
work. These are evidence-consistency checks, not independent signature verification
or permission to ship. Publication and native/interactive acceptance require their own evidence.

## Private macOS manual-replacement qualification

Manual `macos-upgrade-probe` qualification is credential-free and consumes two
retained successful macOS qualification/shared release runs on each package's native CPU. It runs only
from `main` and accepts a source only from `origin/main` or the exact pinned retained
1.8.4 run/source/tree. It verifies that baseline's merged-PR provenance, exact DMG
hashes, clean producers, sealed identities, accepted notarization, Developer ID
identity, tickets and Gatekeeper. The current
package must have a strictly newer semantic-version/build identity and the requested
compiled channel; an older unpublished baseline may predate channel metadata.

On a fresh Actions host with no existing app, bridge, login registration or relevant
state root, the probe copies the previous app from its real DMG into Applications,
launches with persisted Bridge Off and, after the initial startup interval, retries the
read-only visible-window inspector for up to 45 additional seconds while the process
remains alive. This is the deliberate exception to one-shot window observation because
two native x64 runs had a live owned process at that boundary: it polls only the local
inspector within the fixed deadline, never restarts the app or workflow, and leaves the
window acceptance criteria unchanged. It requires AXPress capability on its
process-owned status item,
validates its small menu-bar frame and clicks that exact
frame. It then performs a system-wide z-order hit test beside the frame and
accepts only a menu owned by the exact PID and anchored to that frame,
then invokes `Quit Sesori` only inside the
accepted menu. The probe rejects relaunch or
orphan processes, replaces the complete app from the current DMG and repeats while
preserving bounded desktop, shared CLI-data, attachment and valid login-registration
sentinels. Cleanup removes only probe-owned paths. Acceptance requires every report
check true on both CPUs, including `helperAbsentBeforeQuit` with no installed helper
observed before each Quit.

The recorded authenticated replacement evidence predates the shared-store
cutover and applies only to its named sources. The current authenticated fixture
still seeds per-value Keychain entries; do not run that seed path against a
shared-store candidate or treat the old passes as shared-store qualification.
Required adaptation must seed through production Dart storage and select a
shared-format baseline, preserving the isolated credential/cleanup boundaries.
The CI-only packaged platform probe now targets shared SQLite/master roundtrips;
its source change alone does not establish a native pass.

The separate manual `macos-authenticated-upgrade-probe` is the credential-bearing
continuation. It is restricted to `main`, serializes the CPU jobs around the dedicated
`qa@sesori.com` production account, and reads its email/password from repository Actions
secrets only in the exercise step, then consumes/removes both before any child process.
No extra QA approval environment is required; workflow review plus the runtime main guard
is the credential-access boundary. An earlier, separate `macos-signing` step signs the
QA-only Keychain helper with the existing Developer ID and removes signing material before
QA credentials enter the job. This step needs no notarization credentials or publication
permission; the helper is neither packaged with the app nor uploaded as evidence.
The helper checks valid Developer ID signatures and matching app/helper teams before any
Keychain access. The trusted-app ACL alone does not grant access across modern macOS
signing partitions. Credential-value reads and writes therefore use the same signed helper.
Writes consume stdin; value reads are privately captured and never logged. The `security`
tool still performs metadata-only absence checks and deletion of probe-owned items; those
operations do not need to decrypt the credential.
The probe requests phase-fresh tokens in memory, creates the three established
classic-Keychain values with their exact trusted-app ACL atomically, retains that ACL
while refreshing values, and bounds every native Keychain command. The writer must also
create and self-verify each item through the pinned FlutterSecureStorage query's explicit
non-synchronizable (`kSecAttrSynchronizable: false`) and when-unlocked envelope.
On
failure, the probe may inspect at most 1 MiB from each phase-scoped redirected app output
and authoritative persisted `logs/app.log` for the closed markers
`desktopStartupRendered`, `localSessionUnavailable`, `localUserRestoreIncomplete`,
`desiredStateRestoreFailure` and `bridgeStartFailure`. It also reports the furthest closed
`startupStage`: `noMarker`, `dartMainEntered`, `processAdmissionStarted`,
`processAdmissionCompleted`, `preferences`, `nativeWindow`, `controlDispatcher`,
`relayClient`, `desktopAttention`, `analyticsPreferences` or `rendering`. The separate
`startupMarkerSupport` value is `none`, `preRender` or `preSinkAdmission`. Ordinary
packages derive it from checked-out immutable source; exact retained baseline
`35042335424` uses pinned metadata because its PR-head object need not be reachable from
merged `main`. `noMarker` means only "before the first
supported marker"; it never upgrades a legacy package to pre-sink evidence. Fixed pre-sink
markers distinguish entry into Dart main and primary-process admission for newly built
packages; later stages reuse privacy-safe production log messages. A package's marker
support must not be inferred from the newer qualification tooling's source.
The auth gate emits
privacy-safe outcome markers
through the production log sink rather than relying on `dart:developer` output. The probe
uploads only closed values, an atomic closed phase/cleanup record, and whether any helper
generation or fresh bridge-log activity appeared. The exercise has a 20-minute deadline
within a 35-minute job; separate helper signing is bounded to three minutes, preserving
upload headroom. The probe
persists Bridge On and requires the exact packaged helper, an authenticated profile lookup
and relay-serving readiness before each real tray Quit. It then verifies Keychain, On
intent, bounded state and helper absence through replacement. Artifacts exclude raw auth
responses, token values, bridge/app output and authenticated screenshots. The tooling
alone is not accepted helper-On evidence; both CPUs must pass from merged `main`.
A pass does not prove failed-stop refusal, interactive browser/login/TCC, minimum-OS
support, arbitrary user-history preservation, public retrieval or release readiness.

## Evidence records

macOS and Linux installers are public on both channels; Windows availability is not
implied. Exact accepted sources, runs, hashes, open gates and proof limits live in the
distribution plan's [macOS](../../.plan/active/desktop-distribution/steps/step-06.md),
[Windows](../../.plan/active/desktop-distribution/steps/step-07.md) and
[Linux](../../.plan/active/desktop-distribution/steps/step-09.md) evidence, not here.
The retired macOS QA gate leaves minimum-OS execution and remaining phone/live-harness
scenarios uncovered; existing shutdown tests are not native fault injection.

## Coverage

- **L1:** Update service, cubit and repository tests cover each install kind, the toggle,
  Check for updates, Ready mapping and exit ordering; the feed validator runs the shared
  Ed25519 test vector; the Sparkle and termination adapters and the phone update sheet have
  platform and widget tests.
- **L2:** Offline preparation fixtures cover both CPUs, channel/source mismatches,
  altered payload/evidence, missing packages, deterministic output and no overwrite.
  The actual internal-rollover shell runs with a fake GitHub boundary to verify repeated
  desktop failures retain the last completed preview, newer completion retires older
  previews, pre-desktop cleanup stays intact and current-release retries remain valid.
  The npm-cleanup shell separately preserves desktop previews with or without stable
  desktop assets while still deleting same-version core-only internal releases.
  Windows fixtures cover identity/CPU refusal, complete native inventory, the pinned vpk
  install and pack arguments, exact-bundle and embedded-package refusal, the runner's
  hook handling and no-overwrite diagnostics. Feed-publication fixtures cover key, version,
  CPU and prefix refusal, appcast fields and upload order; macOS packaging fixtures cover
  Sparkle's inside-out signing and the plist key matching the compiled key.
  Linux publication fixtures cover compiled-channel/source/build refusal, real GPGV
  checksum verification, independent platform completion, anonymous delivery failure,
  immutable retries and separate core/macOS ownership. Package fixtures cover identity/CPU
  refusal, payload layout and symlink preservation,
  source-derived dynamic-loading audit, generated dependency invocation, bounded
  ownership and absence of package lifecycle scripts. macOS upgrade fixtures cover
  producer/run/source/channel/identity ordering, altered DMGs, dirty-source refusal,
  credential source isolation, stdin-only Keychain writes, bounded auth evidence and
  main-only environment scoping. Staging parser/default/invalid-channel and exact
  dotenv tests; Settings
  composition retains attention controls. Generated fragments match specification headings.
  Website resolver/SSR fixtures cover incomplete newer releases, page-two stable
  and older Linux discovery, independent platform completion, every missing Linux asset,
  channel isolation, malformed metadata, cache reuse/failure logging and all anchors.
  Crawler FAQ coverage prevents a correct platform summary from hiding a stale answer.
  These run in `sesori-ai/landingpage`, without live GitHub fixture dependencies.
- **L3:** Check for updates and Restart to update on packaged macOS (Sparkle) and AppImage
  (Velopack) builds against their public feeds, and on Windows once its feed is public.
  For DEB/RPM: a package-manager update, then the app's Restart to update. Linux repository
  delivery additionally requires production-key/federated publication, anonymous public
  files and real APT/DNF refresh against HTTPS.
- **L4:** Actual publisher verification and a signed N→N+1 Sparkle or Velopack update on
  Quit and on Restart to update; for DEB/RPM, an unattended-upgrades/dnf-automatic install
  followed by Restart to update. Each with helper On/Off, failed-stop refusal and data
  preservation.
- **L5:** All recorded native platform/package/host gates in the active distribution
  plan, downloaded artifacts, trust checks and public links. The deployed website
  browser checks prove live preview selection, anchors, channel/platform presentation
  and anonymous link/metadata agreement only, not native Settings dispatch or installation.

L1/L2 do not establish installation, native trust, real-account restoration, minimum
OS or publication. Published macOS and Linux assets have separate recorded trust proof;
unshipped platforms/channels remain unavailable. A merged index alone is not a release.
See [packaging](desktop-macos-packaging.md), [supervision](desktop-bridge-supervision.md)
and [download instructions](../desktop/downloads.md).

## Failure signals

Wrong channel/CPU fragment, guessed architecture for source builds, private or
unshipped artifact links, permanently pinned previews, core-only releases hiding usable
desktop downloads, stable schema borrowing preview availability, a dead Linux/self-update button, raw release-version
inference, losing attention settings, startup network waits, or an update check that
stops the helper or relaunches the app. On Windows, changing login intent during install,
a hook that starts the GUI, a silent install that launches the app, wrong-CPU payloads,
uninstall leaving the login value, or uninstall deleting shared user data outside the install folder
are failures. Linux package ownership of
`/usr/bin/sesori-bridge`, user homes or autostart entries; guessed runtime dependencies;
non-native container execution; package scriptlets; altered staged payloads; or calling
a same-version reinstall an N→N+1 upgrade are failures. An update must never
delete shared credentials, harness runtimes, databases, history or projects.
