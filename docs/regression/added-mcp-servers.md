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
- An agent reads that the server refused the key and that the user has to check it, or remove the server and add it
  again with a new one; or that the key has no right for that one call. When a key is needed or gone, it reads that the
  server has to be removed and added again. It is never told to have the user sign in again for a server with a key.
- Each key is in the computer's secret store under an id of its own. At bridge start, keys no server names are deleted
  and those in use stay.
- On Linux the store is a private file for each key; see [Secret
  questions](sesori-questions-and-todos.md#secret-questions-on-the-page). A damaged file counts as a missing key, so the
  server needs signing in again or adding again with its key.
- Without a secret store that opens (a macOS build that isn't a signed release; a locked keychain; a Linux data
  directory that can't be limited to the user's account), a key is refused with `noSecretStore` before the server is
  contacted, and a server without a sign-in can still be added.
- A change to the servers, their state or their number of tools sends `sesori.profiles.changed`.
- `request_added_server` files an approval To-do, "Set up X" or "Change X", with typed values: name, old
  and new address, sign-in, agents, purpose, and the why line that is Sesori's own. Nothing is contacted before the
  answer. "Approve everything" never answers it.
- Asking again with the same name, capitals aside, replaces the waiting request, which closes as "Sesori asked again.".
  Of two requests filed at the same moment, only the later stays open.
- `POST /todo/approval` answers it with `approve` or `deny`, an optional `note` and, for `approve`, the `key`. Allow
  tries the server and stores it in one step with closing the request. A request that names a key is tried without one
  when none is sent, and any request takes a key or a sign-in in the browser. A failed try answers `tryFailed` with one of the
  problems of adding, stores nothing, and the request stays open. Each Allow carries an `attemptId` the app makes up:
  `/added-mcp-servers/add/cancel` with it stops that try alone, not one of another device, and a changed address keeps
  the old address and key. Declining or replacing the request stops all its tries.
- One answer counts: a second one, one that comes after the request was replaced, or an Allow whose try was overtaken
  by a decline or a new request answers `alreadySettled` and stores nothing.
- A request survives a bridge restart and can be answered afterwards.
- A changed address signs the server out: the old key is deleted, and the request says "You'll need to enter the key
  again.". The agents, the purpose and the tool settings stay.
- An allowed request that no longer fits (name taken, chosen agent gone, server removed or changed) closes without a
  change; Sesori is told which of these it was.
- Sesori gets one notice with the outcome and the note. After a decline it says not to send the same request again, to
  file one with another sign-in only when the note asks for that, and to ask in the chat when something is unclear. When
  the last try before the decline found that the address leads elsewhere, it says so and how to ask again instead; that is
  forgotten at a bridge restart. Agents that got the server get their own notice.
- An app that doesn't know the request shows its title and details and "Update the Sesori app to answer this."
- `GET /sesori` says `supportsAddedMcpServers: true` and `supportsAddedMcpSetupSignInChoice: true`; each is missing on
  bridges older than it.

### Signing in in the browser

`GET /sesori` says `supportsAddedMcpSignIn: true`; it is missing on older bridges.

- `POST /added-mcp-servers/sign-in/start` with an id of the app's own, for a new server, one in the list or an open
  setup request, answers the page to show and the exact address it returns to on the device that shows it. The app sends the return to
  `POST /added-mcp-servers/sign-in/finish`. The bridge then signs in, tries the server and stores it, all or nothing.
- Only the return of that sign-in counts: same address, port, path, state and issuer, once, within 10 minutes. A wrong
  one is `signInReturnRefused` and leaves the sign-in open. `POST /added-mcp-servers/sign-in/cancel` ends it at any time.
- The bridge finds the sign-in server through the MCP server's published description, registers itself for each sign-in
  and uses PKCE. A server that offers less is `browserSignInUnavailable`.
- Every address the server names must be `https` and public, also after its name was looked up, unless it is the
  server's own or the server is on this computer. The bridge connects to the address it checked and follows no redirect.
- The access token, renewal token and client secret are each a value of their own in the secret store. None is in the
  database, a log, an answer or an agent's text, nor is the code or the returned address. Without a secret store the
  sign-in does not start; a token too long for the store is `signInTooLong`.
- Signing in again to a server in the list replaces its key or tokens. When its address changed since the start, it is
  `serverChanged` and the tokens are dropped. Changing the address or removing the server deletes them.
- The bridge renews the access token shortly before it ends, or when the server answers 401; the refused use then runs
  once more. Uses at the same time share one renewal. The new tokens are stored before they are used, then the old ones
  are deleted.
- When the sign-in server says `invalid_grant`, `invalid_client` or `unauthorized_client`, or the server refuses the sign-in
  and nothing newer can be had, the server is `signInNeeded` and the user gets one To-do, however many calls fail. Any other failure to renew keeps the
  tokens and reads as an unreachable server, and a later use tries again.
- Finishing the sign-in of a setup request allows it: the server is stored for the agents it names, in one step with
  closing it. One declined, replaced or answered meanwhile is `setupClosed` and stores nothing. Any other failure leaves
  it open. `POST /todo/approval` with `approve` answers such a request with `signInRefused`.
- The To-do settles once the user signed in again or the server works, and is withdrawn when the server is removed.

### In the app

- Settings › Sesori has an "MCP servers" row on phone and desktop. With a bridge that doesn't say
  `supportsAddedMcpServers`, the row says "Update Sesori on your computer to use this", also on a tap, and opens nothing.
- The page lists the open profile's servers with "All agents", "Some agents" (chosen ones, Sesori included) or
  "No agents" (every chosen one was retired or moved), and the number of tools when known. A server whose key was
  refused says so first, then how to replace the key. The list follows `sesori.profiles.changed`.
- The ⋯ menu of a server removes it after one question, which says that its key is deleted too.
- The add sheet takes an address and a name, which is the address's host until the user types one. "Continue" tries the
  server without a sign-in and adds it when that worked. A server that refuses (401 or 403) gets a sign-in in the
  browser, with a bridge that says `supportsAddedMcpSignIn`. When that can't be done, or the bridge is older, the field
  for a key opens in the same sheet, and a sentence above it, not an error, says that the server needs one.
- "Use a key instead" below the address opens that field at any time and ends a try or sign-in still running. With the
  field open the key is used and nothing is tried without it; "Try without a key" goes back. A key typed before stays in
  the field and is not sent meanwhile. Another address closes a field the server's answer opened, and is tried anew.
- A key belongs to the server it was typed for: another scheme, host or port in the address empties the field, another
  path keeps it. One typed before any address belongs to the first address entered after it.
- The key is hidden, never logged or kept as a draft, and is not in analytics.
- The key field, here and on a setup request, is the one secret questions use: a lock with "Kept until you remove it"
  beside its label, "Paste the key", an eye that shows the key, and a line with a lock on where the key is kept.
- When the connected computer runs Linux, the line on where a key or sign-in is kept, here and on a setup request, says
  that it goes only to or stays on the computer, then "Kept in a file only your account can read. Not encrypted.". Only
  for macOS and Windows does it say "kept safely"; while the system is unknown, it says neither.
- Each problem has a sentence below the field it belongs to, scrolled into sight, and the fields keep their text.
- The sign-in opens the server's page in the browser of the phone or computer the app runs on, also in the desktop app.
  The sheet says to approve there, can open the page again and offers Cancel, then shows that the computer tries it.
  After the page opened, the button is busy for a second, so a double tap never opens it twice.
- When the page's host is not the server's own, the sheet stops before it opens the page, also when signing in again and
  in a setup request. It shows both hosts, taken from the real addresses, with "Open the sign-in page" and Cancel. The
  button is busy for the first second, so a double tap never opens a page whose host was not seen. A host
  shows in its ASCII form (`xn--…`) and a long one wraps, never cut. With the same host, the page opens at once.
- The app opens only `https` pages, or ones of the device itself. It hands the returned address to the computer the
  sign-in began on, once, and waits for it when the connection dropped meanwhile. That address is never stored or logged.
  When another program has the return's port, the app asks for a new page.
- Closing the page or the sheet ends the sign-in and adds nothing.
- A server whose sign-in ended says "Sign in again" with a "Sign in" button, which opens the page at once. One added
  without a sign-in that now refuses has the same button, when the bridge can sign in in the browser. Its
  sheet says that the server now wants a sign-in, not that one ended. Removing a
  server signed in to in the browser says that the computer deletes the sign-in.
- A setup request for a server with a sign-in in the browser has no key field; "Allow and sign in" opens the page and
  allows the request once the sign-in worked.
- With a bridge that says `supportsAddedMcpSetupSignInChoice`, the user can allow a setup request with another sign-in
  than it names; its address, agents and purpose never change:
  - When a server refuses the try without a sign-in, the card stays open and says "X wants you to sign in first. Nothing
    was added yet." ("changed" for a new address). The button becomes "Allow and sign in"; no page opens before that tap.
  - When the browser can't be used, the key field opens on the card, below a sentence that the server needs a key.
  - "Try without a key" closes the key field, also on a request that names a key, and "Use a key instead" opens it again.
    What was typed stays in the field and is not sent meanwhile.
  - The link, the note and the buttons keep their place through all of this while the card fits the screen.
- An older bridge takes only the sign-in the request names; the card then has neither link, and says to decline.
- While the computer tries the server, the sheet says so below the button. Cancel then stops the try and keeps the
  fields; without a try it closes the sheet, but not for a press that began during one. Closing the sheet stops a try.
- When the computer's answer never arrives, the sheet says that the server may have been added.
- A setup request is a row under "Waiting for your approval" with the tags "Setup" and "Sesori", its host, who it is for
  and whether it needs a key. The row has no Allow or Decline: a tap opens the request, a sheet on phones and narrow
  windows and the side panel on wide ones.
- The page shows the why line as Sesori's own, the exact address (old and new for a change), what the server is for, who
  may use it, that all its tools run without asking, and the optional note. The key field is there only when the server
  needs a key; a changed address of a server with a key says that it is needed again.
- The key is hidden and only in that field: not a draft, not logged, not in the cubit's state. It is gone once the page
  closes or the request is closed, and it is sent only to the computer the request came from. Allow with an empty
  field says what is missing.
- While the computer tries, Decline turns into Cancel in its place, and a line says so below both buttons; a sign-in in
  the browser says where it stands below the first one. Without a sign-in in the browser nothing on the page moves, also when the last try failed. A tap on Cancel just as
  the try ends never declines the request. Closing the page stops the try. A failed try keeps the fields and says why; a lost connection says that the server may have been added.
  Nothing is sent again by itself.
- A request replaced or answered elsewhere while its page is open loses its fields and says how it ended. Done
  shows "Allowed" or "Declined" with the note.
- A request with a connection, sign-in or access this app doesn't know shows its details and "Update the Sesori app to
  answer this.", without buttons.

## Regression Levels

| Level | Additional coverage |
|---|---|
| L1 Smoke | Automated. The bridge suites cover the routes, every problem, Sesori's requests and their answers, stopping a try, removal and state changes against a local stub server; the cubit and widget suites cover the page, the add sheet and the setup request. |
| L2 Routine | Automated. On macOS: keys are kept, replaced, removed and cleaned up in a throwaway keychain. On Windows: a new process reads a kept and a replaced key, and nothing is left after removal. For the Linux store: `linux_secret_files_test`, which also runs on macOS and is no live run on Linux. |
| L3 Release | On a signed release bridge: add a real server with a key and one without a sign-in from a phone, restart the bridge, and both still work. |
| L4 Extended | A wrong key, a revoked key, an unreachable address and a page that is no MCP server each give their own answer. |
| L5 Full | The same on Windows and Linux, also after a reboot of a Linux server nobody logged in to. |

## Failure Signals

- A key, token, code or returned address in a log, an answer, a notice, a To-do or the bridge database.
- The key of a setup request in a field after its page was closed and opened again.
- A server added or an address changed without the user's Allow, or two notices to Sesori for one answer.
- A server in the list after a refused or cancelled try, or a key left in the secret store after its server is removed.
- A working key deleted at bridge start.

## Sources

- `bridge/app/test/bridge/routing/added_mcp_server_handlers_test.dart`
- `bridge/app/test/bridge/routing/added_mcp_sign_in_handlers_test.dart`
- `bridge/app/test/bridge/services/added_mcp_server_service_test.dart`
- `client/module_core/test/services/added_mcp_sign_in_service_test.dart`
- `bridge/app/test/bridge/services/added_mcp_sign_in_renewal_test.dart`
- `bridge/app/test/api/macos_keychain_secret_storage_native_test.dart`
- `bridge/app/test/api/windows_credential_secret_storage_native_test.dart`
- `bridge/app/test/api/linux_secret_files_test.dart`
- `bridge/app/test/bridge/sesori_mcp/added_server_setup_test.dart`
- `client/module_core/test/cubits/add_mcp_server/`
- `client/module_core/test/cubits/added_mcp_servers/`
- `client/module_core/test/cubits/mcp_server_setup/`
- `client/module_app_ui/test/features/sesori/sesori_setup_request_views_test.dart`
- `client/module_app_ui/test/features/settings/mcp_servers_settings_view_test.dart`
