# relay-key-pinning tracker

Decisions answered on 2026-12-14; see [PLAN.md](PLAN.md#decisions).

| Step | Repo | Title | Depends on | Status |
|---|---|---|---|---|
| 1 | monorepo | 🌱 [relay-key-pinning] Raise the plan [step 1/7] | — | merged (#3313) |
| 1b | monorepo | 🌱 [relay-key-pinning] Tighten the plan after review [step 1b/7] | 1 | in PR |
| 2 | auth server | 🚧 [relay-key-pinning] Auth server key directory for bridges and devices [step 2/7] | — | in PR (sesori_auth_server#138) |
| 3 | monorepo | ⚙️ [relay-key-pinning] Shared Ed25519 helpers and handshake v2 models [step 3/7] | — | merged (#3316, 87692ffbc5) |
| 4 | monorepo | 🚧 [relay-key-pinning] Bridge identity key and verified handshake [step 4/7] | 1b, 2, 3 | merged (#3317, a1e47e29d4) |
| 5a | monorepo | 🌿 [relay-key-pinning] Desktop bridge key registration and endpoint overrides [step 5a/7] | 1b, 2, 3 | merged (#3318, 4679b56e0a) |
| 5b | monorepo | 🚧 [relay-key-pinning] Client device key, verified handshake and per-bridge room key [step 5b/7] | 5a | merged (#3320, f76f61952e) |
| 5c | monorepo | ⚙️ [relay-key-pinning] Client refusal states [step 5c/7] | 5b | in PR (#3322) |
| 6 | monorepo | 🌱 [relay-key-pinning] Reconcile security and regression docs [step 6/7] | 4, 5c | merged (#3324, b7a52e2691) |
| 7 | monorepo | 🌿 [relay-key-pinning] Run the verification matrix and retire the plan [step 7/7] | 6 | not started |

Gate: step 2 must be deployed before a release ships steps 4 and 5. The later flag flip (`legacyClientsRefused` on by
default, about March 2027) is tracked outside this series.
