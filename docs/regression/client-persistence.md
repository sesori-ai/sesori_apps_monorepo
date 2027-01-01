# Client Persistence

## Capability

Shared pure-Dart typed preferences and individually encrypted secrets backed by
Drift on both mobile and desktop. Production mobile awaits an isolated,
explicitly deprecated legacy import before normal consumers; development and
desktop do not resolve it. No coding plugin participates.

## Required Behavior

- String, bool and secret keys remain distinct. Absence is null; defaults apply
  only to absence. Empty strings and false are stored values. Upserts/deletes
  affect only the named row and never replace a whole snapshot.
- SQLite stores plaintext preferences but only authenticated ciphertext for
  secrets. Secret/master plaintext must not appear in database, WAL or journal.
- One cached master-key initialization serves concurrent secret operations.
  Missing-row reads and deletes avoid native access; plaintext operations remain
  usable while unlock is pending or denied. Failed initialization stays failed
  for that repository instance, without automatic prompt retries.
- A missing key is generated only when no encrypted rows exist, then persisted
  before ciphertext. Normal reads/writes fail explicitly on key loss, malformed
  keys, wrong keys or damaged envelopes, without silently clearing/re-keying.
  Explicit startup-only reset attempts ciphertext clearing and native-key replacement
  independently, retaining both errors. Its failed future stays cached, fencing
  partial auth in that process; successful key replacement also invalidates old
  ciphertext on relaunch if SQL deletion failed.
- Ciphertext authenticates its version, scope and row identity. Each write uses
  a fresh nonce. Encryption/SQL failures preserve the last committed row.
- Native errors preserve typed diagnostic causes without rendering protected
  payloads. SQL transactions never wait for native authorization.
- Platform composition provides a ready, non-purgeable directory and scoped
  native master item. Database registration/resolution is lazy; first SQL use
  opens the connection, and graph disposal closes it. Development and production
  use separate files/items and authenticate separate cipher scopes.
- The connection's target computer id is a plaintext string preference
  (`target_bridge_id_v1`). Logout deletes it together with the room-key
  records; an unreadable value is logged and treated as no target.
- Room keys are one secret (`relay_room_key_records_v1`) holding a record per
  computer, `{bridgeId, identityKey, roomKey}`, written only after a verified
  signed exchange; a room key from an unsigned exchange with an older bridge is
  never stored. A failed read throws rather than reading as "no record". Logout
  clears the records only after the relay client is disposed, and writes and
  clears run in call order, so no record lands after logout. The pre-update
  single `relay_room_key` is deleted once and never read.
- Unsent composer text is one plaintext string preference (`composer_drafts_v1`)
  holding each session's words and their dictated ranges, read once at launch
  before a composer opens and stored after every change. Sesori's own chat and
  every other session share it; the New Session page's box, images, files, a
  staged command and an open edit's words are not stored, but a session that
  ends by itself stores an open edit's words behind the draft. Sending, emptying
  the box, the session's deletion while connected, logging out and signing in
  with another account remove the words. A session that ends by itself does not.
  Writes run one at a time and store the latest state, so an older save never
  lands after the clear that followed it. A failed read or write is logged by
  type and SQLite's code only, never with the words.
- A side chat's typed question is in the same preference, under the same rules,
  by session and apart from that session's composer text. A question that fails
  after its side chat closed waits there too, unless another was typed since.
- What is unsent in the Inbox is in the same preference, under the same rules, by
  page or To-do id: a question page's picks, texts and notes, its "Anything else?",
  Refine and Reject texts, a To-do's note, and when it last changed. Pages an
  agent shows in its chat are kept the same way. For each question of the page
  version it was made on there is a hash, never its words. Nothing of a secret
  question is stored: not its value, nor that something was typed. It goes when
  it is sent, when the item settles or is rejected, once an Inbox load shows the
  item closed for good, at the first start 30 days after its last change, and on
  logging out or another account. Any item that is still with Sesori keeps it, as
  it can come back; so does one that is open, or whose send is on its way or
  failed. A storage that can't be read at launch is not written by the start or by
  a load; the drafts then start empty.
- Sent messages the bridge has not listed and the chat has not shown yet, also
  accepted ones, are one plaintext string preference
  (`queued_messages_v1`) under the same rules: per session, each message's prompt
  id, words, command, picks, attachment count, whether the bridge had accepted
  it, and when it was sent and first left the app. That last time is stored before
  the request leaves; when the write fails the message still goes out and its
  record is removed, so a restart never treats it as unsent. Being accepted does
  not remove it, as a harness can still lose it, and neither does a message in the
  chat that lacks its words. The bridge listing or settling it, the chat showing
  it, Remove, taking it back into the composer, Stop, the session's deletion while
  connected, logging out and another account remove it. New Session submissions are not stored.
- The install's Ed25519 device key seed is a secret (`device_key_seed_v1`,
  owned by the core relay capability) that survives logout. Auth enrolls its
  public key with the refresh token before the first signature of each login;
  a failed enrollment is retried on the next connect. Logout first removes the
  enrollment (`POST /auth/device-keys/delete` with the refresh token, before
  `/auth/logout`), waiting for an enrollment in flight and admitting none for
  that login afterwards; a failed removal is logged and never blocks logout.
  When `/auth/logout` itself fails and the session stays, enrollment opens
  again.

## Deprecated Mobile Import

- Read the final completion bool before legacy native I/O. Snapshot/classify
  known auth/core keys first; leave unknown native entries untouched.
- Preserve opaque serialization, empty strings, absence, escaped bridge and
  literal user identities, including pending analytics disable JSON. Parse only
  the known bool; malformed present values fail rather than become defaults.
- Commit all typed destination writes before deleting any copied native item.
  Successful import marks complete only after named cleanup. Process interruption
  retries on relaunch by merging remaining source entries without erasing already
  committed absent-source rows; caught failures instead use the reset below.
- Failures retain cause, stack and operation with payload-free presentation.
  No dual reads/writes, per-key progress, native mirror or automatic retry.
- Production admission occurs after lazy platform/persistence/auth/core
  registration and before analytics runtime creation, auth restoration, deep
  links or preference reads. Development must not even construct the source.
- Before destructive recovery, write `false` to the existing completion key.
  Absence permits ordinary import; `false` permits only reset; `true` skips both.
  Unreadable completion or failed intent admission blocks secret use without
  authorizing destruction. No durable erasure is claimed when storage is denied.
- Reset secrets and atomically clear primitives while retaining `false`. Only
  after both succeed attempt old-namespace clearing and `true` completion. Every
  incomplete recovery blocks existing encrypted reads and fresh secret writes
  for that launch. Missing-row reads remain null and normal login UI stays usable,
  but persistence can fail explicitly. Cold launch retries reset, never old import.
  Completion is required even if native clearing succeeds: pending recovery must
  not later erase a new session. No new table, native item or blocking screen.
- Install the app file sink before migration. Log the original and each recovery
  failure, including underlying native/SQL messages/codes and both reset stacks.
  Exclude parser source buffers containing values/keys, not all diagnostic details.
- Successful reset allows fresh login. Normal account/server analytics preferences
  apply; the user accepted losing pending local-only opt-out on this destructive
  path. Persistent storage denial can still reject normal reads/writes; recovery
  must not report denied cleanup as successful or claim all state was cleared.
- The removal checklist lives with the deprecated module. Retire it only when
  supported direct upgrades exclude public per-value-native mobile builds.

## Native Capabilities

- Both shells register development scope for debug/profile and production for
  release. Native ports are lazy and perform only scoped master read/write;
  the shared repository remains the sole initialization/cache owner.
- Mobile master storage uses the new Android namespace and iOS Keychain service,
  preserving standard protection and disabling Android destructive reset.
  The legacy source retains its old namespace; iOS enumeration and named
  deletion omit the accessibility query filter without changing stored ACLs.
- Desktop master storage uses classic macOS Keychain in its new service and the
  existing Windows/Linux plugin protection. No desktop legacy import is added.
- Directory adapters reuse existing app-support resolvers and create only the
  `persistence/` subtree, never a cache. Repeated resolution preserves existing
  files; lookup/creation errors propagate.
- Android full-backup/cloud/device-transfer XML excludes the complete database
  subtree, including sidecars, and the exact legacy/new plugin credential/config
  preference files. iOS backup eligibility remains unchanged.
- Desktop primary-process admission remains before storage I/O; analytics stays
  disabled. For unpublished desktop builds, sign out in the old build before
  replacing it and sign in once. New local logout does not revoke an old build's
  separate session.

## Regression Levels

These are cumulative required checks, not a claim that native qualification has
passed. Automated fixtures establish ordering and data invariants, not OS import,
authorization or restore behavior. See the [account](account-and-onboarding.md),
[analytics](analytics.md) and [distribution](desktop-distribution.md) contracts
for the affected consumer boundaries.

| Level | Additional coverage |
|---|---|
| L1 Smoke | Typed primitive/secret roundtrips, absence/defaults, false/empty values and key-local updates/deletes through the shared repositories. Verify shell master keys/options, lazy construction, missing values/error forwarding and persistent directory resolution. Automated with real SQLite and mocked native channels; no coding plugin. |
| L2 Routine | Automated SQL/crypto/DI and widget fixtures: concurrency, cached failure, plaintext independence, key-save ordering, corruption/rollback, complete import inventory and restart recovery. Production admission precedes consumers and pending opt-out restoration; development never constructs the source. Local auth/preferences survive cold reopen. Caught source/copy/cleanup/marker failures attempt reset before consumers; verify fresh writes, cached reset failure, independent cleanup logging and stale-source fencing. Native ports remain fake; no plugin. Automated relay-key fixtures: the device seed survives logout and re-enrolls after a new sign-in; the enrollment removal runs before `/auth/logout` and its failure still signs out; a failed `/auth/logout` makes the key enrollable again; the old `relay_room_key` is deleted on the records' first use; no room-key record is written after a failed or unsigned exchange, and a write racing logout lands before the clear. |
| L3 Release | Actual iOS and Android released-format native fixtures: preserve auth/OAuth/relay/preferences/scoped identities and pending opt-out, clean only copied items, restore after restart, and write subsequent values only to the new store. Prove production admission and development isolation in those native fixtures. Packaged Developer ID macOS arm64 plus native Windows/Linux: shared SQLite/master roundtrip, cold reopen and new-format replacement preserving the database/master pairing on all three platforms. On the iOS simulator against a local auth server: sign-in lists the install's device key in `GET /auth/device-keys`, sign-out removes it and clears the room-key records, and signing in again lists the same key. An app updated from v1.16 drops its old room key and reconnects through a signed exchange. No plugin. |
| L4 Extended | Shared suites on macOS/Windows/Linux; actual mobile interruption at copy/cleanup/marker boundaries, native enumeration/decryption failure without an empty-success result, and reset followed by the normal login flow (including cleanup denial). Qualify paired iOS database/master encrypted-backup restore, Android cloud/device-transfer exclusions and fresh new-device state, and explicit copied-DB/key-loss failure. Native macOS denial, unchanged relaunch and same-identity replacement preserve committed data; record actual prompts separately from adapter call counts. No plugin. |
| L5 Full | No additional feature-specific coverage beyond the complete L4 matrix. |

## Exploration Guidance

Vary overlapping operations on different rows, existing versus missing native
keys, reopen boundaries and native denial/save failures. Seed the legacy fixture
with the released format, not the new adapter; seed new-format fixtures through
production Dart storage, never copied SQL/crypto. Bind evidence to the exact
source/build, OS/CPU, storage scope, phase and cleanup. Inspect only disposable
fixture files; never seed or read a personal Keychain/application directory.

Use explicitly permitted local fixtures or isolated native CI. An unavailable
required target is Blocked, not inapplicable. Static XML, successful compilation,
channel mocks and old-format package evidence do not establish the L3/L4 matrix.

## Failure Signals

- A stored false/empty value replaced by a default, another row lost on update,
  or a storage failure reported as absence.
- Plaintext secret/master bytes in SQL files, ciphertext accepted for a different
  row/scope, or a missing native key replaced while encrypted rows exist.
- Multiple native initialization attempts in one repository, ciphertext committed
  before its key, or a pending unlock blocking unrelated plaintext operations.
- Eager filesystem I/O during composition or an opened database connection
  remaining usable after graph disposal.
- Successful-import cleanup before all copies commit, unknown items deleted on
  that success path, completed import reading legacy storage, or an interrupted
  process losing already committed rows.
- Successful import losing pending disable, scoped identity or empty values;
  any recovery losing useful diagnostic cause/stack or exposing stored payloads.
- Development consuming production legacy data, consumers starting before import/
  reset attempts finish, a recovered failure stranding the login screen, or a
  failed reset reusing the old cached key or being marked handled so a cold launch
  trusts partial auth without retrying migration. Recovery diagnostics missing
  from the app file, losing useful causes, or exposing parser source buffers.
- A device key still enrolled after logout when the auth server was reachable,
  a failed enrollment removal blocking logout, a new device key minted per
  sign-in, room-key records surviving logout, the old `relay_room_key` still
  read, or a room key persisted from an unverified exchange.
- Android restoring unusable ciphertext/credential envelopes without their
  Keystore keys, or an iOS restore losing the usable database/master pairing.
- Unsent text is gone after the app is closed and reopened, shows in another
  chat, comes back after it was sent, survives sign-out, or appears in a log.
- Unsent Inbox answers do one of these, a pick stays on a question that changed, or
  the stored value changes when a secret is typed.
- A message sent while offline is gone after the app is closed and reopened, goes
  out twice, or goes out by itself after it may already have reached the bridge.

## Known Limitations

- A session deleted while the app is closed leaves its unsent text and waiting
  messages on the device until sign-out; no screen shows them. iOS device
  backups include them, as they do every stored preference.
- Ambiguous stores from unpublished #1779 builds (no marker, surviving legacy
  values and fresh destination credentials) are not repaired. They cannot be
  distinguished from an interrupted ordinary import; no compatibility/safety
  guarantee is made for those internal stores. Released-mobile upgrades remain
  supported.

- Isolated tests exercise real shell registration, SQL/crypto and startup
  ordering, but do not establish actual native enumeration/error behavior,
  authorization, backup/restore or packaged-client behavior. Native migration and
  pending-reset fixture evidence is recorded in the completed plan; outstanding
  qualification gaps were explicitly accepted, not represented as passing.
  Channel tests across platform options on one host are not native OS coverage. Android XML validation is configuration
  evidence, not proof of actual cloud/device-transfer restore behavior.
- Shared implementation is not shared files or cross-device synchronization.
  Plaintext preferences and row IDs are inspectable, as is unlocked process
  memory. One native item does not guarantee zero OS authorization prompts.

## Sources

- `client/module_persistence/` and its cipher, repository, database and DI tests.
- `client/module_auth/lib/src/key_directory_service.dart` (`key_directory_service_test.dart`) and logout ordering
  in `auth_manager.dart` (`auth_manager_test.dart`).
- `client/module_core/lib/src/capabilities/relay/room_key_record_storage.dart`, `relay_device_signer.dart`,
  `foundation/persistence/persistence_keys.dart`, and `room_key_record_storage_test.dart`,
  `relay_device_signer_test.dart`, `connection_service_auth_state_test.dart`.
- Mobile/desktop persistence capability tests, mobile deprecated-source tests
  and Android manifest/full-backup/data-extraction XML.
- `client/module_core/lib/src/migrations/deprecated_native_storage_v1/`, its
  matching tests, and permanent auth/core domain key definitions.
- Mobile `persistence_admission_test.dart`, startup wiring tests, desktop DI/smoke
  tests and the CI-only packaged probe.
- Completed `.plan/completed/desktop-master-key-storage/` for bounded native
  evidence and explicit acceptance of unvalidated qualification gaps. The importer
  remains until its separate supported-public-upgrade retirement condition is met.
