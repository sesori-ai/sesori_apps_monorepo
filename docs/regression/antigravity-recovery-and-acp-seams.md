# Antigravity Recovery Foundations and ACP Seams

## Status and scope

Registered local-runtime behavior over the shared ACP seams. No ordinary-read scan, database migration, history
deletion, token inspection, ambient credential access or managed installation is introduced by activation.

## Supported behavior

- Antigravity reads no profile files for session metadata. It does not override the generic cold-connection
  `recoverSessionDirectories` seam, so session cwds come only from Sesori's database, live bindings and standard
  `session/list`. Sesori never opens Google's SQLite, brain or token files.
- `AcpPendingRegistry` supplies only neutral pending lifecycle and attribution routing. Stock/Cursor/DeepSeek keep
  their existing policy; Antigravity continues through its service/repository. Ambiguous requests cannot use an
  active-turn guess, create pending UI or approve a tool. Antigravity declines ambiguous permission requests with a
  cancelled outcome, not a protocol error. Existing reply, session-cancel and disposal behavior remains.
- Residency defaults to load-first. A resume-first override chooses resume only when advertised; load is its fallback
  when resume is unavailable. Neither preference retries arbitrary errors using the other RPC. Existing transient
  retry-on-next-turn and permanent-unsupported memoization remain unchanged. History replay always uses load.
- Each live/replay process receives a fresh output-interceptor pair from the policy hook. Null stream policies retain
  default behavior. `AcpStdioClient` remains responsible for interception before decoding/logging and for failure
  cleanup; callback state is not shared by composition between live and replay processes.

## Failure signals and coverage

- Reading Google profile files for session metadata, or scanning on ordinary reads, is a regression.
- A non-stock registry bypassing attribution/cancellation, a resume preference changing replay, error-triggered
  alternate-RPC retry, or any process skipping its pre-log output policy is a regression.
- `antigravity_interaction_service_test.dart`: neutral ambiguous-attribution rejection through actual ACP response
  encoding, plus existing permission/question/cancellation coverage.
- `acp_recovery_seams_test.dart`: all preference/capability combinations, no alternate retry after an error, directory
  authority in both arrival orders without spawning, actual load/resume cwd after a persisted prime, deletion of
  recovery fallbacks, non-stock routing/pending lifecycle, and fresh live/replay stdout/stderr policies.
- Existing ACP approval/project/resume/reconnect/replay/output tests and Cursor/DeepSeek registry tests retain their
  owning behavior. Composed fake lifecycle evidence is indexed in `antigravity-persistent-composition.md`; final L5 Full remains a later gate.
