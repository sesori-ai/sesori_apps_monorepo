# Add your own MCP servers

Slug: `added-mcp-servers`. Status: approved by the user on 28 Dec 2026: build it
as shown, every tool runs freely at the start, web and program servers both in the first version, and Sesori may set one
up with the user's permission. The new screens wait for the user's yes to their pictures. Step 1 is the pull request that
adds this file.

## What the user asked for

- Give agents access to a service such as Typefully through its MCP server.
- Add it once in Sesori. It works for all agents, or for the ones that need it, whatever coding tool they run on.
- "also orchestrator should be able to set one up (user permission required). also maybe a dedicated setup request page in
  inbox with whatever orchestrator needs to finish setting it up?"

## How it works after phase 1

**For the user** (the user has pictures of every screen; the design is theirs to approve)

1. **Settings › MCP servers**, on phone and desktop, next to Check-ins and Skills. It belongs to the open profile, as
   those do.
2. **Add server:** a web address or a program on this computer, a name, how to sign in, and who may use it. Sesori tries
   it before it saves.
3. **One sign-in**, kept on the computer. It holds for every agent and coding tool, and renews itself.
4. **Server page:** state, who can use it, and each tool as "Always allow", "Ask each time" or "Off". These are the words
   Secrets already uses. **Every tool starts as "Always allow",** also one the server adds later.
5. **"Ask each time"** puts an approval in the Inbox that shows the service, the tool and exactly what would be sent, for
   example the post's text. "Always allow" there counts for every agent that may use the server, and the button says so.
6. **When a sign-in ends,** the server shows "Sign in again", and one To-do asks for it.
7. **Setup request:** when Sesori sets a server up, one request waits in the Inbox. See below.

Servers the user set up in a coding tool itself stay there. Sesori already shows them: in that tool's settings (Codex)
or in a session's MCP menu (Claude Code, Codex, OpenCode). The new page says so in one line.

**For Sesori and the agents**

- **Sesori can give an added server to an agent or take it away,** with a tool. The user sees it on the server's page.
- **Sesori can set a server up; the user allows it.** Other agents ask Sesori; they can't file a request.
- "All agents" means Sesori and every agent of the profile, also new ones.
- **It works at once in running agents.** No restart.
  Sesori is told about a new server, and so is an agent chosen by name. "All agents" doesn't wake everyone: they read it
  in their brief.
- **Standalone sessions get none of these.** They keep the servers their coding tool has.

### The setup request

Sesori calls a tool with the name, the address or the command, how it signs in, and who may use it. The bridge files the
request itself, so nothing in it is an agent's free text except one line on why, marked as Sesori's.

- **It shows what will really be added:** name, the exact address or the exact command, who may use it, and "All its tools
  run without asking". For a program also: "It runs as you, with access to everything on this computer."
- **What is missing is filled in right there:** a field for each key, or the button that signs in in the browser.
  Afterwards the server is added and signed in. Nothing is left to do in Settings.
- **Allow or Decline,** with an optional note. Sesori gets the outcome as a notice, and never sees the keys.
- **A failed try stays on the request** with the reason in plain words and the fields still filled in.
- **The yes counts only for what was shown.** A request can't be changed: to change it, Sesori files a new one, which
  replaces the old. The same goes for the address or command of a server that already exists.
- YOLO never answers it.

### Programs

- The user sees and allows the exact command. Nothing starts before that. A changed command needs a new yes.
- They run as the user, on the computer, in a folder of their own, started when an agent first needs them and stopped
  when idle, removed, signed out or when Sesori ends.
- Keys go in as environment values from the secret store, never in the command, a file or a log. A command that seems to
  contain a key is refused with the hint to use a key field.
- **The version is fixed when the user allows it.** Sesori finds the current version, shows and stores the exact command
  with it, and downloads it then. What that program itself depends on can still change; the page says so. Scripts and
  other commands are kept as typed.
- After 3 stops in 5 minutes Sesori doesn't start it again by itself, and says so.
- If one isn't installed or doesn't start, the server's page and Sesori get the reason in plain words.

## The main decision: Sesori connects, not each coding tool

| | Sesori's bridge connects (chosen) | Each coding tool connects |
|---|---|---|
| Sign-in | Once | Once per coding tool. Sesori can start it in only 3 of 12 |
| Keys | In the computer's secret store | Copied into each tool's own store or config |
| Running agents | At once | After a reload, and not in every tool |
| Who may use it | Checked on every call | OpenCode shows it to everything in the folder |
| Lost | Resources, prompts, and questions the server asks mid-call | Nothing |

**Two fixed tools instead of a longer list.** Agents already have Sesori's own tools. Two more are added: one lists the
added tools an agent may use, with their inputs, and one calls a tool. The list never changes, so a new server needs no
reload, and no coding tool's limit on names or numbers matters. The risk was that a model doesn't think of looking. So
the agent's brief names its servers with one line each. Trial 1 (small model, in Claude Code, Codex and OpenCode 2) found
the service in 155 of 156 runs; no strong model was tested.

- **Names and texts,** worded as tested in trial 1:
  - `list_added_tools` (inputs `server` and `tool`, both optional): "List the tools you can use in other services, such as
    social media, issue trackers, mail or calendars. The user added these services (MCP servers) in Sesori and is signed in
    already. Look here before you say that you have no access to a service, and before you try its website, API or command
    line. Returns each tool's name, description and inputs, for one server or for all. A long list leaves the inputs out;
    give the server and the tool to get them."
  - `call_added_tool` (inputs `server`, `tool`, and `arguments` as an object): "Call one tool of a service the user added in
    Sesori. Take the server, the tool name and the inputs exactly as list_added_tools gives them. If the inputs are wrong
    nothing is called, and the error says what to change."
  - The brief: "Services the user added for you. list_added_tools shows their tools, call_added_tool uses one. Using them for
    your work is approved; only publishing or sending something that people outside see follows the ask-first rule above:",
    then one line per server, such as "Typefully: drafts and scheduling of social posts".
- **A list answer has at most 8,000 characters,** because Codex cuts longer ones out of the middle. Above that it gives names
  and descriptions, and the inputs per tool on request.
- **Inputs are checked before the call**, except for text patterns, which the server checks. An error says that nothing was called, which field is wrong, and the tool's inputs.
  An empty server or tool counts as left out; upper and lower case in a server's name don't matter.
- **The brief says that using these services is approved,** and that publishing or sending something people outside see still
  follows the agent's ask-first rule. Without it, agents stopped to ask even for a draft.
- **The line after a server's name comes from Sesori,** never from the server: from its setup request, or set later with the
  tool that gives a server to an agent. Without one, the name stands alone. No extra field in Settings.

**Coding tools that can't use it:** OpenCode 1, OpenCode before 2.2.0 and DeepSeek adapters before 0.3.0, because they
don't get Sesori's tools at all. Hermes before 1.0.8 can't when its own profile has servers. Muse can, but our tests
don't cover it live.
"Who can use it" says so next to the name of an agent that runs on such a version (for example "Its OpenCode is too old for this"), instead of letting it fail quietly. The page's first line must stay true, so it
reads: "Tools your agents can use in other services. Add a server once and sign in once, for all the agents you choose."
The pictures still show the older line.

## Safety

- Nothing is added, and no address or command changed, without the user's own yes to exactly that.
- Keys and tokens live only in the computer's secret store. They never reach an agent, a log or a file, and the app never
  gets them back.
- Each call checks again whether this agent may use this server and tool.
- A changed address signs the server out, so a token never goes to a new address. Every redirect is refused
  ("Enter the final address"): in the trial, `mcp_dart` alone sent an API key on to another host.
- Only `https`, except for an address on this computer.
- **Tools start as "Always allow"** (the user's choice). What the server says about its tools ("only reads") never
  changes a setting. Only the user does, for each tool. "Off" and "Ask each time" are checked on every call.
- **An approval is checked again when it is answered:** same agent, profile, access, tool setting and address. Otherwise
  it is refused and the agent is told. Waiting approvals are withdrawn when the agent is retired or moved to another
  profile, loses access, the tool is turned off or the server is removed. They follow an agent that changes its coding
  tool.
- **Sign-in addresses that the server names** must be `https` and public, unless the server itself is on this computer.
- **Logs** hold the server's id, the HTTP status and the kind of error, nothing else. `mcp_dart`'s own error texts can
  contain full addresses and commands, so they are never shown or logged, and its log is silenced.
- What a server answers is outside text and is marked as such. Its own texts never go into an agent's brief.

## Technical outline

- **Stored:** one table for servers (profile, name, address or command, names of its environment
  values, kind of sign-in, all agents or chosen, state) with the
  chosen agents and the tools' settings. Names are unique in a profile. Moving or retiring an agent takes it off the
  lists in the same step.
- **Keys and tokens** get their own area in the secret store with its own clean-up: the area for saved Secrets deletes
  at every start what isn't in its list. Each token is its own value, because Windows takes at most 2,560 bytes per
  value. One that still doesn't fit gives a clear error.
- **Client:** `mcp_dart` (MIT) for the connection. The bridge connects on first use and drops the connection when idle.
  We give it our own HTTP client (about 100 lines, proven in trial 2). It talks only to the added address, refuses
  redirects and compressed answers, limits size and time, opens no standing stream, and adds the sign-in itself, so
  `mcp_dart` never holds a token. Browser sign-in uses a second client with the same limits, because the sign-in server
  is elsewhere.
- **Programs** (trial 3): started with the bridge's own `HostProcessService`, connected through `mcp_dart`'s
  `IOStreamTransport`. They get a short list of environment values plus the user's own. To stop one: list its whole
  process tree, close its input, wait 2 s, SIGTERM, wait 2 s, SIGKILL, checking each process's identity before each
  signal. This comes out of `LeftBehindProcessService` as one shared helper, which also closes the same gap for coding
  tools. After a bridge crash, left-over programs are matched by process number and start time, never by name. A failed
  first start is tried once more, because a slow download can break the first one (the retry is still to be tested).
- **Browser sign-in:** the phone or desktop app opens the browser, catches its return and hands it to the bridge. The
  desktop app must listen itself here; today it leaves that to the coding tool. A small service of our own, not the
  coding tools' MCP sign-in, which needs a coding tool. New: finding the sign-in server,
  registering, PKCE, storing and renewing. Typefully, Linear, Notion and Sentry all publish what this needs (checked
  28 Dec).
- **Renewing** happens one at a time per server, because some services accept a renewal token only once.
- **Ask each time** works like a secret run: the call returns at once, the approval waits in the Inbox, and the result
  comes back as a notice. YOLO never answers it. After a bridge restart a waiting approval is withdrawn and the agent is
  told to ask again, as with secrets today.
- **Results:** text only, with a size limit of our own. A use ends after 50 seconds, connecting included, below Codex's 60,
  and says so.
  After a timeout the agent is told that the call may still have gone through, so it doesn't just repeat it. The
  same goes for a program that stops during a call: Sesori never repeats a call that may have run. It sends a call
  again only when the server refused it because it forgot the session.
- **Removing** a server deletes its secrets and ends open approvals.

**Complexity budget.** New: one table group, one service for servers, one client, one runner for programs, one kind of
Inbox request, one dependency. Not added: a proxy address per server, any change to a coding tool's launch, a second way
to start or clean up processes, a second approval system.

## Older versions

- **Older app, new computer:** no "MCP servers" row. An approval for a tool shows its text and says the app must be
  updated to answer. A setup request does the same.
- **New app, older computer:** the row says to update Sesori on the computer.

## Phase 1: the pull requests

Three trials came first, on finding the tools, the HTTP client and running programs; what they showed is in the sections
above. Typefully works with a key after step 4, on Sesori's request after step 7, with browser sign-in after step 9. "Ask each time" comes last, because nothing asks by default. Until then
the server's page offers "Always allow" and "Off".

1. `⚙️ [added-mcp-servers] Connect to an MCP server [step 1/14]`: the client with its limits and errors.
2. `⚙️ [added-mcp-servers] Store MCP servers and use them [step 2/14]`: tables, keys, service; add, change, remove.
3. `⚙️ [added-mcp-servers] Let agents find and call added tools [step 3/14]`: the two tools, access, brief, notice.
   Only adding a server tells the agents chosen by name; one chosen later hears it with step 5. A list with one named
   tool may be longer than 8,000 characters, because cut inputs can't be used. "Ask each time" is refused until step 12.
4. `⚙️ [added-mcp-servers] Add a server with a key in Settings [step 4/14]`: list, add, remove. What the user types in
   the Key field is sent as `Authorization: Bearer <key>`; the storage keeps the header's name and whole value.
5. `⚙️ [added-mcp-servers] Choose a server's agents and tools [step 5/14]`: the server's page.
6. `⚙️ [added-mcp-servers] Let Sesori ask for a server [step 6/14]`: computer; the request, the outcome, and the tool that
   gives a server to an agent or takes it away.
7. `⚙️ [added-mcp-servers] Answer a setup request in the Inbox [step 7/14]`: app; web address and key.
8. `🚧 [added-mcp-servers] Sign in to an MCP server in the browser: computer [step 8a/14]`, then
   `[step 8b/14]`: renewing, “Sign in again” and its To-do.
9. `⚙️ [added-mcp-servers] Sign in to an MCP server in the browser: app [step 9/14]`: Settings, setup request, "Sign in
   again".
10. `🚧 [added-mcp-servers] Run program servers [step 10/14]`: computer; start, stop, clean up, fixed versions.
11. `⚙️ [added-mcp-servers] Add a program server [step 11/14]`: app; Settings and setup request.
12. `🚧 [added-mcp-servers] Ask before a tool runs [step 12/14]`: bridge and shared.
13. `🌿 [added-mcp-servers] Show and answer that approval in the Inbox [step 13/14]`
14. `🌿 [added-mcp-servers] Run the checks and retire the plan [step 14/14]`

Steps 1 to 3 can go out in any release: nothing can add a server before step 4. Steps 1, 2, 3, 6, 8, 10 and 12 don't depend
on the pictures; the others wait for the user's yes to them. Step 6's setup requests (`request_added_server`) go out only
together with step 7: before it the app can show such a request but not answer it.

## Checks (full level, headless iOS simulator plus desktop)

| Flow | iPhone | Desktop |
|---|---|---|
| Add with a key; wrong address; wrong key | x | x |
| Add with browser sign-in; cancel it; renew after a bridge restart | x | x |
| All agents, chosen agents; an agent without access is refused | x | |
| A running agent uses a server added a moment ago | x | |
| Ask each time: approve, deny, always allow, bridge restarted while it waits | x | x |
| Sign-in ended by the service: one To-do, works again after signing in | x | |
| Sesori gives a server to an agent and takes it away | x | |
| Setup request with a key: allow, decline with a note, wrong key, then the right one | x | x |
| Setup request with browser sign-in | x | x |
| Setup request with a program; the command changes: asked again | x | |
| Program: missing, exits at once, crashes mid-call, stops when idle; nothing left after a bridge crash | x | |
| 2.0.1 app with the new computer, new app with a 2.0.1 computer | x | |

Agents: Claude Code, Codex, OpenCode 2 and one ACP tool live. Services: a test server of our own. Typefully once, with
the user's sign-in and drafts only. On a Mac the secret store opens only in signed builds, so the live checks use an
internal build.

## Known limits, accepted

- **Linux computers: only servers that need no key and no sign-in,** web or program, because Sesori has no secret store
  there. Anything else is refused with a sentence that says so. From the code, not run yet.
- **Windows:** `npx` runs through a `.cmd` file, so arguments with `& | < > ^ %` are refused. Programs must be tried on a
  real Windows computer before the release; the trials ran on a Mac only.
- A web server that insists on compressed answers can't be used.
- **A key goes in `Authorization: Bearer` only.** A service that wants it in another header can't be added with a key yet.
- An older web server that answers the first request with 404, 405 or 500 instead of 400 can't be added: it is not asked
  again in the older way.
- Other programs of the same user on the computer can read a running program's environment values. No start avoids that.
- A program installed while the bridge runs is found after the bridge restarts.
- Agents run as the user on the computer, so "who can use it" keeps order between agents. It is not a hard wall.

## To respect when building the screens

- On a phone never say "this computer" (key, command, program, "isn't installed on …"): use the words the app already uses
  for the computer Sesori runs on.
- The program request says that other packages the program uses can still change, next to "It stays on version …".
- Desktop, program that didn't start: the box must not draw a second outline inside the card.
- **Programs don't ship in a release before they ran on a real Windows computer.** Steps 10 and 11 keep them unreachable until then.

## Later, rough

- **Images** in results.
- **Linux with keys and sign-in,** once there is a secret store.
- **Bring over a server** a coding tool already has, with one tap.
- **Standalone sessions,** if wanted.
- **A list of well-known servers** to pick from instead of typing an address.
