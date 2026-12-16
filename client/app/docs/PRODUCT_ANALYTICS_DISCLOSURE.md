# Product analytics disclosure contract

This file is the review checklist for the public privacy notice and the private
App Store / Play metadata repository. It is not itself a published legal
notice. Product/privacy counsel must approve the final public wording before an
analytics-capable mobile release.

## Account-linked product analytics

Supported release builds may send bounded feature outcomes and canonical screen
categories with a server-derived pseudonymous account key. The Settings control
is enabled only after the authenticated server preference is known. Turning it
off suppresses these events immediately on that installation and synchronizes
the preference for reporting and other supported clients.

The event contract cannot carry source code, prompts, responses, transcripts,
reasoning, filenames or paths, repository/project/session names, coding
provider/model/agent/tool/command names, raw error text, OAuth identity, email,
IP address, or raw/hashed project, session, bridge, device, notification, or
account identifiers.

The one bounded exception is the harness. On the mobile and desktop apps,
`session_message_sent` and `session_created_with_message` carry a pinned
`harness` value naming which built-in coding harness (for example `claude_code`
or `codex`) ran the message. Any plugin ID the app does not recognize, including
one a newer bridge advertises, is sent as `other`; the raw ID never is. The
mobile app's `side_question_asked` carries the same value, beside the side
question's bounded outcome and never its text, and so does its
`session_message_edited`, beside the edit's bounded outcome and never the
prompt. No other event carries it, and
model, provider, agent, tool, and command names stay excluded. App versions from before it send none; reporting counts those as
`unknown`, a value no client sends.

## Sesori inbox

The mobile and desktop apps report how the user handles Sesori's inbox, each
event only after the bridge confirms the action. The events carry only these
pinned values, never a question, answer, note, To-do title or text, agent or
profile name, or any page, To-do, agent or profile id:

- `inbox_question_page_opened`: `question_count` (`0`, `1`, `2_5`, `6_plus`),
  the first time a question page is opened;
- `inbox_question_page_finished`: `outcome` (`answered`, `dismissed`),
  `surface` (`page` from the full page; earlier builds also sent `one_tap` from
  the Questions list) and
  `question_count`;
- `inbox_todo_finished`: `outcome` (`done`, `dismissed`);
- `inbox_todo_refine_requested`: no parameters, when the user sends a To-do
  back to Sesori to refine.

## Desktop app

The owner approved this wording themselves on 2026-10-31, with no outside review.
It is live in sections 3.5 and 10 of `https://sesori.com/privacy/`:

> The Sesori desktop app sends these same account-linked product analytics
> events directly to Sesori's servers, not to Firebase or Singular. Each event
> also carries the operating system (macOS, Linux, or Windows) and the app
> version. We derive the pseudonymous account key on our servers. Your IP address
> is visible to us when an event arrives and is used to limit abusive traffic,
> but we do not store it with these events.

> **Desktop product analytics events**: retained for up to 9 days in our
> operational database and up to 90 days in a restricted analytics dataset, after
> which only the curated facts described below remain

Those curated facts follow the 14-month limit under "Retention and deletion
limits".

- Desktop release builds report from the same closed event set. Debug and profile
  builds, and source builds without a bundle identity, send nothing.
- The same Basic Usage Analytics switch governs these events, and the auth server
  rechecks the account's preference when each event arrives.
- The desktop app has no Firebase or Singular SDK, so the items below that name
  them apply only to the mobile app.
- The desktop app drops the events only the phone sends: desktop linking, the
  CEO call invitation, and `desktop_restart_requested`, which reports only
  whether a restart into a ready Desktop update was asked for now or when idle.

## Data outside that control

The control does not stop:

- Firebase automatic installation-level events or Firebase's pseudonymous
  installation/device and approximate-location processing;
- Firebase's release-only account-less sign-in attempt funnel and recommended
  `sign_up`/`login` outcomes, carrying only a pinned sign-in provider, bounded
  failure kind, or pinned authentication method;
- Singular's release-only install/session attribution, SDK-generated device
  identifier, parameter-free standard authentication conversion events, and
  the parameter-free `bridge_paired` / `sesori_first_reply` activation events;
  this integration limits advertising identifiers, permits attribution-data
  sharing with advertising partners, and sets no Sesori user identity;
- account and bridge records required to operate Sesori;
- behavior from an older app version; or
- a remote supported installation until it next establishes authentication or
  explicitly refreshes its preference.

The Firebase account-less authentication catalog has no account key or attempt
identifier and cannot be reliably filtered for internal/test release traffic.
The attempt funnel is diagnostic only. Firebase receives `sign_up` only when
the auth server reports that the operation created the account, and receives
`login` only for a confirmed existing account; a forward-unknown status produces
neither recommended event. Both carry only the pinned `method`. GA4 may use
`sign_up` as an acquisition key event, but it is not the canonical account
registration metric; recurring `login` remains a normal event.

Separately, Singular receives `sng_login` after every successful interactive
authentication and `sng_complete_registration` immediately before it only when
the auth server reports that the operation created the account. Those standard
events carry no provider, account identifier, or other event attributes. Neither
Firebase nor Singular authentication outcomes are sent for session restore,
token refresh, failure, cancellation, or a displaced attempt.

Singular also receives `bridge_paired` the first time this installation reaches
a successful encrypted bridge connection and `sesori_first_reply` the first time
Sesori finishes a reply to a message the user sent in Sesori's chat. Each is
persisted and sent at most once per installation with no properties. Opening or creating an empty
session, offline queueing, answering a permission/question, and failed outcomes
do not qualify. These behavioral attribution events remain outside the Basic
Usage Analytics control by owner decision.

## Singular attribution release gate

The release lanes require and inject Singular's build credentials. The bundled
iOS framework also ships Singular's vendor privacy manifest, which declares a
linked device ID, tracking, and advertising/analytics purposes; runtime flags do
not rewrite that manifest. Product/privacy counsel must therefore review the
binary and store declarations before distributing it and approve Singular's
install/session and SDK-generated device-ID scope, retention, deletion handling,
and corresponding Apple privacy and Google Play Data safety declarations before
a production release. The existing Basic Usage Analytics switch does not
control this attribution SDK.

This scope deliberately removes Android's Google Play Services and AdServices
advertising-ID permissions and keeps `limitAdvertisingIdentifiers=true`.
`limitDataSharing=false` permits Singular to share attribution data with
advertising partners for campaign measurement; it does not add IDFA/GAID
collection or an ATT prompt. Sesori sets no custom user ID, attaches no
attributes to standard authentication events, sends no properties with the two
closed activation events, does not handle Singular Links, and does not register
uninstall tokens. Broadening any of those boundaries requires a separate privacy
and product decision.

## Retention and deletion limits

- Google Analytics upstream retention is configured to two months.
- The restricted raw BigQuery export expires after 90 days.
- Minimized pseudonymous curated event facts are initially retained for 14
  months; routine product and dashboard viewers cannot access raw datasets or
  pseudonymous keys.
- Account deletion can suppress future account-linked reporting and repeatedly
  remove later keyed uploads. Automatic-only installations that never emitted a
  keyed event cannot be linked back to an account by design, so their upstream
  data follows the two-month limit and an already-exported restricted raw row
  may remain until its 90-day expiration.

## Release checklist

- [ ] Update and publish `https://sesori.com/privacy` with the approved scope,
      identifier, Firebase/Singular boundaries, retention, synchronization, and
      deletion wording above.
- [ ] Update the private store-metadata repository for both Apple privacy
      details and Google Play Data safety using the same approved claims.
- [ ] Confirm the Settings wording and store/privacy wording describe the same
      control rather than an account-wide or Firebase-wide kill switch.
- [ ] Review Singular's bundled privacy manifest and update store declarations
      before distributing a binary that contains the SDK.
- [ ] Confirm Firebase receives mutually exclusive `sign_up`/`login` outcomes,
      GA4 marks only `sign_up` as a key event, and neither is used as the
      canonical account-registration count.
- [ ] Confirm the public policy and store declarations disclose partner
      attribution-data sharing plus the preference-independent, parameter-free
      activation events.
- [ ] Confirm Singular retention/deletion settings and record product/privacy
      counsel approval before a production release.
- [ ] Record product/privacy counsel approval and the first approved app version
      in the private release record.
- [ ] Before the first release that sends `harness`, make the public notice's
      sentence listing "coding provider, model, agent, tool, or command names"
      name the harness exception above.
