# Competitor Ideas Tracker

No prompts, transcripts, paths or ids here. Aggregate evidence only.

| Step | Status | PR | Notes |
| --- | --- | --- | --- |
| 1/7 Plan | Merged | #3219 | n/a |
| 2/7 Deflate SSE events for apps that ask | In review | this PR | Live check on a sandboxed bridge with the iOS simulator app: one streamed Sesori chat turn, 231 events, 61,266 B of JSON deflated to 41,232 B (32.7% smaller; 28.3% on the wire with the 41 B AEAD overhead per frame). The benchmark tools pass `deflateEvents: false` to keep their old shape. |
| 3/7 Muse Code ACP harness package | Not started | | |
| 4/7 Muse Code runtime setup and managed install | Not started | | |
| 5/7 Activate and brand Muse Code | Not started | | |
| 6/7 Regression docs | Not started | | |
| 7/7 Verify and retire | Not started | | |
