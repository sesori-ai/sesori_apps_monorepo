# Agent worktrees: the bridge places them and cleans them up

## Status and scope

- Date: 2026-12-12. Planning base: `origin/main` at `387c56e87f`.
- Goal: the bridge owns where Sesori agents put their git worktrees, remembers which agent made each one, and removes
  it once its PR has merged and its agent is done with it. Today these are only rules in the orchestrator's memory:
  - worktrees go under one root (`~/.claude-worktrees/<repo>/<name>`);
  - stray worktrees are removed when merged and clean, or when older than 7 days;
  - a live agent's worktree is never removed, only after its whole series is done.
- Phase 1 is detailed below and is this plan's PR series. Later phases are what-and-why bullets only. Each becomes its
  own plan when it starts.
- Phase 1 is bridge-only: no wire, client or relay change.

## Current behaviour (from the code)

- **Agents run in the project folder, not a worktree.** `create_agent` resolves `folder` to a catalog project
  (`SesoriAgentService.createAgent` and `_projectOf`, `bridge/app/lib/src/services/sesori_agent_service.dart`) and
  starts the session there through `createSesoriSession`. Agents then make worktrees themselves with
  `git worktree add` through their harness's shell. The bridge never sees those worktrees.
- **Nothing tells agents where to put worktrees.** The orchestrator's playbook
  (`bridge/app/lib/src/routing/sesori_mcp/groups/agents/sesori_playbook.dart`) and the agents' brief
  (`SesoriAgentService.brief`) don't mention them. The rules live only in the user's memory.
- **The bridge already has a worktree stack, for 1.x sessions.** A 1.x session can get its own worktree:
  - `WorktreeService` (`bridge/app/lib/src/services/worktree_service.dart`) names, creates, recreates and removes
    them.
  - `WorktreeRepository` (`bridge/app/lib/src/repositories/worktree_repository.dart`) does the git work. It places
    worktrees at `<root>/<project folder>-<path hash>/<slug>` (`worktreePathFor`). The root is
    `sesoriWorktreesDirectory()`, which is `~/.sesori/worktrees`
    (`bridge/sesori_bridge_foundation/lib/src/sesori_data_directory.dart`). `isValidWorktreePath` only lets the bridge
    delete paths under that root.
  - Git calls are in `bridge/app/lib/src/api/git_cli_api.dart`. `inspectWorktreeSafety` runs `git status --porcelain`,
    which counts untracked files too, and checks for commits on no branch. `removeWorktree` runs a non-forced
    `git worktree remove`.
  - The session row keeps that worktree (`bridge/app/lib/src/api/database/tables/session_table.dart`). Agents' own
    worktrees have no row anywhere.
- **Signals the cleanup can use:**
  - Agent liveness: `SesoriAgent.pause`, retirement (`retiredAt` in
    `bridge/app/lib/src/api/database/tables/sesori_agents_table.dart`), and a running turn
    (`hasRunningTurn`, as `AgentWorkLoopService._check` uses it in
    `bridge/app/lib/src/services/agent_work_loop_service.dart`).
  - Whether the agent is done: open and blocked items on its work list (`WorkListService`, `WorkItem.state` in
    `bridge/app/lib/src/repositories/models/work_item.dart`).
  - PR merge state: the PR monitor emits `PullRequestSettled` (`merged`) for watched PRs
    (`bridge/sesori_tool_pr_monitor/lib/src/services/models/pull_request_settled.dart`), and
    `WorkLinkPullRequestListener` resolves work links from it. Neither the event nor the snapshot names the PR's head
    branch: the query in `bridge/sesori_tool_pr_monitor/lib/src/api/gh_cli_api.dart` fetches `headRefOid` and
    `baseRefName` but not `headRefName`. So nothing links a worktree to its PR today.
  - A periodic pass: `ScheduledTaskTimerListener`
    (`bridge/app/lib/src/listeners/scheduled_task_timer_listener.dart`) already runs the task, duty and script passes
    every 30 seconds.

## Phase 1: the bridge creates, tracks and cleans agent worktrees (detailed)

### Decisions

- **Root.** Agent worktrees go under the bridge's existing root through `worktreePathFor`, as
  `~/.sesori/worktrees/<project folder>-<hash>/<branch slug>`. The branch slug is the branch name with `/` turned
  into `-`. This reuses the path the bridge already owns and may delete. A user-chosen root needs a setting (see the
  UI section), so phase 1 does not have one.
- **The bridge creates them.** A new `create_worktree` tool records the row right after git succeeds. That is the one
  place that knows agent, repo, branch and path for certain, so nothing has to be guessed later from paths or
  timing. Worktrees an agent still makes with plain `git worktree add` stay untracked and are never touched. That is
  an honest limit for phase 1.
- **The tools go in the existing `agents` group.** A new tool group would add a new switch to the app's agent-tool
  settings, which is UI work.
- **Linking a worktree to its PR is by branch, checked at cleanup time.** The pass asks `gh` about the worktree's
  branch only for candidates that already passed the local checks. The PR monitor is not extended, and no settle
  listener is added.
- **Removal rule.** A tracked worktree is removed only when all of these hold:
  1. Its agent is not live: it is retired, or it is not paused, has no running turn, and has no open or blocked work
     items. "Whole series done" is the list being empty, because a series keeps open or blocked items until its last
     step.
  2. Its branch's PR is merged, and the PR's head commit equals the worktree's `HEAD`, so no commit made after the
     merge is lost.
  3. `inspectWorktreeSafety` reports it clean: no changes, no untracked files, no commits on no branch.
  4. Its path is under the bridge root.

  Removal is a non-forced `git worktree remove` followed by deleting the row. If a worktree's folder is already gone,
  the pass drops only the row, or runs a `git worktree remove --force <path>` scoped to that one worktree. It never
  runs a repo-wide `git worktree prune`, which would also drop an unrelated worktree's registration, such as a manual
  worktree on an unmounted drive.
- **Dry run first.** `list_worktrees` shows each tracked worktree with what the pass would do and why. It ships in
  step 2, one PR before anything is ever removed.

### Steps

| Step | Title | Content |
| --- | --- | --- |
| 1/5 | `🌱 [agent-worktrees] Raise the plan` | This plan and its tracker. |
| 2/5 | `⚙️ [agent-worktrees] Create and list agent worktrees` | See below. |
| 3/5 | `🚧 [agent-worktrees] Remove merged agent worktrees` | See below. |
| 4/5 | `🌱 [agent-worktrees] Regression docs` | Reconcile the docs that steps 2 and 3 touched. |
| 5/5 | `🌿 [agent-worktrees] Verify and retire` | Run the L3 matrix below, record it, and move the plan to `.plan/completed/`. |

**Step 2: create and list.**

- Add a `sesori_agent_worktrees` table: `id`, `agentId` (foreign key to `sesori_agents`, cascade), `projectId`,
  `path` (unique), `branch`, `createdAt`. Write its migration and a migration test (schema 47 → 48 in
  `bridge/app/lib/src/api/database/database.dart`).
- Add `AgentWorktreeRepository` over that table.
- `create_worktree(folder?, branch, base?)` is open to the orchestrator and to agents:
  - `folder` defaults to the caller's project and is resolved like `_projectOf`.
  - If `branch` already exists, the worktree checks it out (`addWorktreeOnBranch`). This is how stacked steps work.
  - Otherwise it makes a new branch from `base`, or from the freshly fetched default branch
    (`resolveBaseBranchAndCommit(refreshOrigin: true)`), through `addWorktreeOnNewBranch`.
  - It refuses a call with no `folder` from a project-less caller (the orchestrator's session has no project, so it
    passes a `folder`), a folder that is not a git repository with a commit, a taken path, and git
    failures. Each refusal has its own message.
  - It returns the path.
- `list_worktrees(agent_id?)` lists the caller's own worktrees. The orchestrator can pass an agent id, or list all of
  its profile's worktrees. Each line has the branch, the path, and the verdict "would remove" or "kept: <reason>",
  computed by the same `AgentWorktreeCleanupCalculator` that step 3 runs. That calculator lands here, without the
  removal.
  - As built: the calculator lives in `services/`, and `AgentWorktreeService.verdictOf` is the entry point step 3
    reuses. A gone folder reads "would forget: its folder is gone", a failed `gh` call reads "kept: could not check
    its PR", and the orchestrator's whole-profile list includes retired agents' worktrees.
- Add `pullRequestForBranch` to the PR monitor's `GhCliApi` (`gh pr view <branch> --json state,headRefOid`, run in
  the worktree), and export it for the app.
- Tell agents where worktrees go:
  - add one line to the `agents` group `instructions`: "Prefer create_worktree for git worktrees; Sesori removes them
    after their PR merges and your work list is empty. If your instructions name another worktree folder, follow
    them." It must not contradict a user's own worktree-folder rule until the folder setting is decided;
  - add one line to the playbook for the orchestrator's own worktrees, softened the same way.
- Tests: repository, migration, tool refusals and success against a real temporary git repository (as
  `worktree_service_git_test.dart` does), and every calculator verdict.

**Step 3: remove.**

- Add `AgentWorktreeCleanupService.runDue()`. It loads the tracked rows, checks liveness and work lists from the
  database, then `inspectWorktreeSafety`, then `pullRequestForBranch` only for the candidates still left. It removes
  through a new `WorktreeRepository.removeAgentWorktree` (a non-forced `git worktree remove`; the existing
  `removeWorktree` runs a repo-wide prune first, so it is not used) and deletes the row. Every removal and every failure is logged with
  `Log`.
- It runs from `ScheduledTaskTimerListener`, at most once an hour and once soon after start, so `gh` calls stay rare.
- Add `remove_worktree(path)`. It lets an agent drop one of its own worktrees early and applies the same rule,
  except the "agent is live" check, because the caller is the agent itself.
- Tests: every rule clause blocks removal on its own; a gone folder; a failed `gh` call keeps the worktree; a failed
  removal keeps the row. In the gone-folder case, a second missing worktree in the same repository that Sesori did not
  make keeps its git registration.
- As built: `AgentWorktreeService.cleanUp` serves both the pass and `remove_worktree`, and runs the local checks again
  with the freshly loaded agent right before removing, so an agent that resumed during the PR lookup keeps its
  worktree. A removal git refuses reads "kept: git could not remove it".

### Complexity budget

- **New persistent state:** one table. It is needed because no existing row knows an agent's worktrees.
- **New in-memory state:** one "last ran at" time for the hourly gate.
- **Not added:**
  - no listener on PR settles, work-item completion or retirement (the hourly pass covers all three);
  - no `headRefName` in the PR monitor's snapshot or events;
  - no adopting of untracked worktrees;
  - no forced removal;
  - no branch deletion, because `git branch -d` refuses squash-merged branches and `-D` is destructive;
  - no setting.

### Evidence and accepted risk

- **Evidence:** orchestrators clean worktrees by hand today, and removing a worktree that a resumed agent still used
  has stranded that agent. That makes this an ordinary user flow, not a theoretical one.
- **Accepted risks:**
  - An agent that finishes its list and is handed the next step within the hour may lose a merged worktree it no
    longer needs. Its next step makes a new worktree from `origin/main`, or checks out the existing branch again.
  - A closed, unmerged PR's worktree stays until a later phase.
  - Leftover local branches stay.

### Cleanup assessment

- This makes the orchestrator's hand-cleaning rule obsolete for tracked worktrees. The memory rule is retired after
  step 5, outside this repository.
- The 1.x session-worktree code stays: 1.x sessions still use it, and `sesori-1x-removal` owns it. Step 2 adds a
  line to `.plan/active/sesori-1x-removal/CLEANUP.md` noting that `WorktreeRepository`'s create, safety and remove
  methods and `worktreePathFor` are now shared with agent worktrees, so the 1.x removal must keep them.
- No other cleanup was found.

### Verification

- **Regression docs:** `docs/regression/sesori-mcp.md`, covering the tools, the agents-group instructions line, and
  the L2 and L3 rows. Steps 2 and 3 update it with their behaviour, and step 4 reconciles it.
- **L2:** the tests named in steps 2 and 3, plus analyze and format for `bridge/app` and `bridge/sesori_tool_pr_monitor`.
- **L3 (step 5):** run on an isolated HOME (`env -i`, `l3-sandbox.sh`), with a test bridge and the scratch PR
  repository's token only.
  - The harnesses are Claude Code and one ACP harness. The tools are harness-agnostic Sesori MCP tools, and these two
    cover both injection paths.
  - An agent makes a worktree with `create_worktree`, pushes a branch and opens a PR in the scratch repository.
  - `list_worktrees` shows "kept: PR not merged". After the merge it shows "kept: agent has open work". With the
    list empty it shows "would remove", and the pass removes the worktree.
  - A dirty worktree is kept, a live agent's worktree is kept, and a worktree made with plain `git worktree add` is
    never listed or touched.
  - There is no UI, so no simulator run is needed.

### L3 results (step 5, 2026-12-12)

Run on main `474b583655` plus this step's fix, on slot 1 with a test bridge under `env -i` and an `l3-sandbox.sh`
HOME (`check` all PASS, deleted afterwards). Claude Code 2.1.345 ran on 9router `test-oai`. The orchestrator and the
two agents, WT Alpha and WT Beta, called the tools, and the test runner did the git pushes and PRs through the
sandbox `gh` shim, which held only the scratch-repository token. Scratch PRs #26-#28 were squash-merged, and their
branches were deleted afterwards.

| Check | Result |
| --- | --- |
| `create_worktree`, new branch, under `~/.sesori/worktrees/<repo>-<hash>/` | PASS |
| `create_worktree`, branch only on origin: checked out at its tip, tracking `origin/<branch>` | PASS |
| Orchestrator `list_worktrees`: "kept: no PR for its branch", then "kept: PR not merged" | PASS |
| After the merge: "kept: its agent has open work"; with the list empty: "would remove" | PASS |
| Dirty worktree: "kept: uncommitted changes"; deleted folder: "would forget: its folder is gone" | PASS |
| An agent's own list is not held by its own running turn | RED, then fixed in this step and PASS on rerun |
| Pass at bridge start: removes the merged clean worktree and keeps its branch; forgets the gone folder | PASS |
| Pass keeps the dirty worktree and the one whose agent has open work | PASS |
| A missing worktree made with plain `git worktree add` keeps its registration; no `git worktree prune` | PASS |
| `remove_worktree` refuses another agent's path | PASS |
| `remove_worktree`: own merged worktree removed while its caller has open work; own dirty one kept | PASS |
| ACP harness | Not run: the tools do not depend on the harness, and ACP injection is covered by the `sesori-mcp` L3 row |

- **Red, fixed:** an agent's own `list_worktrees` read "kept: its agent is working" for every worktree, because
  the turn asking was counted as the agent working. `AgentWorktreeService.verdictOf` now ignores the asking
  session's own turn, and `agent_worktree_service_test.dart` covers it. The orchestrator still sees the agent as
  working.
- **Setup note:** under a sandbox HOME, Xcode git's built-in `osxkeychain` credential helper hangs. Runs must set
  `GIT_CONFIG_NOSYSTEM=1` and use `gh auth git-credential` from the shim.

## Later phases (rough)

- **Adopt stray worktrees.** Sweep worktrees that were made outside `create_worktree`: in-repo `.worktrees/` or
  `.claude/worktrees`, other sessions' worktrees, `~/.claude-worktrees`. Remove them when merged and clean, or when
  older than 7 days. This is where most of today's clutter is, but deleting worktrees the bridge didn't make needs the
  user's opt-in.
- **Start an agent inside its worktree.** Let `create_agent` take a worktree, so the harness's working directory is
  the worktree itself. Removal would then also wait for the session to end.
- **Coding users' own sessions.** Offer `create_worktree` to outside sessions that have the agents tools, so
  non-Sesori agents get the same placement and cleanup.
- **Abandoned work.** Closed, unmerged PRs and worktrees with no PR after their agent retires, plus pruning their
  local branches.
- **Harness-native worktrees.** Point a harness's own worktree feature, such as Claude Code subagents'
  `isolation: worktree`, at the bridge root.

## Needs a UI/placement decision from Sesori

- **Worktree root setting.** Some users want worktrees under their own root, such as `~/.claude-worktrees`. The
  proposal is one path field, "Agent worktree folder", with a reset to default. It would sit in the bridge settings'
  agent-tools section (mobile Settings and the desktop settings screen). The bridge would apply it to new worktrees
  only.
- **Seeing and cleaning an agent's worktrees.** The proposal is a "Worktrees" row on the agent's detail page. It
  would list each worktree with its branch and its verdict, the same data as `list_worktrees`, with a "Remove now"
  action that applies the same safety rule.
- **Opt-in for stray worktrees (later phase).** The proposal is a toggle, "Also clean up worktrees Sesori didn't
  create", in the same settings section. The alternative is a question page that lists the candidates the first time
  any are found.
