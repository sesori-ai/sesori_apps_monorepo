# Sesori Agent Context

## Project And Stakes

Sesori lets developers monitor and control AI coding sessions from phone and
desktop surfaces. A local bridge connects those surfaces to coding backends
through a relay and a plugin boundary.

This is security-sensitive developer tooling. Source-code privacy,
authentication, encryption, and persisted session integrity are high-stakes;
ordinary cosmetic styling should not receive the same verification cost.

## Primary Goal: How The Product Feels

A successful product is defined not by its functionality but by how it makes
the person using it feel. Correct behavior is required, but an app that works
while feeling bad to use has failed its purpose.

- Feel is the sum of every sense the app touches: gestures, animations,
  transitions, scroll behavior, and visual and haptic feedback.
- Content under the user's fingers or eyes must never jump, snap, or scroll
  unexpectedly. State changes get transitions that explain them; gestures
  respond continuously and predictably.
- Prefer designs that leave what the user is reading untouched, such as a
  separate layer with a transition, over in-place relayouts that must fight to
  restore the position.
- Judge every user-facing change by how it feels first, and check it for jumps
  and missing transitions (ideally with a recording on a headless iOS simulator) before
  calling it done. Design reviews describe the motion and feel of each option,
  not only its static layout.
- Do not add sound. Users rarely want audio from these apps, and unexpected
  noise makes them feel bad.

## North Star

Sesori is becoming an ambient developer cockpit:

- Multiple surfaces and multiple bridges are first-class, not future edge cases.
- Backend-specific behavior stays inside its plugin package. Shared code and
  clients consume backend-neutral contracts and declared capabilities.
- Shared business logic stays surface-neutral; phone, desktop, and future web
  shells remain thin.
- Bridge capabilities remain usable headlessly, without a desktop GUI.
- Local E2E and managed trusted modes are separate trust postures. Never weaken
  one to simplify the other.
- Humans and future automation control sessions through the same API seam.

Direction breaks ties between otherwise-good designs. It does not justify
building abstractions before a current requirement needs them.

## High-Level Shape

- `bridge/` is pure Dart and owns the headless bridge plus backend plugins.
- `client/` contains Flutter product shells and pure-Dart shared business logic.
- `shared/sesori_shared/` contains cross-product protocol and crypto primitives.
- The main data path is client <-> relay <-> bridge <-> backend plugin.
- Within a product area, dependencies flow
  `Foundation -> API -> Repository -> Service -> Consumer`. Do not skip layers.

The code is the source of truth for exact files, classes, and current behavior.
Scoped `AGENTS.md` files and deeper docs contain area-specific context. Read
them when the task touches that area or they appear relevant; do not load them
eagerly "just in case."

## Working Rules

- Prefer the smallest change that fully solves the demonstrated problem. Do not
  add machinery for hypothetical consumers, rare timing windows, or future work.
- Load and use `plan-maker` before every substantial change. Skip it only
  for a clearly targeted simple bug fix or clearly targeted simple UI change.
  Treat new features, meaningful refactors, cross-layer/package work, and
  persistence, transport, lifecycle, concurrency, security, or material
  PR-boundary decisions as substantial.
- Plan-maker use does not require a durable plan or multiple PRs. When substantial
  work is one implementation step that fits one coherent PR, make a proportional
  ephemeral plan in chat or outside the repository, then implement the single PR.
  Do not commit or merge a plan file for that case. Use `.plan/active/` only when
  durable multi-step tracking, decisions, handoff, or a PR series will provide
  ongoing value, or when the user explicitly requests a committed plan.
- Strive for feature parity across harnesses. Treat every feature request as
  applying to all backend plugins whose harness can support it; do not enhance
  a single harness unless the user explicitly scopes the request to it. When
  the scope is unclear, ask the user whether it applies to all harnesses or
  one. Where a harness cannot support a capability, surface that limitation
  honestly instead of dropping the feature for everyone.
- Record harness-specific capability gaps in `docs/HARNESS_CAPABILITIES.md`
  (implemented, not implemented, not supported) whenever a capability lands for
  some harnesses but not others, or a harness limitation is verified or lifted.
- Use named parameters with `required`, including nullable parameters. The only
  positional exception is the primary text/message argument of logging APIs.
- The project uses Dart primary constructors shipped in Dart 3.13. This syntax
  is valid and supported by the pinned toolchain; do not rewrite it as invalid
  or replace it with legacy constructor syntax.
- Use enums for simple closed scalar sets and sealed classes for variants that
  carry different data or behavior. Parse external strings at the boundary;
  never use magic strings for domain state or decisions.
- Make impossible state combinations unrepresentable. When variants have
  different valid data, give each sealed variant only its required non-nullable
  fields instead of flattening them into nullable coordination fields, booleans,
  or sentinel values. Model independent state machines as separate sealed types
  and compose their non-null instances.
- Never use an empty string to represent missing data. Use `null` when absence
  is meaningful; do not avoid nullability when it accurately models the domain.
- Bridge code must resolve the user home directory with
  `resolveUserHomeDirectory` from `sesori_bridge_foundation`; never read `HOME`
  or `USERPROFILE` directly.
- For legacy transport omission, prefer an honest `@Default` over nullable
  modern state when one valid meaning exists. Add a dated compatibility comment
  with the legacy rationale and exact cleanup:
  `// COMPATIBILITY YYYY-MM-DD (vX.Y.Z): ...`
  `vX.Y.Z` is the current product version from `bridge/app/pubspec.yaml` (or
  `client/app`), never a library package's own version. Word the cleanup as its
  retiring condition, not a future version.
- Put the marker directly above the field, parameter, or branch it explains,
  inside the enclosing declaration, not above the enclosing function, factory,
  class, or doc comment. Mark the enclosing declaration only when it is itself
  what compatibility retains.
- For database fields that should always contain data after migration, prefer
  an honest backfill and a non-null column. Keep the field nullable when absence
  is genuinely meaningful or no valid backfill exists.
- Never hand-edit generated files. Change their source and run the generator.
- Add or update the relevant `docs/regression/` feature document when adding a
  feature or materially changing existing feature behavior.
- Regression documents track supported behavior, material failure signals, and
  coverage worth executing. Do not leave tombstones for removed routes, fields,
  migrations, flags, or other behavior; remove stale references instead. Record
  absence only when reintroducing the artifact would itself break a live
  capability or security invariant.
- Create and update GitHub PR bodies with real multiline Markdown through
  `--body-file` or stdin; never pass escaped `\n` text.
- Every PR title starts with one implementation-complexity emoji: `🌱` trivial,
  `🌿` straightforward, `⚙️` moderate, `🚧` complex, or `🚨` very complex.
  Complexity is implementation/review difficulty, not the risk rating.
  Single-PR tasks use `<emoji> <normal title>`.
- Every PR body includes concise `## Complexity`, `## What`, `## Why`,
  `## Risk and test focus`, and `## Expected result` sections. State explicitly
  when there is no user-visible or database impact; keep verification as an
  additional section.
- When a PR changes what users see, show it in the body: before and after
  screenshots side by side for layout or styling, and a short recording or GIF
  for motion or multi-step flows. The repository is public, so capture only
  fixture or dev-account data; an image must never show real paths, source
  code, prompts, transcripts, account names, or tokens. Host images on the
  orphan `pr-media` branch under `<pr-branch>/`, link their raw URLs, and keep
  them small. Changes nobody can see need no visuals.
- Assume the user will not inspect local-only changes unless they explicitly say
  they will. Once a task is complete and ready for code review or implementation
  testing, commit, push, and open a PR by default. Leave changes local only when
  the user explicitly requests that.
- When splitting any task across multiple PRs, title every PR
  `<emoji> [<slug>] <description> [step <x>/<y>]`. For planned work,
  `<slug>` is the plan directory name under `.plan`; otherwise choose one
  stable, lowercase kebab-case slug. Keep one total for the whole series.
- Backward and forward compatibility is required only for transport
  contracts exchanged between the client and bridge, because an older app can
  use a newer bridge and a newer app can use an older bridge. Preserve those
  wire contracts with honest defaults or graceful degradation where possible;
  when an older peer cannot support new behavior, surface that limitation
  explicitly instead of silently breaking an existing flow.
- A field added to a model that is stored as JSON (such as chat history parts)
  or sent over the wire must be optional or defaulted: rows stored before it,
  even by internal builds, and older peers lack it, and one undecodable row
  can fail a whole transcript.
- Compatibility baselines include only public production releases. Internal,
  prerelease, development, and otherwise unpublished builds do not create a
  compatibility obligation. Breaking changes between internal releases are
  explicitly allowed and should normally replace the old implementation
  cleanly. Never infer a migration or compatibility requirement merely because
  code existed on `main`, carried an internal tag, or was exercised by an
  internal build. When state, storage, a route, or a wire shape appeared only in
  those builds, remove the obsolete code, models, tests, and handlers; do not
  add migrations, fallbacks, shims, dual reads/writes/routes, or retained
  contracts solely for unpublished peers. Preserve compatibility only when the
  behavior actually reached a public production release or the user explicitly
  requires it.
- Dart/Flutter modules and plugin interfaces/packages have no external
  consumers outside this repository and update together. Do not add
  compatibility shims, optional parameters, or legacy API paths for those
  internal contracts; update every in-repository consumer in lockstep instead.
- A recovered failure that continues must remain observable. Do not add a
  redundant log when the error is rethrown or returned as an explicit failure.
- A failure response sent to a remote client does not replace a useful local log
  when only that log retains the original error, stack trace, or operation context.
- Preserve diagnostically useful errors, stack traces, paths, identifiers, and
  operation context in local bridge and client logs. Logs are not submitted
  automatically; users choose whether to inspect, anonymize, and share them.
  Strip only known user data that has no debugging value (for example prompt or
  transcript content), and remove that field selectively rather than suppressing
  an entire error or category because it might contain sensitive data.
- When translating a caught error into another error, retain the original in a
  typed `innerError` or `cause` field instead of discarding it. Keep the
  wrapper's presentation privacy-safe when the original may contain sensitive
  payload data.

## Delivery Over Bookkeeping

- Bookkeeping serves delivery; it is not a separate deliverable to perfect. Keep
  decisions, supported behavior, meaningful verification, blockers and remaining
  work useful. Apply this principle to plans, trackers, PR bodies, evidence,
  skills and review feedback, including instructions to keep them synchronized.
- Correct inaccuracies when they could change an implementation, safety,
  release, review or handoff decision. Do not chase harmless estimate drift,
  cosmetic wording, incidental counts or historical minutiae. Estimates are
  estimates; update them when the difference changes the work, not merely
  because reality differs. This is a general consequence-based rule, not an
  exception limited to line counts.
- Never create a commit, standalone PR or fresh review cycle solely to polish
  inconsequential bookkeeping. Batch useful documentation and acceptance notes
  into the current implementation change or the next substantive PR. The
  default publication rule does not require a separate bookkeeping PR.
- Apply the same judgment to review comments: explain why an immaterial nit
  needs no change instead of feeding another fix/push/review loop. Do not
  conceal failed checks, unsupported claims, material gaps or unsafe guidance.
- Decline a review "fix" that would move code away from the North Star or a
  stated product direction, and say why. When several review rounds cluster on
  one seam, fix the seam once or raise it as a design question instead of
  patching each finding.
- If a standalone routine documentation-only PR is necessary, squash-merge once
  required checks and repository protections allow; do not wait for automated
  review comments. Arrange one post-merge comment check about 20 minutes later
  through a native asynchronous wake-up, never a blocking wait or polling loop.
  Fold meaningful late findings into follow-up work. This fast path does not
  bypass review of code, security, release authority or substantive contracts
  merely because their changes happen to be written in Markdown.

## PR Sizing And Review Convergence

- Target **~1,500 changed lines per PR as a soft cap**. Count additions plus
  deletions across the whole diff against its merge base, including production
  code, tests, docs, and generated files. Line count is not a quota to fill.
- Aim considerably lower for lifecycle, concurrency, security, cross-layer, or
  otherwise complex changes.
- Larger coherent PRs are acceptable when most churn is generated boilerplate,
  such as Drift output that can exceed 1,000 lines for one new table. Report
  generated versus authored churn, explain substantial overages, and keep
  generated output with its source.
- Prefer smaller independently valid PRs whenever a clean split exists. Each
  split should compile, have focused verification, and remain reviewable without
  artificial compatibility code created only to bridge the split.
- Clean PR splits are always approved and encouraged. Never ask permission only
  to split approved work, including when review feedback grows the change or an
  estimate was wrong. This approval does not cover unrelated features,
  considerable refactors, or other substantive scope expansion.
- Every pushed commit starts another AI review wave over the **entire PR**, not
  only the new commit. Oversized diffs invite fresh findings in already-reviewed
  areas and can create a costly fix/push/full-re-review loop instead of
  converging.
- Measure before the first push and reassess before each follow-up push. When an
  open PR significantly exceeds the soft cap and a clean decomposition exists,
  stop feeding the review loop with more fix commits. Preserve published and
  reviewed history, explain the replacement or extraction, and move remaining
  work into smaller coherent PRs. Never rewrite published history or force-push
  solely to manufacture a split.

## Code Quality And Change Risk

- Leave touched code cleaner and simpler than you found it when the
  improvement is small and local: a clearer name, a short extraction of
  duplicated logic, a removed dead branch, less mutable state. Do it inside
  the change you are already making.
- Every change is a regression risk. Weigh a quality improvement against the
  chance of introducing a bug and the review cost, not only against the
  theoretical gain. Prefer no change over a marginal cleanup of working code.
- Never let "improve quality" widen a task into a tangent refactor. If a
  worthwhile improvement is more than a few localized edits, finish the
  requested work first and propose the refactor separately with its
  approximate size, as the refactor rule under Verification And Review
  requires.
- Remove what your change makes obsolete. When new code supersedes existing
  code — a replaced mechanism, a guard or dedup that a new owner now enforces,
  or a dead branch, parameter, model, test, or document — delete it as part of
  the same task without asking. This completes the change rather than widening
  it: keep the removal in the same PR when it stays small, otherwise land it as
  the next PR of the same task. Before deleting, confirm that nothing live
  still depends on it, including a released peer's wire contract.
- Low risk means small diffs, reusable code, and classes with few mutable
  fields and one clear owner of each piece of state. Prefer composing small
  immutable values and sealed types over adding coordination fields to an
  existing class.
- Write for the maintainer years from now: obvious control flow, no clever
  tricks, and no machinery whose purpose is not visible from its call sites.

## Analytics

- When adding a user-facing feature or action, consider whether analytics would
  answer a product decision, activation/retention question, or feature-adoption
  question. Do not track every tap. Load
  `.agents/skills/add-analytics/SKILL.md` for the event-design, privacy,
  architecture, and reporting checklist.
- Instrument the authoritative outcome rather than a UI proxy, use closed
  bounded parameters, and never report source code, prompts, transcripts,
  paths, names, raw error text, or raw/hashed entity identifiers.
- The closed event source of truth lives under
  `client/module_core/lib/src/foundation/models/product_analytics/`. Consumers
  use `ProductAnalyticsService` for account-linked events and
  `InstallationAnalyticsService` only for the approved account-less login
  funnel. Product shells never send arbitrary names or parameter maps.

## Verification And Review

- For localized production changes, run directly relevant tests and analyze the
  owning package or module. CI runs the full test and analyzer matrix; investigate
  failures reported by the PR monitor rather than duplicating that matrix locally.
- CI checks `dart format` on every tracked, non-generated Dart file in `bridge/`,
  `client/`, `shared/` and `tool/`. After `dart pub get`, run `tool/dart_format.sh <directory>...` from the
  repository root to format, or add `--check` to check as CI does. The script
  owns the generated-file exclusions.
- To check bridge behavior live without an account or a live server, use
  `tool/local_bridge/` (see its README).
- Instruction, documentation, plan, agent, and skill changes need only their own
  relevant validation. Do not run Dart/Flutter suites for non-code changes.
- Add tests only when they provide meaningful confidence; do not create tests
  solely to satisfy a process checklist.
- Do not rerun an unchanged passing command or reread unchanged files solely for
  additional confidence. Expand verification only when impact or a failure gives
  a concrete reason.
- Architecture review is handled by two skills — `architecture-plan-review`
  and `architecture-implementation-review` — that are architecture reviewers,
  not general implementation or code correctness reviewers. Invoke them only for
  architecture-bearing production work: new or moved production classes/files,
  dependency or DI ownership changes, public/wire/persisted contracts,
  cross-layer flow, lifecycle triggers, or shared boundaries. Both skills are
  invoked through a sub-agent: ask a sub-agent to perform the review using the
  skill, rather than loading the skill directly in the main agent context.
- Do not invoke the architecture reviewers for docs, instructions, agent/skill
  definitions, tests-only edits, formatting, copy, localized bug fixes, ordinary
  method logic, or non-architectural tooling changes. Broader wording in
  reviewer metadata applies only within this architecture scope.
- Apply valid `architecture-plan-review` findings directly without re-reviewing
  the fixes. A too-vague rejection may be reviewed once more after clarification;
  if it is rejected as too vague again, ask the user how to proceed. Considerable
  plan changes caused by new findings or user requests may also be reviewed again.
- Use `architecture-implementation-review` at most twice before asking the user
  how to proceed. If rejection is based only on an explicitly approved user
  decision, that decision supersedes the review; do not re-review or re-litigate
  it.
- Prefer a Git-defined implementation-review scope such as the current branch
  against `main`, a commit range, the last N commits, or a PR. File or directory
  scopes are also valid when useful; the reviewer uses Git history and diffs
  where available to avoid treating pre-existing code as part of the change.
- Do not let implementation review expand the work into a broad cleanup. If a
  finding would move, rename, or refactor pre-existing files, classes, or
  architecture beyond the current request, ask the user whether that scope
  expansion is acceptable before making it.
- These review rules supersede broader requirements in older roadmap or plan
  documents.
- Cleanup and refactoring are acceptable when the value is clear. Before a
  considerable refactor, explain its approximate size and ask the user to
  approve it. Prefer a dedicated PR without unrelated functionality changes
  when practical. Removing code that your own change made obsolete never needs
  this approval.

## Repeated Pitfalls

- Do not solve speculative edge cases with broad locks, registries, lifecycle
  machinery, or abstractions unless a plausible flow and meaningful impact exist.
- Edge cases are infinite; completeness is not the goal. Guarding a state no
  current flow produces adds code to the path that runs constantly, in order to
  defend a path that never runs. That trade is a net loss: the guard itself
  becomes a new failure point. Prefer leaving the unreachable case unhandled.
- Before adding a guard, name the concrete flow that reaches the bad state and
  the damage if it does. If you cannot name a real caller or sequence that
  produces it, do not write the guard. "An API technically accepts it" and "a
  misbehaving or future client might" are not flows.
- Defensive depth must stay proportional to damage. A rare case that degrades a
  screen, fails one request, or shows a stale value does not justify tree walks,
  cascade checks, extra queries on hot paths, or new coordination.
- Weigh every defense and compatibility measure as effort-versus-damage: the
  probability of the case actually occurring times the harm when it does,
  against the complexity the measure adds everywhere it touches. When the
  damage is very low — cosmetic residue, a slightly wrong display for old data,
  a rare leaked local file, a stale value that self-corrects — accept it and
  add nothing, even when a fix is straightforward.
- This explicitly covers low-damage backward compatibility: a new feature does
  not owe migrations, schema changes, backfills, or fallback paths just so
  pre-existing sessions or rows render perfectly. If the worst outcome for old
  data is a minor visual or informational imperfection, ship without the
  compatibility machinery and leave old data as-is. Reserve compatibility work
  for real damage: data loss, broken core flows, security, or a violated
  public wire contract.
- Enforce an invariant at the one place that owns it, on the entity the caller
  named. Do not extend it outward to parents, children, families, or related
  entities in case someone reaches them another way.
- Do not let backend concepts, identifiers, payload assumptions, or behavior
  escape the owning plugin package.
- Do not enter a verification spiral: once relevant evidence passes and inputs
  have not changed, finish the task.
