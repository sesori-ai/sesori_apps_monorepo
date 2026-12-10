// The skill every Sesori profile starts with, shared with everyone in it: how
// to title and describe a pull request. `LearningService` writes it once per
// profile.

const String prFormatSkillName = "PR format";

const String prFormatSkillDescription =
    "How to title and describe a pull request: complexity emoji, series titles, body sections and screenshots.";

const String prFormatSkillText = """
Use this whenever you open or retitle a pull request. A repo's own AGENTS.md or PR template wins where it differs.

## Title

- Start the title with one implementation-complexity emoji: `🌱` trivial, `🌿` straightforward, `⚙️` moderate, `🚧`
  complex, `🚨` very complex. It rates implementation and review difficulty, not risk. A single PR is titled
  `<emoji> <title>`.
- A PR in a series is titled `<emoji> [<slug>] <description> [step <x>/<y>]`. `<slug>` is a stable kebab-case slug for
  the series; keep one total for the whole series.

## Body

- Write short `## Complexity`, `## What`, `## Why`, `## Risk and test focus` and `## Expected result` sections, as
  real multiline Markdown (for example through `--body-file` or stdin).
- Say so explicitly when there is no user-visible or database impact.
- Verification goes in an extra section.

## Screenshots

When a PR changes what users see, show it: before/after screenshots for layout, a short recording for flows. Use
fixture or dev data only, with no secrets, tokens or private user content in the capture, and follow the repo's own
image-hosting rule.
""";
