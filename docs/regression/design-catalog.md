# Design Catalog

## Capability

The design catalog renders production `theme_prego` components without loading
either product shell or any authentication, relay, routing, analytics, or
production service setup. A single typed scenario registry drives Widgetbook
navigation, the curated state matrix, and the checked-in agent-readable JSON
manifest.

Synthetic examples are mandatory. A component edit is reviewable only when the
catalog still resolves, analyzes, renders its curated scenarios, and builds as
a static Flutter Web application.

## Regression Levels

| Level | Additional coverage |
|---|---|
| L1 Smoke | Automated: validate unique scenario identifiers, production-valid button combinations, manifest parity, navigation coverage, rendering of every curated state, the detent sheet use case opening its sheet, the presence (phases and speaking), Halo field, stagger and motion-token previews rendering in both themes; `PregoStagger` tests cover the paced order, reduced motion, taps while fading and no replay on rebuild; `PregoPresence` and `PregoHaloField` widget tests cover loading, motion, reduced motion, hidden routes, the ring pausing while scrolled out of view, speaking (the halo lifts, reduced motion changes only colour, the level settles and stops ticking, a hidden ring holds still), the field's settle and semantics. |
| L2 Routine | Client end to end: build the release web catalog and interact with the solid-button playground, light/dark themes, iOS/Android viewports, enabled clicks, disabled/loading states, and the all-states matrix in a browser. On a headless iOS simulator, the detent sheet's drag, scroll, keyboard, dismissal, and screen-reader behavior match Exploration Guidance. |
| L3 Release | Packaged or external: once private PR previews are enabled, verify a trusted same-repository PR receives an Access-protected interactive preview without production credentials, services, data, or analytics. |
| L4 Extended | No additional coverage. |
| L5 Full | No additional coverage. |

## Exploration Guidance

- Change hierarchy and tone in different orders, including unsupported pairs;
  the playground must explain invalid combinations instead of constructing a
  production-invalid widget.
- Exercise hover, press, focus, enabled, disabled, loading, icon-only, and
  full-width behavior in both Prego themes, at every solid-button size down to
  the 30 px `xs` (an icon-only `xs` button is a 30 px square).
- Resize freely and use at least one iOS and one Android viewport.
- Compare an individual scenario with the same card in the all-states matrix.
- In **Prego → Detent sheet → Side chat**, the sheet's height must follow the
  finger without a jump at the start of a drag, and spring (or, with reduced
  motion, move at once) to half or full height on release. A drag down on the
  list at its top moves the sheet; a drag up at half height grows it before
  the list scrolls. The scrim is light at half height and deeper at full, the
  page behind keeps adding lines, and the keyboard lifts the input without the
  sheet covering the status bar. It closes on a fast drag down from half
  height and on a scrim tap; a screen reader offers Expand at half height and
  Collapse at full.
- In **Prego → Presence → Phases**, the Halo ring breathes while resting, a
  comet travels round it while waiting, and switching to arrived flashes once
  and sends one ripple out without a jump. Check both themes at 26 px and at
  splash size; the line stays sharp and the glow is never clipped. Under
  reduced motion each phase holds a still frame (a partial comet while
  waiting, a held glow once arrived).
- In **Prego → Presence → Speaking**, the centred (80) and docked (26) rings
  speak side by side: the halo widens, a bright sweep travels round it with a
  quick shimmer, and the colours run from azure through cyan to violet, while
  the line never moves or changes width. Toggling Speaking eases in and then
  settles back with no jump. In light the halo reads as clearly as in dark.
  Under reduced motion only the colours fade, with no sweep, shimmer or glow
  change.
- In **Prego → Halo field → Arrival and hand-off**, the veil drifts slowly in
  the upper part (ink navy with grain in dark, a pale cool wash on paper in
  light), and the ring's light spills softly around it. Switching Arrived on flares the veil once with the ring's arrival;
  switching Settled on fades the ring out and eases the whole field into the chat's surface
  (`#141414` dark, `#FCFCFC` light) with no flash or banding at the end, and
  the field then stops drawing frames. Under reduced motion the field holds a
  still frame and never flares; the settle still dissolves.
- In **Prego → Stagger → Paced entrance**, the label, the two-tone headline,
  the body and the Replay button fade up a few pixels in that order, and
  Replay runs it again. Under reduced motion everything shows in place at once.
- In **Prego → Motion → Durations and curves**, the four durations show in
  order from quick to slow with their milliseconds, and each curve's drawing
  matches its name (emphasized rises fast and settles, exit starts slow).
- Confirm `web/catalog_manifest.json` changes only after the typed registry is
  intentionally changed and regenerated.

## Sources

- `client/design_catalog/lib/src/catalog_scenarios.dart`
- `client/design_catalog/lib/src/prego_button_catalog.dart`
- `client/design_catalog/test/`
- `client/design_catalog/lib/src/prego_detent_sheet_catalog.dart`
- `client/module_prego/lib/components/buttons/prego_buttons_solid.dart`
- `client/module_prego/lib/components/surfaces/prego_detent_sheet.dart`
- `client/design_catalog/lib/src/prego_presence_catalog.dart`
- `client/module_prego/lib/components/presence/prego_presence.dart`
- `client/module_prego/shaders/prego_presence.frag`
- `client/design_catalog/lib/src/prego_halo_field_catalog.dart`
- `client/module_prego/lib/components/surfaces/prego_halo_field.dart`
- `client/module_prego/shaders/prego_halo_field.frag`
- `client/design_catalog/lib/src/prego_stagger_catalog.dart`
- `client/module_prego/lib/motion/prego_stagger.dart`
- `client/design_catalog/lib/src/prego_motion_catalog.dart`
- `client/module_prego/lib/motion/prego_motion.dart`
