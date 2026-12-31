# Popup Alerts

## Capability

The app-wide transient feedback surface. Popup alerts replace Material snackbars
and render above the current route, below the top navigation bar.

## Required Behavior

- Success, info, warning, error, and loading variants use the matching icon and
  icon colour from the Prego design system; the icon alone carries the variant,
  with no coloured glow behind the card, on phone and desktop.
- An alert without supporting text stays compact; supporting text and optional
  actions expand the card without clipping at accessibility text sizes.
- An alert with actions but no supporting text keeps its icon, title, actions,
  and close button on one vertically centred row.
- The card is centered with 16 px screen margins and sizes to its content up to
  the available width.
- A newly presented alert replaces the alert already visible on the same route,
  including while the previous alert is still dismissing.
- Session-attributed backend alerts appear only while the matching session detail
  route is on top; unattributed backend alerts remain app-wide.
- Alerts dismiss after three seconds by default, immediately when the close
  button is tapped, and on an upward swipe that follows the finger and completes
  on release.
- Alerts enter from just above their resting position with a fade and subtle
  scale over 220 ms, and fade upward over 160 ms when dismissed. On desktop,
  unless reduced motion is on, the card turns solid within its first 40 ms
  ([desktop shell](desktop-cockpit-shell.md)).
  Closing during entrance continues from the current position without a jump.
- Android Remove animations and iOS Reduce Motion use fade-only entry and exit,
  the same fade on phone and desktop (0.9 opaque at about 80 ms), including when
  the preference changes while an alert is visible. User-driven
  upward swipe dismissal remains available alongside close and automatic dismissal.
- Presented alerts expose a live region so assistive technology can announce
  transient feedback.
- An alert may carry an action and its own duration. The linked-computer alert offers Switch and
  stays eight seconds instead of the three-second default; pressing Switch dismisses it.
  The composer's notices that an attachment wasn't added stay five seconds:
  past the 50 MB limit, turned away for any other reason, an image format it
  can't read, or a pick or paste that failed. Its other notices keep the
  default.
- Alerts presented from asynchronous operations remain visible when the source
  row or modal is removed, and alerts raised from a modal or full-screen image
  viewer render above that route rather than behind it.
- Alerts sit below the top bar and any connection banner showing, and follow the
  banner as it appears or hides, without jumping. An alert raised from a context
  above its screen's scaffold, or after its source screen was closed, is placed
  below the screen showing when it appears.
- A tap on a web, mail or store link that the device fails to open answers with
  "Could not open the link", on phone and desktop, wherever the link stands:
  support in Settings and first setup, booking a call, links in messages, pull
  requests, files and images, and the store page after **Leave a review**. The
  log names the link's site at most, never its full address.
- When a computer newly appears in the signed-in account's list, phone and
  desktop announce it once with "<name> is now linked" and a Switch action that
  switches through the shared computer switch flow with source `alert`. The alert
  stays eight seconds. The first list after launch or sign-in, status-only
  changes, and the desktop's own computer are never announced; when several
  computers appear at once, only the most recently seen one is. Signing out
  dismisses a linked-computer alert still on screen.
- When the app leaves a computer that was removed from the account on another
  device, phone and desktop say once "“<name>” was removed from your account.",
  also when the setup page opens. A removal made in the app itself shows none.

## Regression Levels

| Level | Additional coverage |
|---|---|
| L1 Smoke | Automated: the owning widget suite proves each visual variant, placement below navigation, following a banner that appears or hides while the alert is visible (from a context inside or above the scaffold and from an explicit overlay), placement after the source screen is closed, auto-dismiss, close-on-tap, upward-swipe dismissal, replacement including replacement during dismissal, interrupted entrance, entry/exit direction and responsiveness, fade-only reduced motion and live preference changes, live-region semantics, sizing for short and long text and for action-bearing alerts, and overlay inset behavior when a modal strips top padding. Automated: the linked-computer cubit suite proves which list changes announce a computer (including the most recently seen of several added at once) and that sign-out withdraws it; its widget suite proves the Switch action and its source, and, coarsely, that the alert is still shown after five seconds and gone by nine. |
| L2 Routine | Client end to end on the release-target client platform: an alert raised by a real asynchronous operation survives removal of its source row or modal, and renders above a modal or full-screen image viewer. |
| L3 Release | Client end to end: a session-attributed backend alert appears on the matching session detail route and stays suppressed elsewhere, while an unattributed backend alert shows app-wide. |
| L4 Extended | Client end to end at accessibility text sizes: supporting text and actions expand the card without clipping. |
| L5 Full | No additional coverage. |

## Failure Signals

- An alert renders behind the top navigation bar, behind a modal, or behind the
  full-screen image viewer.
- An alert overlaps a connection banner, stays put while a banner appears or
  hides, or throws when shown after its source screen was closed.
- A session-attributed alert appears on an unrelated route, or an unattributed
  alert is suppressed.
- A replacement leaves two alerts visible, or replacing an alert that is still
  dismissing crashes or strands the surface.
- An alert outlives its source operation's route in a way that hides it, or a
  swipe or close tap fails to dismiss it.
- Supporting text or actions clip at accessibility text sizes.
- An alert jumps when dismissed during entrance, automatically slides or scales
  with reduced motion enabled, or is not announced by assistive technology.
- A link that fails to open leaves its tap without an answer.
- A linked-computer alert appears at launch or sign-in for already-linked
  computers, for the desktop's own computer, or for a status change, or its
  Switch action does not switch to the named computer.

## Sources

- `client/module_prego/lib/components/alerts/prego_popup_alerts_notifications.dart`
- `client/module_prego/test/components/prego_popup_alerts_notifications_test.dart`
- `client/module_app_ui/lib/src/platform/external_link_opener.dart` and its test
- `client/module_core/lib/src/cubits/linked_computer_alert/` and its tests
- `client/module_app_ui/lib/src/widgets/linked_computer_alerts.dart` and
  `client/module_app_ui/test/widgets/linked_computer_alerts_test.dart`
