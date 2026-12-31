# File Previews

## Capability

The bridge serves a read-only preview of a file on its host through
`POST /filesystem/file`, so a client can show a file a session refers to. The
bridge owns this route, and no plugin takes part in it.

In a session transcript, a link or inline code that reads as a file path opens
that file, and so does a Markdown link to a file's absolute path on a question
page, a Questions card or a To-do. On the bridge's own computer the client
opens it in the system's default app; otherwise it shows a read-only preview.

## Required Behavior

- The request carries one absolute path. Any readable file is allowed and links
  are followed; there is no project containment check. The route never lists a
  directory or writes anything.
- A relative path or one with a `..` segment is a client bug and gets `400`.
- Every domain outcome is a `200` with a tagged `FilePreviewResponse`:
  - `text`: UTF-8 content of at most 20 MiB, enough for an HTML page with
    inline images.
  - `image`: base64 bytes with a MIME type for `png`, `jpg`/`jpeg`, `gif`, and
    `webp`, up to `maxTranscriptImageBytes` (20 MiB).
  - `pdf`: base64 bytes of a `.pdf` file up to 20 MiB, only when the request
    sets `acceptsPdf`. Without it, as from an app that predates PDF previews
    and cannot read this outcome, a PDF is `unsupported`.
  - `video`: base64 bytes of an `mp4`, `m4v` or `mov` file up to 20 MiB,
    only when the request sets `acceptsVideo`; otherwise, as from an app
    that predates video previews, a video is `unsupported`.
  - `too_large`: over the cap for its kind, with the file's size as
    `byteLength`. A bridge that predates `POST /filesystem/file-part` leaves
    the size out, and an older app ignores it.
  - `missing`: no file, including a link whose target is gone.
  - `unsupported`: a directory, a pipe, socket, or other non-regular file
    (never opened), another known binary extension, a NUL byte, or invalid
    UTF-8.
  - `denied`: the host refused the lookup or read, for example macOS Full Disk
    Access or an unreadable parent folder.
- Another filesystem failure gets `500`, and the local bridge log keeps the
  path and error.
- An older bridge without the route answers `404`. Because every domain
  outcome is a `200`, a `404` always means the route is missing.

### Reading a file in parts

- `POST /filesystem/file-part` returns one part of a file that is too large for
  its preview, by number: part 0 is the first 1 MiB, part 1 the next, and the
  last one ends with the file. No other range can be asked for. One answer
  never holds up the computer's other relay messages for long.
- Parts follow the preview's rules for the whole file. Every part runs the
  complete check on the file as it is at that moment: the path rules above, a
  regular file after following links, its ending, and a size over the limit for
  its kind. A file at or under that limit, also one that reports a size of 0,
  is `within_limit`: the preview reads it, and a client that was loading it
  starts over there.
- Text follows the preview's one binary rule, a known binary ending or a NUL
  byte. It sees the file's first 1 MiB plus the asked part; either makes the
  part `unsupported`. Images, PDFs and videos are allowed by their ending, as
  in the preview. Whether a whole text is UTF-8 is up to the client, as a part
  can end inside a character.
- The size, the checked bytes and the part come from one opened file.
- A `part` carries the whole file's size and a `changeMark`, made of its size
  and modification time. A different mark means the file changed between two
  parts. Past the file's end, a part is empty.
- `missing`, `unsupported` and `denied` mean what they do for a preview. A
  negative part number gets `400`.
- A client asks for a part only after a `too_large` answer with a size, so it
  never asks a bridge without the route.

### Client flow

- Inline code in text parts and user messages is tappable, in the link colour,
  when it reads as a path: it contains `/` or `\`, has an
  extension with a letter, and may end in `:line` or `:line:col`. A path with
  whitespace, `~`, quotes, backticks, `*`, `?`, `<`, `>`, or `|` is not
  tappable, nor is one containing `://` or starting with a lowercase web host
  such as `i.redd.it/a.jpg` or `github.com/acme/README.md`; a dotted project
  folder such as `Runner.xcodeproj/…` or `en.lproj/…` stays tappable. Other
  inline code stays plain. A local `file://` URI (no host or
  `localhost`, percent-escapes decoded) or any other non-web link href is
  treated the same way; web and `mailto` links keep opening in the browser.
- Every chat link is one inline unit in the brand link colour, with no
  underline, that dims while pressed:
  - A file reference shows a type badge for common languages (dart, js, jsx,
    ts, tsx, py, rs, go, swift, kt, java, md, json, yaml/yml, sh) or a plain
    file icon, then the file name and " (line N)" when it has a line.
  - A bare GitHub URL shows the GitHub mark and "<repo> PR #n",
    "<repo> #n" or "<repo> @<short sha>", or its host on other GitHub pages;
    any other bare URL shows a globe and its host. Labels are built locally,
    with nothing fetched.
  - A web link with its own text keeps that text, led by the GitHub mark or a
    globe. Other links, such as `mailto`, keep their text with no icon.
  - A desktop hover shows the full target under the click cursor, never the
    text cursor, and copying a selection that
    touches a link copies its full URL or path, never the short label.
  - The menu a right-click opens on a link starts with "Copy link", or "Copy
    path" on a file link, ahead of its usual entries. It copies the full
    address, or the file's path without a line number, and confirms with
    "Copied to clipboard". A long-press on a link in a chat message does the
    same; elsewhere on a phone it selects the link, and Copy copies its target.
  - The same menu opens on a link in a harness's question dialog, and on a
    picture that is a link, where "Copy link" copies the link's address and a
    plain tap still opens the picture.
  - In the first-run opening of Sesori's chat a tapped web link opens, and any
    other link answers "This link can't be opened".
  - On desktop, while the active bridge runs on this computer, the entry after
    "Copy path" on a file link is "Reveal in Finder", "Show in File Explorer"
    on Windows or "Show in file manager" on Linux. It selects the file in its
    folder and never opens or runs it; the path goes out as one argument, never
    through a shell. A file that is gone answers "File not found", and a file
    manager that can't show it "Couldn’t show this file". The entry is missing
    on phones, for a bridge on another computer, and for a relative path
    without a session directory.
  - Links in an agent's instructions and skills open and copy the same way.
- A relative path resolves against the session's directory, with Windows path
  rules when that directory is on a drive.
- Question pages, Questions cards and To-dos have no session directory, so
  only a link to an absolute path (or a `file://` URI) opens; its Markdown
  percent-escapes, such as `%20`, are decoded first. A relative file link
  there answers with "This link can't be opened" and "A file link here needs
  the file's full path." The bridge route and its trust rule are the same as
  for a transcript link.
- Claude Code and Codex agents are told so through their native system prompt
  or developer instructions, and asked to write a file outside the session's
  directory as an absolute path. The note never appears in the transcript;
  `docs/HARNESS_CAPABILITIES.md` lists the other harnesses.
- When the active bridge runs on this computer, the file opens in the system's
  default app and the line is dropped. If that launch fails, the preview opens
  instead.
- The preview is a full-screen page that slides up and closes with its close
  button or Escape:
  - Text shows line numbers and, with a line, starts scrolled to that line with
    it highlighted. A line over 10,000 characters, such as an inline image's
    data, shows its first 10,000 and an ellipsis; Copy still copies the whole
    file. Markdown renders with the session's styles and has a source toggle;
    with a line it opens on the source. Markdown over about 1 MiB (1,048,576
    characters) shows only its source, with no toggle, because rendering builds every block at once.
    A ` ```mermaid ` block in rendered Markdown draws its diagram natively,
    scaled down to the page's width, in the app's light or dark scheme; one
    that does not parse shows its source as a code block.
  - HTML (`.html`, `.htm`) renders in a web view on iOS, Android and macOS,
    with the same source toggle and line rule; a loading indicator shows
    until the page has loaded, and switching back to it shows the page where
    it was. Its scripts and in-page anchors work, but the page never
    navigates away: a tapped link the chat would open (web without
    credentials, or `mailto`) opens outside the app, any other tapped link
    answers "This link can't be opened", a script's navigation opens nothing, frames load their own content, any other navigation is
    blocked, and a page that starts loading anyway, such as a submitted form
    on Android, is replaced with the file again, with its scripts off when no
    tap started it. Relative assets beside the file do not load. The page
    fills to the screen's bottom edge, under the iOS home indicator, as in
    Safari. The web view adds no inset for the indicator, so the app adds a
    spacer the height of the bottom inset to the end of the page's body with
    an appended style rule, and even a page that ends flush, with no bottom
    margin, scrolls its last line clear of the indicator. The source view and
    copy show the file's own text, without the rule. Windows and Linux show
    only the source, with no toggle.
  - An image takes the whole page as the image viewer, with its copy, share and
    save actions, whether it opened from a chat, a Questions card, a question
    page or a To-do. An image shown on a question page opens with the same
    actions. (Linux has no share.) It is one page: a drag,
    the close button, Android's back or Escape goes straight back to where the
    link was tapped, which shows behind the image as it is dragged away. A second
    Android back while the image is still closing does not leave the chat. An image
    that cannot be decoded shows a placeholder that closes the same way.
  - A PDF shows its pages in one scrolling column (pdfrx, PDFium), zoomed by
    pinching or a double tap; repeated double taps step through the zoom
    stops and back to fit. The pages fill to the bottom edge, under the home
    indicator, and the last page scrolls clear of it. The app always sets
    `acceptsPdf`; a bridge that
    predates PDF previews answers `unsupported`, which shows "This file can’t
    be previewed". A PDF that PDFium cannot open, such as a broken or
    password-protected one, shows "Couldn’t load this file".
  - A video plays with native controls in a web view on iOS, Android and
    macOS, from a temporary copy the app deletes when the preview closes.
    The app sets `acceptsVideo` there; Windows and Linux, which can't play
    one, don't, and show "This file can’t be previewed".
  - Every other outcome is a one-line message. A `404` from an older bridge
    shows "Update the bridge to preview files".

### Files over the limit in the client

- An image or PDF over 20 MB shows its name and size with "Load anyway", a video
  with "Play", and nothing loads before that tap. A `too_large` without a size, from an
  older bridge, shows "File too large to preview" instead.
- Loading shows a progress bar, "24 of 68 MB" and Cancel, which offers the file
  again. It asks for one part at a time and writes each to a temporary file, so
  the file is never held in memory while it loads; only an image is then read
  whole. A PDF shows from that file, and so does a video that can't play earlier.
- The temporary file is deleted on Cancel, on any failure and when the preview
  closes. It is in a `preview_…` folder in `sesori_file_previews` in the app's
  own cache folder, never in the temporary directory Linux shares between apps.
  The next start clears the `preview_…` folders a crash left there, and nothing
  else. A cache path that is empty or not absolute is an error: nothing is
  created or deleted, and loading says "Couldn’t load this file".
- When the connection drops, or the app was in the background, it says
  "Connection lost. It goes on by itself once it’s back." and then goes on from
  the last finished part.
- Every part goes only to the computer the file is on. With another computer
  connected it stops with "This file is on another computer."
- A file that changed while it was loading stops with "It changed on your
  computer while it was loading."; Try again loads the new one from the start.
  A file that got under the limit opens as a normal preview.
- Before loading, too little free space on the device says how much the file
  needs and how much is free. A disk that fills up while loading says the same.
  A device that can't tell its free space just loads.
- A video over the limit starts by itself and in place after the tap on Play,
  while it loads. The app serves it to its own web view on `127.0.0.1` only, at
  a new random address each time, which works only while the preview is open and
  never appears in a log while it works. Every answer is at most the rest of
  one 1 MiB part, so nothing loads that the player didn't ask for, on mobile
  data as on Wi-Fi: Apple's player keeps about 40 MB ahead and then waits, also
  while paused. A jump loads from there first.
- A video the player refuses, or one that hasn't started after 16 parts, loads
  whole behind the progress bar instead and then starts by itself.
- An iPhone in Low Power Mode doesn't let a video start by itself. The player
  then shows its own Play button, and nothing more loads until that is tapped.
- While a playing video waits for the connection, that text shows below the
  player. After more than 30 seconds without it, and whenever the app comes back
  from the background, the player gets a new address and goes on where it was,
  with its last picture still showing.
- A playing video that changed or is gone on its computer ends in the same
  message as one that was loading.
- Closing a playing video ends its loading at once and clears the web view's
  cache.
- A text over the limit opens at once with its first 1 MiB as source, also
  Markdown and HTML, above "First 1 of 31 MB" and "Load more". Each tap adds
  the next 1 MiB and keeps the scroll position; the bar goes once the text is
  complete. Copy copies what is loaded. The same messages for a lost
  connection, a changed file and another computer show in the bar, with the
  loaded text still there. A line reference beyond the loaded text does not
  scroll.

## Regression Levels

| Level | Additional coverage |
|---|---|
| L1 Smoke | Automated: repository outcomes for text, image, PDF with and without `acceptsPdf`, cap edges, missing, dangling link, binary, NUL, invalid UTF-8, directory, FIFO and device left unopened, followed link, denied read, and denied lookup; handler `400` and passthrough, including `acceptsPdf` and `acceptsVideo`; video with and without `acceptsVideo` and over the cap; wire tags, a `too_large` without a size, and a request without `acceptsPdf` or `acceptsVideo`; file parts: first, middle, last and past the end, whole whatever a request names, refused for a file within the limit or of size 0 and at every part of a large binary, and of a file that grew, changed, shrank or was deleted between two parts. Client: path recognition, the open-locally or preview decision, repository `404` mapping, cubit states, a video's temporary copy deleted on close, also when its write finishes after the close, the preview page for each state; a file over the limit: parts in order, going on after a lost connection, a changed file, another computer, cancel, too little space before and during loading, leftovers cleared, each message at 320 points with large text, and a long text's first part, Load more and a character cut between two parts; a playing video: answers of one part at most, 404 at any other address, nothing after closing, one part at a time with the newest request first, a new address after a long outage and after the background, a changed file, and going over to the progress bar; a file link on a question page, Questions card and To-do opened locally, previewed, or refused when relative, and a Mermaid block drawn as a diagram or, when it does not parse, shown as its source. Bridge: the Sesori note in Claude launch arguments and Codex `thread/start`/`thread/resume`, after the user's developer instructions, and absent from mapped Codex history. |
| L2 Routine | Headless bridge: request a text file, an image, and a missing path, and confirm each outcome. Request a video over 20 MiB, confirm its size, read it in parts and compare the joined parts with the file. |
| L3 Release | Phone on a remote bridge: tap a `path:line` in a reply and confirm the preview slides up scrolled to that line; tap a Markdown file and toggle its source, and confirm its Mermaid blocks draw as diagrams; tap an image path; tap a sent PDF's path from its `Attached file` note and confirm its pages render, zoom by pinching and by double tap, scroll, and that the last page clears the home indicator. HTML on iOS, Android and macOS (desktop on a remote bridge): the page renders with its scripts run, a page with its own background fills to the bottom edge with no app-coloured strip above the home indicator, and scrolled to its end a page that ends flush with no bottom margin, and one that sets `html,body{height:100%}`, keeps its last line clear of the indicator, scrolls, keeps its place across the source toggle, and a web link opens outside the app while the page stays. A self-contained HTML page of 10+ MiB with inline images renders, and its source opens within about half a second and scrolls sideways smoothly; Markdown of several MiB opens on its source with no toggle. Desktop on the same computer: confirm the file opens in its default app. Phone on a remote bridge: on a question page, a Questions card and a To-do, tap a Markdown link to an absolute `.mp4` path and confirm the video plays, then tap a link to an image, a PDF and a Markdown file. Tap a video over 20 MB, confirm its size, tap Play and confirm it starts within seconds; jump far ahead and back; pause it for some minutes and play on; lose the connection for a minute and confirm it goes on at the same place; put the app in the background and return; load a PDF over 20 MB, lose the connection midway and confirm it goes on; cancel another one; load more of a text over 20 MB and confirm it stays where it was scrolled. A Claude Code session repeats the Sesori note when asked, a Codex session's rollout records it as a developer message, and neither transcript shows it, new or resumed. |
| L4 Extended | A client against a bridge older than this route shows "Update the bridge to preview files", one that predates reading in parts shows "File too large to preview" for a large file, and a PDF against a bridge that predates PDF previews shows "This file can’t be previewed". Headless bridge: on macOS, request a file under a Full Disk Access-protected folder without access and confirm `denied`. |
| L5 Full | No additional coverage. |

## Failure Signals

- A domain outcome answered with a non-200 status.
- A text file over 20 MiB, or an image over the image cap, returned in full.
- A file part that is not a whole one, one served for a file or path a preview
  refuses or for a file within the limit, or the same change mark after the
  file changed.
- A preview under the cap that times out on a slow link before two minutes.
- A large file's source or Markdown view freezes the app for seconds or
  balloons its memory, for example a line of megabytes laid out whole.
- A source row whose end is hidden or whose lines overlap under larger
  letter, word or line spacing in the system's accessibility settings, or an
  ASCII file's source that scrolls sideways far past its longest line.
- A directory listing, a write, or binary bytes returned as text.
- A `pdf` outcome sent to a request without `acceptsPdf`, or a `video` one to
  a request without `acceptsVideo`.
- A video preview that stays black or never plays on iOS, Android or macOS,
  or a temporary video copy left behind after its preview closed.
- A playing video that goes on loading after its preview closed, starts again
  from its beginning after an outage, or whose address answers after closing.
- A file link on a question page, Questions card or To-do that shows "This
  link can't be opened" for an absolute path, or opens a relative one.
- An image opened from a question page, Questions card or To-do without its
  copy, share and save actions.
- A file over the limit that loads without being asked for, starts again from
  zero after a lost connection, mixes two versions of a file, or stays in the
  temporary folder after its preview closed or after the next start.
- A PDF preview that stays blank, stays loading, or crashes the app instead
  of showing its pages or "Couldn’t load this file".
- A `500` without a bridge log line naming the path.
- Ordinary inline code such as `foo()` or `v1.2` becomes tappable, a URL
  written as code without a scheme opens "File not found", or a web link inside
  inline code stops opening in the browser.
- A link shows the wrong icon or label, the text cursor on hover, or copying it
  yields the short label instead of the full URL or path.
- The transcript jumps or scrolls when a preview opens or closes.
- An HTML preview shows anything but the file inside the app, stays blank
  while it loads, stops above the home indicator with an app-coloured strip
  below it, keeps its last line under the indicator when scrolled to its end,
  shows the added style rule in its source or copy, jumps back to its top when
  its source is shown and hidden again, a tapped link in it does nothing, or its script
  opens something outside the app without a tap.
- A remote bridge's path is opened on this computer instead of previewed.
- The Sesori note shows in a transcript, or a new or resumed Claude Code or Codex
  session does not receive it.

## Sources

- `shared/sesori_shared/lib/src/models/sesori/file_preview.dart`
- `bridge/app/lib/src/repositories/filesystem_repository.dart`
- `bridge/app/lib/src/routing/read_file_preview_handler.dart`
- `bridge/app/test/bridge/repositories/filesystem_repository_test.dart`
- `bridge/app/test/bridge/routing/read_file_preview_handler_test.dart`
- `shared/sesori_shared/test/models/file_preview_test.dart`
- `client/module_core/lib/src/foundation/models/file_reference/file_reference.dart`
- `client/module_core/lib/src/repositories/file_preview_repository.dart`
- `client/module_core/lib/src/services/file_reference_open_service.dart`
- `bridge/sesori_bridge_foundation/lib/src/sesori_agent_instructions.dart`
- `client/module_core/lib/src/cubits/file_preview/file_preview_cubit.dart`
- `client/module_core/lib/src/foundation/models/file_preview/long_text.dart`
- `client/module_core/lib/src/services/large_file_load_service.dart`
- `client/module_core/lib/src/services/video_stream_service.dart`
- `client/module_core/lib/src/foundation/io/preview_video_server.dart`
- `client/module_core/lib/src/foundation/io/preview_file_storage.dart`
- `client/app/lib/core/platform/channel_free_disk_space.dart`
- `client/desktop/lib/core/platform/desktop_free_disk_space.dart`
- `client/module_core/lib/src/foundation/platform/video_playback.dart`
- `client/module_app_ui/lib/src/features/session_detail/file_preview/large_file_views.dart`
- `client/module_app_ui/lib/src/features/session_detail/question_page/question_page_screen.dart`
- `client/module_app_ui/lib/src/features/session_detail/file_preview/`
- `client/module_app_ui/lib/src/features/session_detail/session_detail_markdown_link_handler.dart`
- `client/module_core/lib/src/foundation/models/chat_link/chat_link_presentation.dart`
- `client/module_app_ui/lib/src/widgets/chat_link.dart`
- `client/module_app_ui/test/widgets/chat_link_test.dart`
- `client/module_core/test/foundation/models/chat_link/chat_link_presentation_test.dart`
- `client/module_app_ui/test/features/session_detail/file_preview/file_preview_screen_test.dart`
