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
- `POST /added-mcp-servers/add/cancel` with the try's id stops it, and nothing is stored. Once the server is stored,
  cancelling does nothing and the whole server is in the list.
- `POST /added-mcp-servers/remove` deletes the server and its key. It succeeds when the server is gone already.
- A 401, or a 403 to a key, means the sign-in was refused: `keyRefused` or `keyNeeded` when adding, and `signInNeeded`
  in the list after a later use, until a use works again. A 403 without a key is `accessRefused` and leaves the state.
- Each key is in the computer's secret store under an id of its own. At bridge start, keys no server names are deleted
  and those in use stay.
- Without a secret store that opens (Linux; a macOS build that isn't a signed release; a locked keychain), a key is
  refused with `noSecretStore` before the server is contacted, and a server without a sign-in can still be added.
- A change to the servers, their state or their number of tools sends `sesori.profiles.changed`.
- `request_added_server` files an approval To-do, "Set up X" or "Change the address of X", with typed values: name, old
  and new address, sign-in, agents, purpose, and the why line that is Sesori's own. Nothing is contacted before the
  answer. "Approve everything" never answers it.
- Asking again with the same name, capitals aside, replaces the waiting request, which closes as "Sesori asked again.".
- `POST /todo/approval` answers it with `approve` or `deny`, an optional `note` and, for `approve`, the `key`. Allow
  tries the server and stores it in one step with closing the request. A failed try answers `tryFailed` with one of the
  problems of adding, stores nothing, and the request stays open.
- One answer counts: a second one, one that comes after the request was replaced, or an Allow whose try was overtaken
  by a decline or a new request answers `alreadySettled` and stores nothing.
- A request survives a bridge restart and can be answered afterwards.
- A changed address signs the server out: the old key is deleted, and the request says "You'll need to enter the key
  again.". The agents, the purpose and the tool settings stay.
- An allowed request that no longer fits (name taken, chosen agent gone, server removed or changed) closes without a
  change; Sesori is told which of these it was.
- Sesori gets one notice with the outcome and the note. Agents that got the server get their own notice.
- An app that doesn't know the request shows its title and details and "Update the Sesori app to answer this."
- `GET /sesori` says `supportsAddedMcpServers: true`; it is missing on older bridges.

## Regression Levels

| Level | Additional coverage |
|---|---|
| L1 Smoke | Automated. The bridge suites cover the routes, every problem, Sesori's requests and their answers, stopping a try, removal and state changes against a local stub server. |
| L2 Routine | Automated on macOS: keys are kept, replaced, removed and cleaned up in a throwaway keychain. |
| L3 Release | On a signed release bridge: add a real server with a key and one without a sign-in, restart the bridge, and both still work. |
| L4 Extended | A wrong key, a revoked key, an unreachable address and a page that is no MCP server each give their own answer. |
| L5 Full | The same on Windows; on Linux a key is refused and a server without a sign-in works. |

## Failure Signals

- A key in a log, an answer, a notice, a To-do or the bridge database.
- A server added or an address changed without the user's Allow, or two notices to Sesori for one answer.
- A server in the list after a refused or cancelled try, or a key left in the secret store after its server is removed.
- A working key deleted at bridge start.

## Sources

- `bridge/app/test/bridge/routing/added_mcp_server_handlers_test.dart`
- `bridge/app/test/bridge/services/added_mcp_server_service_test.dart`
- `bridge/app/test/api/macos_keychain_secret_storage_native_test.dart`
- `bridge/app/test/bridge/sesori_mcp/added_server_setup_test.dart`
