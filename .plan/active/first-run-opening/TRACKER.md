# The calmer first-run opening, phase 1: tracker

| Step | Status | PR | Notes |
| --- | --- | --- | --- |
| 1/9 Plan | Done | #3447 | The no-AI layout and the smoother ring motion go on the round-4 review page. |
| 2/9 The ring speaks, in Prego | Waiting | | Waits for the motion answer on question page `question-page-c01d6fb7e27da51eeeaab882fe41f67b` (yes, yes with tweaks, or no); `proposal/first-run-no-ai-state` is only the starting point. |
| 3/9 The opening in Sesori's chat: layout and pacing | In review | #3449 | Speaking is off (resting ring) until step 2 lands; `streamsAssistantText` is deferred to the step that wires speaking. The opening shows only harness dividers and Sesori's text; an error in the first turn shows the normal transcript. A pointer or key on the hidden composer reveals it, and with a screen reader on it shows from the start; so does the first turn going idle (with or without text) or `SesoriOpening.composerMaxWait` (7 s), whichever comes first. A page or To-do answer already in the chat (`hasUserAnswer`, from `SesoriNoticePagesAnswered`) ends the opening like a send, and so does an older page (`olderMessagesCursor`), which a fresh chat never has. A chat already settled on its first state is marked done at once, and once done it never shows the opening again. A retry shows its status card under the lines, and the lines are selectable. |
| 4/9 The ring flies to the header and docks | Not started | | |
| 5/9 One-tap card for the opening's own questions | Not started | | Adds the optional `SesoriInboxPage.opening` marker. Report an unknown `opening` marker with `FailureReporter.recordFailure` alongside the local `loge`. Update the required Dart constructor callers with `opening: null`. Older installed apps will still see these pages in the Inbox; that is accepted. |
| 6/9 First-turn guidance in the round-4 voice (bridge) | Not started | | Sets the `opening` marker (tool argument and one column). Merges after step 5. |
| 7/9 Picker paced like the opening, no-AI layout | Not started | | Not waiting: keeps the shipped A5 layout; a user note may still change it. |
| 8/9 Regression docs | Not started | | Waits for first-run-halo's retirement PR. |
| 9/9 Verify and retire | Not started | | |
