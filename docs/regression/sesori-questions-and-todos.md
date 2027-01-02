# Sesori Questions And To-dos

## Capability

Sesori's orchestrator files question pages and To-dos for the user in its profile's inbox (the bridge itself files
one kind, a page asking to approve moving an agent)
([Sesori MCP](sesori-mcp.md) owns the tools, routes, storage, counts event and the notices back to Sesori). The app
shows them together in the Inbox tab of Sesori's home: the user answers a page on the shared question page, and
settles a To-do as Done or Reject, or sends it back to Refine. Every answer and outcome goes back
to Sesori's chat. On desktop the side panel hosts the same views without their heading; see
[desktop cockpit shell](desktop-cockpit-shell.md). The phone shell, its tab bar and profile switching are in
[Sesori home and first run](sesori-home-and-first-run.md).

## Required Behavior

### Lists and counts

- `InboxCubit` loads `GET /inbox?profile=<id>&settledLimit=20` for the open profile: on open, on a profile switch
  (showing loading, and dropping a load still on its way for the old profile), on every reconnect after the first,
  on each `sesori.inbox.counts` event for that profile, after every send, and when a question page closes. Only the
  newest load lands. A failed first load shows "Couldn't load them from your computer." with Retry; a failed reload keeps
  the shown lists.
- Waiting pages, open To-dos and bug reports are one list, newest first by when they were filed or came back from a snooze, whatever their priority. An update
  keeps an item's place. Items with Sesori, snoozed and done are under filters of their own (see Inbox tab).
- Every new page and To-do pushes to the phone with its priority; the auth server delivers it only to devices whose
  threshold lets that priority through (high and urgent by default). A tap on it opens the item, also a settled one.
  See [Notifications](notifications.md).
- The Inbox badge (the phone's tab bar, the desktop panel's tab strip) is the sum of the bridge's question and To-do
  counts (`SesoriHomeCubit`). Issue reports (agents' bug reports for Sesori) are no To-do of the user's: the bridge's
  To-do count and `unread` leave them out. The Open filter counts them, because it counts what its list shows.
- The bridge keeps each page's and To-do's read and snooze state, so every surface agrees. A new item is unread;
  `POST /inbox/page/open` reads a page (and still locks it against added questions), and `POST /inbox/item/read`
  reads an item or marks it unread without touching that lock. Sesori replacing or adding to a page, or changing a
  To-do, makes it unread again, and `lastReadAt` keeps when the user last read it (schema v62; null before the first
  time, and from an older bridge). `POST /inbox/item/snooze` puts an item away until a UTC time the app chose; the
  bridge's 30-second check-in pass brings it back unread once that time came, with that moment as `returnedAt` (schema v68; null when it never came back, and from an older bridge; a second snooze replaces it) (an item settled meanwhile only loses its snooze), and nothing else tells the user: no push, no banner in the open app and no alert on the computer. Every such change sends
  `sesori.inbox.counts`; it and `GET /inbox` carry `unread`, the waiting items that are unread and not snoozed. Items from before
  read state (schema v56) read as read, except open approvals.
- The app shows an unread waiting page or To-do with a red dot on its glyph and its title and second line bold in the
  full text colour, over a slightly lighter background from edge to edge (an approval keeps its card), an approval until
  it is answered. Every other row, in all four lists, has both in regular weight and
  grey, its priority bar faded and its Urgent tag outlined instead of filled. The time and the plain tags are a step
  quieter than the title in both. A row that turns read fades (at once with reduced motion) and keeps its height and
  place: the Updated or Back from snooze tag goes but its place stays while the list is open, and at large text sizes
  the title takes the lines it needs in regular weight, two at most, and a bold one is cut off instead of taking one more. Settled and snoozed rows never show as unread. One the user read and Sesori changed since has an orange dot and an orange "Updated" tag
  instead, until it is read again; no other row or detail has that tag. One changed before the user ever read it, or
  marked unread by hand, is red without the tag. Opening a To-do's detail reads it (approvals stay unread), and opening an unread page
  reads it too. A To-do Sesori changes while its detail is in front of the user is read right away; behind another
  desktop tab or with the app away, it is read once it shows again.
  The phone tab and desktop panel badges count `unread`. With a bridge that has no read state (`unread` missing),
  rows show no cues, the app sends no read calls and the badges count every waiting page and To-do.
  Screen readers hear "<title>, unread" on a red row, "<title>, updated" on an orange one, and "Inbox, <n> unread" on the tab ("<n> waiting" with an
  older bridge).
- A long-press (phone) or secondary click (desktop) on a waiting page or To-do row, approvals aside, opens its menu:
  "Mark as unread" for a read row that is not snoozed, then "Snooze" with In 1 hour, Tomorrow (9:00 the next day)
  and Next week (9:00 next Monday), in local time, each with the time it brings the item back. A row's change shows
  at once; when the bridge refuses it, the row goes back and "Couldn't reach your computer. Try again." shows. A
  second change to the same item while the first is still on its way says "Still saving your last change to this.
  Try again in a moment."; a choice made in a menu whose item has left the waiting list since says "This is no
  longer waiting in your Inbox." and changes nothing. With a bridge that has no read state, rows have no menu.
- A snoozed item leaves Open for Snoozed, first back first; its muted row says "Back at <time>", "Back tomorrow
  <time>", "Back <weekday> <time>" or "Back <date> <time>" beside its priority and other tags, with its summary, opens
  the item, and has the same menu (no Mark as unread). Once the bridge wakes it, the item is on top of Open,
  unread, with the tag "Back from snooze". The tag goes once the user reads it, and gives way to "Updated" when Sesori
  changes the item; the item keeps its place. From an older bridge it is unread at the place of its filing date, without
  the tag.
- Rows grow in and out as items come and go. An item that is answered, settled or snoozed leaves the list shown and
  appears under its new filter.

### Inbox tab

- One row of filters stands above the list: Open, With Sesori, Snoozed and Done, one chosen at a time. The first three
  carry the number of items they list, 0 included; Done has none. Open counts everything it lists, approvals and bug
  reports included, so it can differ from the badge. The chosen one is filled and says so to a screen reader. At large
  text the row scrolls sideways.
- Open is chosen at first, and again after a profile switch; the choice survives reloads and switching tabs, and is not
  stored. Choosing another filter fades its list in from the top (at once with reduced motion).
- With nothing to list, the filters say "Nothing waits for you.", "Nothing is with Sesori.", "Nothing is snoozed." and
  "Nothing is done yet."
- A filter button, beside the heading on the phone and at the end of the row in the panel, opens the choices of kind (All,
  Questions, To-dos, Approvals, Bug reports), agent (Everyone, Sesori, then the agents the loaded items name) and
  priority (All, Urgent, High, Normal, Whenever), one each: a sheet on the phone, a popover on desktop. Nothing changes
  until its button, which says how many items of the list shown are left ("Show 4 items", or "Show items" while Done has
  older ones to load); closing it any other way keeps the filter as it was. Clear there only resets the
  choices and leaves it open; it is grey and off until something is chosen, then full strength, one fading into the other.
- The choices narrow all four lists together, and their counts, but never the badge. An item without an agent is
  Sesori's, and a bug report counts as Normal, as its row shows no priority. The button then has a blue number, and a
  row of chips grows in under the filters: a tap on one removes that choice, Clear removes all. An agent whose items are
  gone stays removable. They fade the list, start at its top, survive and reset as the four filters do; with them on,
  Done loads until the screen is full or the list ends. A card in the chat that falls back to the Inbox clears them.
- A list that only the choices leave empty says so, such as "No bug reports from Orders", with how many items they hide
  and Clear filter; one that is empty anyway keeps its usual text.
- In Open, approvals pin on top under "Waiting for your approval" and their number. Each is a row like the others in a
  frame of its own: a shield, the title, when it was filed, the command as its summary, then its priority, "Approval"
  and "for <agent>". It has no buttons and no menu; a tap opens the request, which is the only place it is answered.
  Below them, every waiting page and every
  other open To-do is one flat row in one list, newest first by when it was filed or came back from a snooze, with no headings between them. An update turns a
  row unread and tags it "Updated" but never moves it. Bug reports are in the same list with their chip.
- Priority is only styling: Urgent, High and Whenever have a tag, and Urgent and High a 3px bar at the row's leading
  edge. Urgent's bar is orange and High's blue, never red (red stands for unread): `fgWarningPrimary` and
  `borderBrand` in dark, `pointerWarningFill` and `fgBrandPrimary` in light. Normal and an unknown priority show
  nothing.
- A row says when what its list goes by happened: filed or back from its last snooze in Open, handed over in With Sesori, settled or finished in
  Done. A snoozed row has only its return time. It is the time of day for today, else the date, with the year when it isn't this
  one. It sits at the end of the title's line; at large text sizes it moves before the tags and the title gets two
  lines.
- A row shows a glyph for its kind (a question mark for a page, a checklist for a To-do, a bug for a bug
  report, a shield for an approval), the title, a one-line
  summary, then tags, the priority's first. The whole row opens the item; its text is selectable on desktop.
- A page's summary is its one question's title when that differs from the page title; otherwise, for a page with one
  choice question, "Answer: <option> / <option>"; otherwise "<n> questions". Its tags are "from <agent>" when
  Sesori filed it for an agent, and "Updated" while it has the orange dot.
- The list answers no page itself: a tap on a page's row opens the shared question page, titled with the page title
  and "From <agent>" when it has one. The lists load again when the page closes.
- `move_agent` has the bridge file a page of its own, "Move <agent> to <profile>?", from that agent: an intro on
  what moves and one required question answered Approve or Reject. Sesori cannot update
  or withdraw it. A note without Approve or Reject picked decides nothing: Submit is refused, the page stays open with
  the note, and the question says "Pick an option to submit. Your note is kept." Submitting Approve moves the agent; Reject, or rejecting the page, moves nothing. Either way
  Sesori hears the outcome (see [Sesori MCP](sesori-mcp.md)).
- A done page's row shows the muted title, its outcome tag and the detail in its summary line: "Answered" with the one answer's text or
  option labels, or "<n> answers" ("No answers" for an empty submit); "Rejected" with the user's note, if any; or
  "Withdrawn by Sesori" with Sesori's reason. A row opens the page read-only with the answers filled in, also a page
  older than the inbox's newest 20, which the inbox repository finds by walking the older slices.

- Sesori's two first-run question pages carry `SesoriInboxPage.opening` (`pastSessions`, `offer`), set by the bridge
  through `file_question_page`'s `opening` argument (orchestrator only; stored in `sesori_question_pages.opening`).
  They stay listed here as waiting pages, and Sesori's chat also shows each as a one-tap card over its composer
  until the user writes there ([sesori-home-and-first-run.md](sesori-home-and-first-run.md)). Every other page,
  and a marked page whose opened revision isn't one single-choice question, shows only here; `InboxCubit` reports
  an `unknown` marker or such a mismatch once per page.

### With Sesori

- A page or To-do whose `handedOverAt` is set is listed under With Sesori, pages and To-dos together, newest handed over
  first. `GET /inbox` sends all of them in `handedOverPages` and `handedOverTodos`; they are not listed under Done.
- A row shows the muted title, the outcome tag and the user's note, or "Sesori is working on it" without one. A page
  opens read-only with what the user sent and "With Sesori · You sent <n> answers" (or "With Sesori · Rejected ·
  <note>") at the bottom; a To-do opens closed with "With Sesori · Done" (or Can't do) and the note.
- An answered To-do moves there at once, a page when the lists load again after its answer. Once its owner completes
  the work item, the item moves to the top of Done, which sorts by when an item was finished. Rows grow in
  and out, so nothing jumps.
- A To-do sent back to refine is there too, as "Refining", read-only, and in no waiting list or count. Closed by its
  owner without another round, it reads "Withdrawn by Sesori" with what Sesori did.
- A page sent back to refine, or answered in part, is in `handedOverPages` while still `pending`, and in no waiting list
  or count. Its row is tagged "Refining" or "Part answered". It opens read-only with what was sent last and "With Sesori ·
  You sent <n> answers", or "With Sesori · Refining · <note>", and doesn't mark the page opened or read.
- A settled item with a `result` shows its first line in its row in place of the answer or note, and the whole line in
  a "What Sesori did" box when opened: under a page's title, under a To-do's outcome. A To-do open while Sesori settles
  it grows the box in place.
- With a bridge that sends neither list, With Sesori stays empty and answered items go straight to Done.

### Done

- Settled pages and To-dos that are not With Sesori are one list, newest settled or finished first. The bridge sends
  them as two (`GET /inbox`'s newest 20 of each, then `GET /inbox/pages/settled` and `GET /inbox/todos/settled` with
  `?profile=<id>&before=<cursor>&limit=20`), and the app merges them: while one has older items to load, the other's
  items older than its last loaded one wait, so a row never lands above one already shown. An item that waits for the user
  again or is with Sesori never shows here, also when an older slice still holds it as settled.
- Done rows carry no priority or agent tags, only the muted title, the outcome tag and the result, answer or note.
- Scrolling near the end loads the next 20 of the list that ends first, under a spinner. After a failure the end reads
  "Couldn't load older ones. Try again" and loads only on a tap. It goes once the oldest item is shown.
- A reload keeps the older rows already shown, with newly settled and newly finished items on top, drops the ones given
  back to the user, and keeps the cursor of the list
  that reaches further back. A reload whose newest 20 share no unmoved row with the shown list (more than a slice settled
  meanwhile) starts over from the newest 20 and their cursor, so no item between them is skipped. Rows settled in the
  same millisecond keep the bridge's order, highest id first. A slice that lands after a reload moved the cursor, or
  after a profile switch, is dropped. A profile switch starts from the newest 20 again.
- In Sesori's chat, an answers card naming several pages, or one no longer loaded, shows the Inbox on Done, or on With
  Sesori when every item it names is there. So does a card naming several To-dos. One naming a To-do that isn't loaded
  while older ones remain shows Done; one missing with nothing older left says it is gone.

### The question page from the Inbox

The page itself, its layout, drafts, images, numbering, read-only states and settled-elsewhere handling are shared
with agent session pages; see [agent question pages](questions-and-permissions.md#agent-question-pages). Pages from
the Inbox use `InboxQuestionPageSource`, where session pages use `AgentQuestionPageSource`:

- The first lookup of a waiting page that the user has not opened calls `POST /inbox/page/open`, then looks the page
  up again. From then on Sesori can no longer add questions to it (`add_to_question_page` is refused); Sesori can
  still replace it with `update_question_page` or withdraw it.
- Answers are partial: no send blocks on a required question. Text in a question's note answers it, even with no
  option picked; the agent then reads "no option picked" and the note. On a page with `replyMode` `decision` a note alone
  does not count as an answer.
- What the page offers follows its `replyMode`. `parts`: see the next section. `decision`: Reject and Submit only.
  Missing (an older bridge) or unknown: Submit asks "Submit with <n> unanswered question(s)?" first when any question is
  unanswered, and a fully answered page sends at once. Pages an agent's own tool shows in its chat work that way too.
- Each submit names the revision of the version the user saw. A page Sesori updated since is refused as changed:
  the page reloads with the kept answers and "This page was updated. Your answers are kept; check them." A
  withdrawn page turns read-only with "Withdrawn by Sesori · <reason>".
- Reject page takes an optional note for Sesori (`POST /inbox/page/reject`), as described in
  [agent question pages](questions-and-permissions.md#agent-question-pages). An already settled page is looked up
  and shows how it settled; a changed page reloads with the answers kept; an invalid or unknown answer from the
  bridge keeps the page editable with its draft and asks to update the app; a failed send keeps the page and says so.
- An open page is looked up again on every counts event of its profile and after a reconnect. One Sesori changed swaps in
  place with "This page was updated. Your answers are kept; check them.", or, with questions tagged Updated, "This page was
  updated. Check the questions marked Updated."; the question the user is at stays where it is and typed text and the
  cursor stay. One settled, withdrawn or sent back on another surface turns read-only.
- Inbox pages report their own product analytics, never content: `inbox_question_page_opened` (question count
  bucket) on a page's first open, and `inbox_question_page_finished` (answered or rejected, `page`, question count
  bucket) when the bridge accepts an answer or rejection. `question_page_finished` stays for agent
  session pages. To-dos report `inbox_todo_finished` (`done` or `dismissed`) when the bridge accepts the outcome and
  `inbox_todo_refine_requested` when the bridge accepts a refine request; a failed or already-settled request
  reports nothing. Each is reported even if the user has left the screen by the time the bridge answers. See
  [analytics](analytics.md).

### Refine a page or send part of it

On a page with `replyMode` `parts` the bottom bar has Refine and one main button.

- With every question answered the main button is Submit and ends the page. With some answered it is "Send <n> of <m>
  answers" and sends those (`POST /inbox/page/return`), with the closing note, without asking. With none answered it still
  takes the tap: nothing is sent, the page scrolls to the first question and says "Answer a question first, or use Refine
  to write to Sesori."
- Refine opens a sheet with one required text (4,000 characters at most). An empty send says to write something. The
  sheet says how many answers stay unsent, and that typed secrets are not kept. The answers stay as a draft on the device
  and are there when the page returns; a secret is in neither the draft nor the request.
- At large text on a narrow phone, such as 320 px with 2x text, a sheet's two buttons stand one below the other with the
  action on top, so neither label is cut off. That holds for every sheet with this pair of buttons. At normal text sizes
  they stay side by side. The same goes for Android's 200% font size, which enlarges small text more than large text.
- At large text a filter chip whose label wraps keeps the corners of a one-line chip, clear of the text, and is as wide as
  its longest line. A secret's name in Settings takes up to two lines (over 1.3x). An alert's two actions, such as those of
  “Recording saved”, stand below each other when they don't fit side by side. Normal sizes
  look as before.
- An unsent Refine message or Reject note is still there after the sheet or the page closes and opens again, until it is
  sent, the page settles while it is open, the page opens as settled or the user logs out. It and the unsent answers
  also survive closing the app, secrets excepted (see [client persistence](client-persistence.md)). A list that loads
  drops them once it shows the page closed for good, never while the page is with Sesori, open here, or its send is on
  its way or failed.
- Typed answers, the note under a question, "Anything else?", the Refine message and the Reject note each have a
  microphone in their corner; a secret never does. On the phone the user holds it to speak, lets go to finish and drags
  onto the X to cancel; under a pointer a click starts and the next one stops. A screen reader starts and stops with a
  tap each. Holding never scrolls the page or drags the sheet, and speaking takes no focus.
- What the field already says stays visible above the row that shows the recording, "Transcribing..." or the saved
  recording, at 320 px and large text too. A field with blank lines enough for the row keeps its height; a fuller one
  grows and shrinks back smoothly, at once with reduced motion. The row fades in and out with that room and at no moment
  covers the text. Live words are not shown while the user speaks.
- On a computer the fields in sheets keep the same space above and below their text as on the phone.
- Spoken words go in at the field's cursor, or at its end without one, never over typed text, and are never sent by
  themselves. Submit, Send, Refine and Reject say "Finish recording first." while the user speaks or the words are
  written out, and "Retry or discard your recording first." while a saved recording waits. That hint goes by itself,
  and at once when the user retries or discards.
- Speaking into another field finishes the first one into its own field, as does closing a sheet or leaving the app.
  Another window over the desktop app does not stop it.
- Words go only into the page they were spoken on, in the same round. Those for a question that left it go to "Anything
  else?", as do those for a choice's note once the question takes text. After the user leaves a page that still waits,
  its words go into its unsent text. Words that come after it settled or began a new round are offered with "Copy text",
  which stays until the user copies or closes it, whatever alerts come meanwhile. Signing out drops what is being said,
  saved recordings and offered words.
- When the user leaves a page and opens it again before the words arrive, the field they were spoken for shows
  "Transcribing..." and takes them, and one recording saved there waits in it with Retry and Discard. If the page
  changed or began a new round since the user started to speak, "Copy text" offers the words instead.
- The offer says "This page has changed. What you said wasn't added.", or "This To-do has changed. …", while the item is
  still open, and "This is already closed. What you said wasn't added." only once it isn't.
- After a switch to another computer the offer says "This is on another computer now. What you said wasn't added."
- Without a network the field keeps the recording with Retry and Discard, at 320 px and large text too. With its field
  gone, as in a closed Refine sheet, "Recording saved" shows the same two above the app, which moves down for it, so it
  covers no button or field. The card and its room ease in and out, at once with reduced motion. The page it is for
  still can't be sent. The server's limit says "Too many recordings in a short time. Wait a minute, then try again."
- "Submit and skip the rest" in the "…" menu ends a partly answered page with the answers it has. The menu shows it
  only while some, not all, questions are answered. Sesori and the page's agent read a question left out of this or any
  other submit as "skipped by the user": to be asked again only when they can't go on without it. Once the page is
  settled its work item and the settled list read "not answered, closed", since the owner may have closed it after part
  of the answers. A question left out of a partial send reads "still open".
- When the page changes while its menu, the Refine or Reject sheet, or the question about unanswered questions is open,
  nothing is sent for the version the user hasn't seen: the menu or sheet closes and the bar says "This page was
  updated…". A typed Refine message or Reject note is still there on the next try, which sends. Submit and "Send <n> of
  <m> answers" send nothing either when a change arrives just before the tap. This holds on every question page.
- Once sent the page closes and its row moves to With Sesori. While a send runs every button is busy, so it can't be sent
  twice. A failed send keeps the page, its answers and typed secrets, and says so.
- A returned page shows Sesori's `result` in a "This page was updated" box, then "<n> answers sent" with Show and Hide
  for the answers of earlier rounds, read-only. A sent secret reads "Secret provided".
- Questions Sesori changed or added since this device last showed the page are tagged Updated. A pick on a changed question
  is dropped, its text and note are kept. After an app restart that holds for a page with something unsent on it; any
  other page, and any page on another device, opens without tags.
- A page answered on another device while it is open here shows the answers that were sent, under "Answered on another
  device", never this device's unsent picks.
- A page another surface already sent back turns read-only with "Sesori is already working on this page. Nothing was
  sent."; a refused refine or part of a decision page says "This page only takes a decision. Pick one and submit."

### Secret questions on the page

A secret question (`kind: "secret"`, filed only with `file_question_page`) shows a key field, or a username and a
password field. Nothing offers to correct, suggest, autofill or remember them. Once sent, the page shows "Secret
provided" instead of the fields. The key field, on phone and desktop:

- A multi-line paste (a PEM key, a JSON key file, an .env block) keeps its line breaks to the draft, the wire and the
  bridge's secret store. Only leading and trailing whitespace is trimmed. The field is one line for a short value and
  grows to six lines. Verify: paste a multi-line fixture value, submit, and check the stored secret's line count with
  `run_with_secret`.
- Below a persistent secret's field stands that the computer stores it encrypted, for macOS and Windows; for Linux "Kept
  in a file only your account can read. Not encrypted."; neither while the computer's system is unknown. Verify on a
  Linux bridge.
- While hidden, it draws one dot per character and keeps the line breaks. It holds no selection, so copy and cut do
  nothing from the menu, the keyboard shortcuts or accessibility actions, and the menu offers Paste only. A paste,
  from the shortcut or the menu, replaces the whole value; typing appends. Verify: paste a value, select all, try
  copy and cut, then check the clipboard and the field are unchanged; paste again and check only the new value is
  submitted.
- While it holds a value, a × Clear button (44 pt hit area, labelled "Clear") empties the field and the draft.
  Verify: Clear, then Submit reports the question unanswered.
- A paste into a field that can't be edited (sending, settled or closed), or one whose clipboard read ends after a
  newer edit, Clear or paste, or after the field closed for a send (so a failed send's restored key stays), changes
  nothing.
- The eye reveals the value: normal editing, selection, copy and cut come back. Hiding again drops the selection.
  Verify: reveal, select all and copy, then check the clipboard holds the value.
- The username and password fields stay one line; the password is masked by the platform with its own eye.

### To-dos

- An open To-do's row shows the title and a one-line summary as plain text (Sesori's `summary`, or the first non-empty line
  of the details without Markdown marks), then tags: "for <agent>", and "Refining" while the user's
  refine request waits (only with a bridge that has no With Sesori), and "Updated" while it has the orange dot.
- Under Done, a settled To-do's tag says who closed it: "Done", "Rejected" or "Withdrawn by Sesori", with the note or
  reason in its summary line.
- A row opens the To-do: a sheet on the phone, a dialog under a pointer, and a page inside the desktop panel's
  Inbox tab. It shows the tags, the title and details as selectable Markdown with tappable links (a link to a file's
  absolute path opens the file, as in `file-previews.md`; a link the app won't open answers with "This link can't be
  opened"), and the last refine request ("Refine · note" or "You asked
  Sesori to refine this") with Sesori's reply, or "This To-do was updated." when it was changed without one.
- An open To-do has one multi-line "Note (optional)" field above Done, Reject and Refine; each button sends the
  note. Done needs no note and no confirmation. A note over 4,000 characters once trimmed is pointed out under the
  field and not sent. While a send is in flight, its button spins and the others and the field are disabled.
- An issue report To-do reads as an **Agent bug report for Sesori**: it waits in the Inbox list by date, counts in
  no open count or badge, and offers **Send report to Sesori** and **Don't send** instead of Done, Reject and
  Refine; see `issue-reports.md`.
- Done and Reject close the detail once the bridge takes them, and only the detail's own route. Refine keeps it open,
  clears the note, and shows the request and "With Sesori · Refining" without its actions; a failed Refine keeps the note.
- An unsent note is still there after the detail or the app closes and opens again, until it is sent, the To-do closes
  while its detail is open, the detail opens on a closed To-do or the user signs out. A list that loads drops it once it
  shows the To-do closed for good, never while the To-do is with Sesori or an outcome is on its way or failed. On
  another computer it shows nowhere, and it is there again after switching back.
- The note can be spoken, as a question page's texts can: Done, Reject and Refine say "Finish recording first."
  meanwhile. Words that arrive after its detail closed go into the unsent note while the To-do is open. Once it closed,
  also when it came back since, "Copy text" offers them. A detail opened again takes them in its note, saved recordings
  included, as a page does. If Sesori changed the To-do since the user spoke, "Copy text" offers them.
- An issue report's description can be spoken too, never its title or its error excerpt. Words that arrive after the
  editor closed are offered with "Copy text".
- A failed send says "Couldn't reach your computer. Try again." and keeps the To-do open. A To-do Sesori closed
  first stays open on how it closed with "This To-do is already closed.", for Done, Reject and Refine alike.
- An open detail follows the list: it turns read-only when the To-do settles, says "This To-do is no longer in this
  profile's To-dos." and hides its actions when the lists drop it, and disables its actions with a reason while the
  lists load ("Your To-dos are loading. Try again in a moment.") or failed ("Couldn't load your To-dos, so this
  one can't be changed yet." with its own Retry).
- A closed To-do opens read-only with its outcome.

### Answers and outcomes reaching Sesori

- Each accepted answer, reject or To-do outcome reaches Sesori's chat as one `pagesAnswered` notice, steered into a
  running turn where the harness can, delivered at least once; a Refine reaches it as a `todoQuestion` notice. The
  bridge side is in [Sesori MCP](sesori-mcp.md).
- Filing a page or To-do for one agent (`for_agent`) tells that agent at once, as a message from Sesori, its title and
  id and how to block an item on it (`block_work_item` with `waiting_on` `question_page` / `todo`). An untagged item,
  and a bridge action page, tells no agent.
- A page or To-do filed for one agent (`for_agent`) that the user answers, rejects, does or can't do also goes to that
  agent as a message from Sesori in its conversation: a page's full answers, or a To-do's title, details, outcome and
  note, with the filed time and how to act on it. A page's answers are one block per question: the question's id,
  title and answer (chosen option ids and labels, the text answer, or a secret's id, never its value), then for an
  answered question its question text (`Asked:`) and each chosen option's description (`<option id> means:`), each
  cut at 300 characters without splitting an emoji. These optional lines share 4,000 characters per page; past that
  they are dropped, but every answer and note stays. Section bodies and unchosen options are left out, and a text
  value on a non-text question (such as a secret one) shows as "no answer". Sesori's `pagesAnswered` notice and
  `get_work_item` show the same blocks, but `get_work_item` never cuts or drops a chosen option's description, and
  both messages say so. Once that message is stored, Sesori's notice marks the item "already
  sent to it"; when a bridge restart cut the send short, it says "not sent to it" and Sesori forwards the answer. An
  agent that moved to another profile or retired gets nothing, and its item carries no "for" tag. Notice markers in
  the relayed text lose their brackets. A bridge action page (move approval) and Sesori's withdrawals send
  nothing to the agent. Both name the work item the answer became. Work items waiting on a page or To-do the user settled just before a restart unblock when the
  bridge starts again.
- Submit, Reject, Done and Can't do also put the page or To-do on the work list of the agent it was filed for, or of
  Sesori ("The user answered “Launch”"), in the same transaction: either both are stored or neither, and a refused
  answer leaves the item waiting with its answers. The page or To-do then has `handedOverAt` until that work item is
  completed, and afterwards `result`, the line its owner wrote. Settling refreshes open apps. How the app shows both:
  [With Sesori](#with-sesori).
  The bridge puts nothing on a list for what it carries out itself (approvals, move pages, MCP sign-ins that
  succeeded, issue reports, notifications), for what Sesori withdrew, or for what settled before the update. A sign-in
  the user rejects does go to its owner.
- Refine does the same ("The user asked to refine “<title>”"), but keeps work items blocked on the To-do blocked, and
  goes to the tagged agent as a message too. Completing that item closes the To-do as withdrawn. A request sent before
  the update and never answered is handed over once, at the bridge's next start.
- In a profile without a Sesori, an answer with no agent to go to stays handed over, and the bridge adds its work item
  at the next start once there is one. A restart never adds a second item.

#### Sending a page back

- `POST /inbox/page/return` (`pageId`, `revision`, `answers`, `note`) sends a waiting page back without ending it: to
  refine with no answers, or with some of them. The page stays `pending` and becomes With Sesori like any answer: work
  item ("The user asked to refine “Launch”" or "The user answered part of “Launch”"), Sesori's `pagesAnswered` notice
  and the tagged agent's message, all surviving a restart. It ends a snooze. Nothing blocked on the page unblocks yet.
- What was sent is in the page's `sentParts` (question and answer, no images) and `refineNote`. A secret goes to the
  secret store as on Submit, and only its id is in there.
- Refusals change nothing: `changed` for another revision, `withSesori` for a page that is back with its owner already
  (also the second of two taps), `alreadySettled`, `invalid`, and `decisionOnly` for a page the bridge acts on, whose
  `replyMode` is `decision`; every other Inbox page has `parts`. A note over the reject note's limit is a 400, an
  unknown page a 404.
- `get_work_item`, `list_question_pages` (under the waiting pages, as "sent back to refine" or "answered in part") and
  the notices show the answers, the message, what is still open and how to go on.
- Completing the work item closes the page. With any answer sent, in this round or before, it ends as answered, and what
  was blocked on it unblocks. After Refine alone it ends as withdrawn with the owner's line as the reason, and the
  result names the items still blocked on it.
- The 2.0.1 app keeps listing such a page as waiting, though the badge no longer counts it, and can still submit or
  reject it, which overtakes the request and completes its work item. Sesori's `dismiss_question_page` closes the page
  as completing the work item does, also one that already came back to the user. Dismissing a page, or withdrawing a To-do, the user sent back to refine repeats their
  message in the tool's result.
- An older app's Submit or Reject still reaches Sesori when its notice about the return is on its way: only the state a
  notice carried is recorded as told.

#### Giving an item back

- `update_question_page` or `update_todo` on an item With Sesori, after Submit, Reject, Done or Refine, gives it back:
  it waits again, marked Updated and unread, without the old answers or outcome, and its work item is completed in the
  same transaction. A page gets a new revision, so answers to the round before are refused as changed.
- A page keeps everything the user answered in `sentParts`, over any number of rounds and also after a full Submit. A
  question they answered can't come back under its id: `update_question_page` is refused and asks for a new id.
  `what_changed` (one line, up to 500 characters) is the page's `result` until the user acts again.
- It is refused, changing nothing, until the outcome was told: Sesori read its notice, and the agent the answer was sent
  to read its message (an agent that left, moved or retired no longer counts). So an update written before the user
  acted never deletes what they sent. The refusal says who has not been told, where to read the answer, and to change
  the item after that. A paused agent is told only once it is resumed, so giving back waits until then. When that agent
  can't be reached, Sesori can complete its work item instead, which closes the page or To-do; the refusal says so.
- That sends the user's phone one notification, under the same priority setting as a new item. An update to an item that
  already waits sends none.
- Sesori may do this for every item of its profile. An agent may only for one filed for it, and only while it is With
  Sesori; the tool texts tell it to go through Sesori for public text and approval of exact wording. Filing, adding
  questions, dismissing and withdrawing stay Sesori's.
- Once the owner completed the work item, the page or To-do can't be changed.
- The 2.0.1 app keeps listing a To-do in refine under its open ones with the Refining tag, though the badge no longer
  counts it, and can still send Done, Reject or another Refine for it. A page given back there can show twice until its
  list reloads from the start.

#### Other To-dos

- A notification To-do (an agent's or Sesori's notification to the user, kept in the To-dos) reaches no one when the
  user settles it: no `pagesAnswered` line for Sesori and no message to the sending agent.
- An approval To-do (the bridge asks before it runs an agent's `run_with_secret` command, or a script duty's script
  with its secret; see sesori-mcp.md) is high priority and
  answered only through `POST /todo/approval` with `approve`, `deny`, `alwaysAllow` or `allowForTime` (with
  `allowForSeconds`, 1 second to 30 days, else 400); the first answer wins and a later one is "already settled". `/todo/settle` and `/todo/ask` refuse it with 409 "Update the Sesori app to approve
  or deny this.", so an app that doesn't know approvals can't settle it by Done. Its outcome reaches Sesori and the
  agent in no notice or message: the bridge tells the asking session how the run went, also when a
  bridge restart cut the approved command short (once, and it never runs again). While it waits, a bridge restart, an expired
  secret, the user removing the secret, the agent's `forget_secret` or its `withdraw_secret_run` withdraws it. Its
  details never hold the secret.
- A secret run's approval also carries `reason`, the agent's own sentence on why it asks (null when it gave none), and
  `timeOffer`: the minutes it asked for (null when it named no time) and when the secret is deleted. A null `timeOffer`
  is an older bridge that can't allow a time. The push names neither.
- An open approval shows its tags, "<agent> • <session>", the title, the facts (Reason, Secret, Folder) and the whole
  command, then that it runs as the user. That part scrolls and fades out at its end while more follows. What the
  answers cover and the answers stay in place below it, in the phone's sheet and the desktop dialog.
- A secret run that asked for a time leads with "Allow for <time>"; "Allow once" and "Always allow" stand side by side
  below it, and Deny apart. One that named no time, or none from an older bridge, leads with "Allow once"; "Allow for a
  time" asks for 1 hour, 4 hours, 24 hours or 7 days, and is missing for an older bridge. A time never outlasts the
  secret: one deleted in 40 minutes offers only 40 minutes. A narrow screen or larger text puts all answers in one
  column, and large text (over 1.3) shows the command first and each fact's label above its value. At 320 px and twice the text
  size every answer is still reached by scrolling the answers.
- `allowForTime` counts for the asking agent only, from the answer on and never past the secret's own end; `alwaysAllow`
  counts for every agent that may use the secret, and a time given later in a request leaves it as it is. Either is
  saved first. Then that agent's other waiting requests for
  the same secret, commands and script duties alike, go ahead too: each closes as approved with the note "Covered by
  your answer to another request for this secret." and its session hears the result as usual. Requests of other agents,
  for other secrets or to save a command's output stay open, as do all once the permission is over or revoked, or could
  not be saved. `approve` and `deny` answer only the one request. A request answered at the same moment runs once.
- A secret save approval To-do (`save_secret_from_command`; see sesori-mcp.md) works the same way with Allow once and
  Deny only. Its row shows the title "Save a command's output as the secret “<title>”" and the command; its
  sheet adds the Secret (title · Key · retention) and Folder facts and says the output is saved as the secret
  and the agent sees only its id, title and length. An app that predates it shows "Update the Sesori app to answer
  this." A bridge restart or the agent's `withdraw_secret_run` withdraws it.
- An approval To-do from `request_added_server` (see [Added MCP servers](added-mcp-servers.md)) has Allow and Decline
  only, both with an optional note, on its own page. Unlike the other approvals, its outcome
  reaches Sesori in a notice, and it closes as "Allowed" or "Declined".
- A secret question carries its own `secret_name` (required) and an optional `secret_note`, separate from the question's
  title: the saved secret takes them, and a page filed by an older bridge falls back to the question's title. The
  bridge refuses a name over 200 characters, on two lines or with hidden characters, and a note over 200 (the user may write up to 1,000 in Settings › Secrets). A joined
  emoji such as 👩‍💻 is fine.
- `POST /secrets/update` (`secretId`, `title`, `note`) renames a kept secret and replaces its note. A null title or note
  stays as it is, unchecked, and an empty note is removed; an invalid name or note is a 400 and changes nothing. The value and the "always allow" choice stay as they were.
- Settings › Secrets lists each secret with its name (up to two lines at large text) and its note on one line
  each, cut with an ellipsis, and a mark:
  "Always allowed", "Until 18:40" (a date when not today; the last end when agents have different ones) or "Asks each
  time". A tap opens it in full in a sheet, or a dialog on desktop: the whole name and note, who can use it, its type,
  when it was last used and is deleted, and "When an agent wants to use it" with Ask each time, Allow for a time and
  Always allow. A time shows its end and what is left to the nearest minute ("4h left" right after picking 4 hours, "1m
  left" to its end), for each agent by name when it doesn't count for all of them the same;
  the mark, the details and the ends to pick from follow the clock, and for a day the details say when a time ended.
- On a Linux computer, "Kept in a file only your account can read. Not encrypted." stands below the secrets kept until
  the user removes them, and not below the day-long ones. It also stands on the approval that saves a command's output
  as such a secret.
- At large text (over 1.3x) a mark such as "Asks each time" takes a second line instead of ending in "…".
- Allow for a time asks how long, names every agent it will count for before the tap, and also takes a picked day and
  time, up to 30 days and never past the secret's end. A tap on the chosen time picks another. Setting Ask each time ends a time early.
- With a bridge that knows no times, the details have only Ask each time and Always allow, and "Asked by" instead of who
  can use it. A kind of permission the app doesn't know has no mark and none of the choices checked.
- The details close when the secret is removed anywhere or the app switches computers. While a change is on its way they
  hold the choices and show progress; one the computer didn't confirm says so and shows what the computer holds.
- Edit name and note in the details opens a sheet, on phone and desktop. It keeps the old
  name when the field is left empty, and an emptied note is removed. It takes line breaks out of the name and invisible
  characters out of both, and sends only what changed. It closes once that is saved; a text that is too long, refused
  or could not be sent stays in the open sheet with the reason. An
  open page picks up a new name, note, last use or removal by itself.
- Settings › Secrets reads `GET /secrets`: the kept secrets newest first with title, form, retention (`ephemeral`,
  or `persistent` on Windows and macOS signed releases), the asking agent's name (the agent among the secret's receivers, else Sesori's name, else none),
  received, expiry (received + 1 day; none for a persistent one) and last-used times, whether it is always allowed, the
  names of the agents that may use it (`usableBy`), and its `permission`: asks (with the end of the last allowed time),
  allowed for a time (each agent with its end) or always. `alwaysAllowed` is false for a time, so an older app shows such
  a secret as asking. The response never holds a value. `POST /secrets/remove` deletes a secret, withdraws its waiting approval To-dos and tells each asking session
  its run was cancelled because the user removed the secret; `POST /secrets/always-allow` sets or clears always
  allow; clearing it makes the next run ask again; `POST /secrets/allow-for-time` (`secretId`, `seconds`, up to 30 days) lets every agent
  that may use it do so without asking until the time is up. Allowing always or for a time here also lets the waiting requests it covers,
  commands and script duties of every agent it names, go ahead: each closes as approved with the note "Covered by what
  you allowed for this secret in Settings." A save of a command's output, another secret's request or one of an agent it
  doesn't name stays open. All three succeed when the secret is already gone.
- A secret allowed for a time asks again once the time is up; a command already running goes on. The time is cut to the
  life of a secret deleted after a day, runs on while the computer sleeps, survives a bridge restart for a persistent
  secret, follows its agent to a new conversation, and covers script duties. Clearing always allow ends it early. A
  time the bridge saw as over, at a command or in the list, stays over when the computer's clock is set back; a time
  also ends when the clock is more than a minute before its start or the secret's last use. A permission that can't be
  read asks. A change that can't be saved fails and changes nothing.
- A persistent secret (Linux, Windows, and macOS signed releases) keeps its value in the secret store and the rest in
  the bridge database. On macOS that is the login keychain (generic password, service `sesori-secrets:<scope>`, label
  "Sesori secret"); on Windows, Credential Manager (generic credential `sesori-secret:<scope>:<id>`, comment "Sesori
  secret", values up to 2,560 bytes). The scope is derived from the bridge's data dir with symlinks resolved, so two
  data dirs never share or sweep each other's items. On Linux, desktops included, each value is a file of its own in
  `<data dir>/secrets/agents` (`secrets/mcp-servers` for added MCP servers), not encrypted, mode 0600 in a 0700 folder
  and replaced in one step. A damaged or unreadable file is logged without its contents and kept, and the others work.
  An unreadable one stays locked until a later start. A damaged one counts as gone: agents can ask for it again, and a
  new secret of the same title for the same session deletes the damaged file. The check at start writes no file, so a
  full disk doesn't lock the saved secrets. A folder that doesn't keep those modes, such as a Windows drive under WSL,
  counts as a store that doesn't open. A persistent secret survives restarts and updates until the user removes it in
  Settings › Secrets, which deletes both. A removal that reports success never comes back after a restart; a failed one
  leaves the secret listed so it can be retried. Agents can't `forget_secret` it. The bridge never shows a store prompt:
  when the store doesn't open on a start (a locked keychain, a macOS build that isn't a signed release, or a Linux
  folder that is refused), those secrets are missing from Settings but kept, nothing is deleted, and an agent using or
  asking again for one gets "is saved, but this computer's secret store wasn't available when Sesori started; it becomes
  usable after Sesori restarts with the store unlocked". A stored value the bridge can't parse is skipped with an error
  log and kept; the start goes on.
- Submitting a page with a persistent secret while the store is closed for this start, or when it refuses the write,
  stores and sends nothing: the page stays open with "Couldn't save the secret. Restart Sesori on your computer."
  (`secretNotKept`). A value longer than the store keeps (on Windows 2,560 bytes as UTF-8, a username and password
  together) likewise stores and sends nothing and shows "Too long to save on this computer." (`secretTooLong`; the
  limit stays on the wire but the app shows no number). The bottom bar grows to show a message in full. A message
  taller than a third of the page scrolls, and gives way further with the keyboard up, so Submit and Refine stay on
  screen at any text size. Older apps read both as an unknown result.
- A notification To-do's agent tag reads "from <agent>" (the sender), not "for <agent>", in the list and the detail.
  Its detail shows its title and body, then "Why: <reason>" and **Open chat**, which closes the
  To-do without settling it and opens the sender: the agent's page (pushed on the phone, the Agents tab or a page over
  the chat on desktop), or Sesori's chat (the Chat tab on the phone; on desktop the chat is already beside it, and in a narrow window the
  Inbox it opened from closes too). While
  open it offers one **Dismiss** (settles done with an empty note, then closes) and no note field, Done, Reject or
  Refine. Open chat stays on a closed one.
- In Sesori's chat, the "Your answers went to Sesori" card opens the one page it names from With Sesori or Done; for
  several pages, or one the list no longer holds, it shows the Inbox. When it names no page, only To-do
  outcomes, it opens its one To-do the way the Inbox does (a sheet on the phone, the panel or a sheet on desktop),
  read-only from With Sesori or Done once settled, and read-only ("This To-do is closed.") even while the lists still hold it open;
  several To-dos show the Inbox (closing a To-do open over its list), and one the loaded lists no longer hold
  answers with "This To-do is no longer in your lists"; while the lists load or after they failed, the Inbox shows
  with its spinner or Retry instead. The "You sent “<title>” back to refine" card opens that To-do, or gives the same
  answer when the loaded lists no longer hold it; while the lists load or after they failed, it shows the Inbox
  with its spinner or Retry, like the answers card. On desktop with the panel hidden for lack of room, a card that falls
  back to the Inbox shows it over the chat instead, and its rows open over it, also once the
  window is wide again. The phone and desktop shells provide these through `SesoriChatActions`; an ordinary session's
  chat shows the cards plain.

## Regression Levels

| Level | Boundary | Plugins | Platforms | Added coverage |
|---|---|---|---|---|
| L1 Smoke | Client end to end | Representative | Headless iOS simulator | Sesori files a page and a To-do; both appear as rows in the Inbox with its count; answering the page moves it to With Sesori, and to Done once Sesori completes its work item. |
| L2 Routine | Automated | None | Not included | `inbox_cubit_test` (opening markers and reported mismatches), `sesori_opening_card_test`, `inbox_question_page_source_test`, `inbox_repository_test`, `pending_page_cubit_test`, `inbox_page_rounds_test`, `question_page_rounds_test`, `question_page_secret_field_test`, `sesori_inbox_views_test`, `question_page_screen_test`, `sesori_home_screen_test`, `desktop_sesori_screen_test`, `session_detail_message_list_test`, and the bridge's `linux_secret_files_test`, `inbox_service_test`, `sesori_inbox_migration_test` and `sesori_inbox_read_state_migration_test`: read, unread and snooze state, ordering (pages and To-dos together), page row summaries, reload triggers, open-then-reload, revisions and changed pages, partial submit, refine, sending part of the answers, returned and live-updated pages, decision pages and an older bridge's pages, To-do actions, note limit, stale and gone details, and the chat cards' fallbacks, including a To-do-only answers card opening its To-do or saying it is gone, a refine card's gone To-do, the lists shown over the chat on a narrow desktop window, the four filters with their counts, empty texts and times, approvals pinned as rows without buttons, the With Sesori rows, opened items, result lines and an older bridge, moves without a jump, the Done merge with uneven ends, its older slices loading on scroll and their failure, and reloads keeping older rows; the secret key field's multi-line paste, masking, blocked copy and cut (menu, shortcut and accessibility), whole-value paste, Clear, and dropped read-only or stale pastes. |
| L3 Release | Client end to end | Representative | Headless iOS simulator | A multi-question page opened from its row, sent in part, returned with a follow-up and then submitted; a half-answered page refined and returned with its answers; a page rejected with a note; a settled page reopened read-only from Done and from the chat card; Done, Reject with a note, and Refine answered by Sesori's `update_todo`; urgent ordering; each filter with its count, and Done scrolled past the newest 20; the lists narrowed by kind, agent and priority, and cleared; a secret question answered with a multi-line fixture key, hidden and revealed, Clear and paste over a value, arriving at the bridge with its line breaks. |
| L4 Extended | Client end to end | Representative | Headless iOS simulator | Sesori updates a page while it is open (changed reload with kept answers) and while its row is shown (orange dot and "Updated" once it was read); Sesori withdraws an open page and an open To-do; the same item settled on a second client first; bridge offline during a page submit and a To-do send; profile switch with a To-do open; reconnect reloads. |
| L5 Full | No additional coverage | Not included | Not included | No additional coverage. |

## Exploration Guidance

- Vary page shapes around the row summary: one choice question titled like the page or not, several questions, a
  text question, an intro only.
- Settle the same item from two places in different orders: two clients, Sesori's withdraw racing the user's Done.
- Use long and Markdown-heavy To-do titles and details, links of allowed and refused schemes, and notes near the
  4,000-character limit.
- Switch profiles or drop the connection with a send in flight.

## Failure Signals

- A page Sesori adds questions to after the user opened it, or answers applied to content the user didn't see.
- An inbox page refusing Submit because a required question is unanswered.
- An answer sent twice, lost by Refine, or still editable after it was sent; a typed secret in a draft, a request to refine
  or the sent answers.
- An open page that jumps, or loses typed text or the cursor, when Sesori updates it.
- A secret's value in a log, or a Linux secret file another account can read.
- A To-do detail closing a different route, or closing after a refused or failed send.
- Lists or counts that stay stale after an answer, a reconnect or a profile switch, or another profile's items
  showing.
- An item in both With Sesori and Done, in neither after an answer, or a row jumping as it moves.
- Older Done rows vanishing, repeating or landing above shown ones after a reload or an older slice, or Done loading on
  without a scroll.
- A filter's count that differs from its rows, or a chosen filter leaking to another profile.
- The kind, agent or priority choices changing the badge, or hiding items with no chip that says so.
- A chat card opening the wrong page or To-do, or doing nothing when the item is no longer listed.
- An answer or outcome never reaching Sesori, or reaching it twice without a crash in between.
- An answer stored without its work item, two work items for one answer, or one for something the bridge carries out.
- A page or To-do still handed over after its work item was completed, or settled without a line.
- An agent never told the id of a page or To-do filed for it, or told of an untagged one.
- An answer for an agent not sent to it, sent to an agent that left the profile, or sent without the "already sent"
  mark in Sesori's notice (or with the mark and no message).

## Known Limitations

- Which questions changed is known only to the device that showed the version before, until the app restarts.
- Refining a page or sending part of it reports no analytics event.
- Opening a To-do reports no analytics event; only finishing or refining one does.

## Sources

- `client/module_app_ui/lib/src/features/sesori/sesori_inbox_views.dart`
- `client/module_app_ui/lib/src/features/sesori/sesori_chat_actions.dart`
- `client/module_app_ui/lib/src/features/session_detail/widgets/sesori_notice_card.dart`
- `client/module_app_ui/lib/src/features/session_detail/question_page/question_page_screen.dart`,
  `question_page_sent_answers.dart`, `question_page_scroll_anchor.dart`
- `client/module_core/lib/src/cubits/inbox/inbox_cubit.dart`
- `client/module_core/lib/src/cubits/session_detail/pending_page_cubit.dart`
- `client/module_core/lib/src/services/question_page_source.dart`
- `client/module_core/lib/src/services/inbox_question_page_source.dart`
- `client/module_core/lib/src/services/agent_question_page_source.dart`
- `client/module_core/lib/src/repositories/inbox_repository.dart`
- `client/module_core/lib/src/repositories/inbox_sections_store.dart`
- `client/app/lib/features/sesori/sesori_home_screen.dart`
- `client/desktop/lib/features/sesori/desktop_sesori_side_panel.dart`
- `bridge/app/lib/src/services/inbox_service.dart`
- `bridge/app/lib/src/routing/open_inbox_page_handler.dart`, `submit_inbox_page_handler.dart`,
  `reject_inbox_page_handler.dart`, `settle_todo_handler.dart`, `ask_todo_handler.dart`, `get_inbox_handler.dart`
- Tests: `client/module_core/test/cubits/inbox/inbox_cubit_test.dart`,
  `client/module_core/test/cubits/session_detail/inbox_page_rounds_test.dart`,
  `client/module_core/test/services/inbox_question_page_source_test.dart`,
  `client/module_core/test/repositories/inbox_repository_test.dart`,
  `client/module_app_ui/test/features/sesori/sesori_inbox_views_test.dart`,
  `client/module_app_ui/test/features/session_detail/question_page/question_page_screen_test.dart`,
  `bridge/app/test/bridge/services/inbox_service_test.dart`,
  `bridge/app/test/api/linux_secret_files_test.dart`
- Plans: `.plan/completed/sesori-pivot/TRACKER.md` row 21 (21a #3059, 21b #3060);
  `.plan/completed/sesori-pivot-feedback/TRACKER.md` rows 7, 8, 8.c, 8.d, 8.e and 8.f
