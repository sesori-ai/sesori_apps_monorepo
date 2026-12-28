# Added MCP Servers

## Capability

A user adds an MCP server once in Sesori, by its web address, for every agent of a Sesori profile. The bridge keeps
the list, tries a server before it stores it, and signs in with the user's key itself. Servers configured in a harness
are separate: see [MCP management](mcp-management.md).

## Required Behavior

- `GET /added-mcp-servers?profile=<id>` lists a profile's servers, oldest first, with id, name, kind of sign-in, state,
  whether every agent may use it, and the number of tools it last offered (null when unknown). It never holds an address
  or a key.
- `POST /added-mcp-servers/add` tries the server first and stores it only when it listed its tools. It answers `added`
  with the server, or `notAdded` with one problem and nothing stored. A server's own text never reaches the answer or
  the log.
- A key is sent and stored as `Authorization: Bearer <key>`; a pasted `Bearer` in front is not doubled. It is never
  logged or sent back.
- An address must be `https`, or `http` on the same computer.
- `POST /added-mcp-servers/add/cancel` with the try's id stops it, and neither the server nor its key stays
  stored, also when the stop arrives while they are being stored. Once the add has ended, cancelling does nothing and
  the whole server is in the list.
- `POST /added-mcp-servers/remove` deletes the server and its key. It succeeds when the server is gone already.
- A refused sign-in is `keyRefused` or `keyNeeded` when adding, and `signInNeeded` in the list after a later use, until
  a use works again. A 401 always means that. A 403 means it only to a key while connecting or listing the tools. A 403
  to one tool call fails that call alone: the state and the other tools stay. Without a key it is `accessRefused` when
  adding and leaves the state.
- An agent reads that the server refused the key and that the user has to check or replace it, or that the key has no
  right for that one call. It is never told to have the user sign in again for a server with a key.
- Each key is in the computer's secret store under an id of its own. At bridge start, keys no server names are deleted
  and those in use stay.
- Without a secret store that opens (Linux; a macOS build that isn't a signed release; a locked keychain), a key is
  refused with `noSecretStore` before the server is contacted, and a server without a sign-in can still be added.
- A change to the servers, their state or their number of tools sends `sesori.profiles.changed`.
- `GET /sesori` says `supportsAddedMcpServers: true`; it is missing on older bridges.

## Regression Levels

| Level | Additional coverage |
|---|---|
| L1 Smoke | Automated. The bridge suites cover the routes, every problem, stopping a try, removal and state changes against a local stub server. |
| L2 Routine | Automated on macOS: keys are kept, replaced, removed and cleaned up in a throwaway keychain. |
| L3 Release | On a signed release bridge: add a real server with a key and one without a sign-in, restart the bridge, and both still work. |
| L4 Extended | A wrong key, a revoked key, an unreachable address and a page that is no MCP server each give their own answer. |
| L5 Full | The same on Windows; on Linux a key is refused and a server without a sign-in works. |

## Failure Signals

- A key in a log, an answer or the bridge database.
- A server in the list after a refused or cancelled try, or a key left in the secret store after its server is removed.
- A working key deleted at bridge start.

## Sources

- `bridge/app/test/bridge/routing/added_mcp_server_handlers_test.dart`
- `bridge/app/test/bridge/services/added_mcp_server_service_test.dart`
- `bridge/app/test/api/macos_keychain_secret_storage_native_test.dart`
- `bridge/app/test/bridge/sesori_mcp/added_server_setup_test.dart`
