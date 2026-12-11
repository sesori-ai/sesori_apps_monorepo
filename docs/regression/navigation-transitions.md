# Navigation Transitions

## Capability

The Sesori phone and desktop apps give route changes platform-appropriate motion while keeping the intentional login,
settings-modal and desktop main-pane transitions distinct.

## Required Behavior

- Standard pushes and pops use the Material platform transition: a horizontal Cupertino slide on iOS and macOS, and
  the configured Material transition on Android.
- On the phone, signed-in navigation starts at Sesori's home (`/sesori`). Agents (`/sesori/agents`), an agent page
  (`/sesori/agents/<agentId>`), Calendar (`/sesori/calendar`) and New profile (`/sesori/new-profile`) push over it with
  the platform transition. See [Sesori home and first run](sesori-home-and-first-run.md).
- A session page (`/sessions/<projectId>/<sessionId>`) is a top-level page that slides in with the platform transition
  (220 ms). A page pushed over it moves it aside as usual, but one that leaves it showing below, such as a question
  page sliding up over it, leaves it where it is. Typed routes keep path-like project identifiers percent-encoded, so a
  session's URL stays matchable.
- A session page's Back pops when there is a page below; with nothing beneath it, it goes to Sesori's home. A child
  or background-task page opened with a push pops to its parent. A fork's "Forked from" goes back when the origin is
  the page below and otherwise pushes the origin (see [Session edit and fork](session-edit-and-fork.md)).
- A notification opens its session over Sesori's home, so Back lands there; a notification for another computer
  switches to it first. A notification naming no session opens Sesori's home alone. A computer switch replaces the
  stack with the home. Android back closes one sheet at a time over a session before leaving the page.
- Settings and modal harness settings rise from the bottom on every platform; settings child pages (Notifications,
  Default input, Profile, Computers, Check-ins, Skills, harness details) use the standard platform push. Closing
  harness settings opened as the first page goes to Sesori's home.
- Login uses its intentional fade (500 ms) and logo hero motion. Custom login and session transitions honor
  reduced-motion mode without changing page identity or dropping in-flight screen state.
- An unmatched deep link on a cold start starts at splash rather than an error page; one arriving while a route is
  shown keeps that route.
- Desktop serves `/sesori` as its home, with the session page the notification opens over it. Main-pane pages
  cross-fade in place over 120 ms: the title line's controls never move, nothing slides, and the page underneath shows
  until the fade ends. Reduced motion switches at once. Dialogs, popups and the desktop settings window keep their own
  motion. A session page's "Sesori" breadcrumb lands on Sesori's home however the session was reached, and Cmd/Ctrl+[
  returns a pushed child to its parent (see [Desktop cockpit shell](desktop-cockpit-shell.md)).
- Modals that rise as bottom sheets on phone open as centred dialogs on desktop and fade in and out: forms,
  confirmations, agent questions, permission requests and reasoning. A dialog opened from a dialog stacks on it, and
  Escape closes only the top one. Reduced motion opens and closes them at once.
- A macOS trackpad overscroll in a dialog, an action sheet or a popover stretches steadily and settles back, even as
  buttons slide under the resting cursor. Content that fits does not scroll or bounce.

## Regression Levels

| Level | Boundary | Plugins | Platforms | Added coverage |
|---|---|---|---|---|
| L1 Smoke | Not included | Not included | Not included | No additional coverage |
| L2 Routine | Automated | Not included | Phone and desktop widget tests | Route-table coverage proves every route supplies a standalone page, only splash and login sit outside the signed-in shell, the login fade page and the settings fullscreen-dialog page, and an unmatched cold-start link going to splash; session routing proves a child pops to its parent, a page with nothing beneath goes to Sesori's home, and a covered session does not present a question over the page above it; the return-to-session tests prove a fork goes back to an origin below and otherwise opens it; shell system-back proves Android back closes one sheet at a time; the notification-open and computer-switch dispatcher tests prove a notification opens its session over the home (switching computers first) and a switch replaces the stack with the home; desktop router coverage proves Sesori is the home, the breadcrumb, Cmd/Ctrl+[ and notification opens; Prego modal coverage proves the phone sheet, the desktop dialog, stacked dialogs closing top first on Escape, the instant reduced-motion open, and a steady macOS trackpad overscroll; scroll view coverage proves content that fits stays still under a drag. |
| L3 Release | Client end to end | Representative | Headless iOS simulator | A standard push and pop (Agents, an agent page, Calendar), a session page opened from a notification and its Back to Sesori's home, and a settings child, each left by an edge swipe released mid-gesture (the page springs back) and completed, and by Back. The settings modal is a full-screen dialog with no swipe back: an edge swipe leaves it open, and its X closes it. |
| L4 Extended | Client end to end | Representative | macOS desktop; headless iOS simulator with reduced motion | Repeat the matrix with reduced motion enabled, and on macOS the main-pane fade and the breadcrumb. |
| L5 Full | Not included | Not included | Not included | No additional coverage |

## Exploration Guidance

Open a session from a notification while another page is on top, switch computers from a notification, and swipe back
slowly from an agent page and a session page. Toggle reduced motion while a login or session page is shown.

## Failure Signals

- A route appears or disappears instantly when reduced motion is disabled.
- iOS or macOS uses no transition, or Android loses its configured transition.
- A settings child rises as a modal, or the settings modal slides horizontally.
- A session page with nothing beneath leaves the app or lands anywhere but Sesori's home, a session URL whose project
  identifier contains filesystem-path separators does not match, or a pushed child returns to the home instead of
  its parent.
- A notification's Back skips Sesori's home, or a computer switch leaves a page from the previous computer on the
  stack.
- A desktop main-pane page slides, moves the title line's controls, or fades under reduced motion.
- A desktop modal rises as a bottom sheet, a phone modal opens as a dialog, Escape closes more than the top dialog, or
  a dialog fades under reduced motion.
- A trackpad overscroll in a dialog, action sheet or popover snaps back mid-gesture, or content that fits starts to
  scroll.

## Sources

- `client/app/lib/core/routing/app_router.dart`, `client/module_core/lib/src/routing/app_routes.dart`
- `client/app/test/core/routing/app_route_test.dart`, `return_to_session_route_test.dart` and
  `shell_system_back_test.dart` in the same folder
- `client/app/test/features/session_detail/adaptive_session_detail_routing_test.dart`
- `client/module_core/lib/src/routing/notification_session_route.dart`
- `client/module_core/test/routing/notification_open_dispatcher_test.dart`,
  `notification_session_route_test.dart` and `computer_switch_dispatcher_test.dart`
- `client/desktop/lib/core/routing/desktop_router.dart`, `client/desktop/test/core/routing/desktop_router_test.dart`
- `client/module_prego/lib/components/surfaces/prego_modal.dart`, with `prego_modal_test.dart`,
  `prego_popover_test.dart` and `prego_single_child_scroll_view_test.dart` under `client/module_prego/test/components/`
- Plan: sesori-pivot steps 25, 29 and 31 in [TRACKER.md](../../.plan/completed/sesori-pivot/TRACKER.md)
