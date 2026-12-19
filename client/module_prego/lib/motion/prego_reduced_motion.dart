/// Reduced-motion support for the Prego design system's animated components.
library;

import "package:material_ui/material_ui.dart";

/// Whether the platform is currently asking for reduced motion.
///
/// Two sources have to be consulted: [MediaQuery] only carries Android's
/// "Remove animations", while iOS's "Reduce Motion" surfaces solely through
/// [AccessibilityFeatures.reduceMotion]. Checking one of them leaves the other
/// platform's users with motion they asked not to see.
///
/// Changes to the second source don't rebuild dependents on their own —
/// [PregoReducedMotionStateMixin] owns the observer that reacts to them.
bool prefersReducedMotion(BuildContext context) {
  if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) return true;
  return View.maybeOf(context)?.platformDispatcher.accessibilityFeatures.reduceMotion ?? false;
}

/// Keeps a repeating animation in step with the platform's reduced-motion
/// preference.
///
/// A repeating [AnimationController] schedules a frame every vsync for as long
/// as it runs, so an indicator that merely *paints* a static frame under
/// reduced motion still costs a frame a tick. Implementers therefore expose
/// [startMotion]/[stopMotion] and this mixin decides which to call, from the
/// preference and the component's own [motionEnabled].
///
/// The mixin owns the [WidgetsBindingObserver] registration that makes
/// [didChangeAccessibilityFeatures] fire — without it, toggling iOS Reduce
/// Motion while the widget is on screen would never be noticed.
///
/// [syncMotion] runs on [didChangeDependencies], on accessibility changes and
/// on app lifecycle changes.
/// Components with their own reasons to re-evaluate — a changed widget
/// configuration, a timer elapsing — call it themselves; it is deliberately not
/// wired into `didUpdateWidget`, so a component can settle its own state before
/// the animation is re-synced against it.
mixin PregoReducedMotionStateMixin<T extends StatefulWidget> on State<T>, WidgetsBindingObserver {
  /// Whether the component wants to animate at all, ignoring the platform
  /// preference. A component that is idle, or not yet visible, returns false.
  bool get motionEnabled;

  /// Start the repeating animation. Called only when motion is both wanted and
  /// allowed, and only when it isn't already running.
  void startMotion();

  /// Stop the repeating animation and settle it on a presentable frame.
  /// [AnimationController.stop] leaves `value` wherever the animation happened
  /// to be, which is rarely the frame a component wants to rest on.
  void stopMotion();

  /// Whether the animation should be running right now. Motion runs only while
  /// the app is in the foreground with focus. A hidden, paused or detached app
  /// shows nothing. An inactive one is still on screen, most often an unfocused
  /// desktop window, but ambient motion there costs battery for a window the
  /// user isn't working in, so it holds still until focus comes back.
  bool get motionAllowed => motionEnabled && _appIsFocused && !prefersReducedMotion(context);

  /// Whether motion is stopped only because the window lost focus. The app is
  /// still on screen then, so a transition cut off mid-way should hold its
  /// current frame and carry on from it in [startMotion], not jump to its end.
  bool get motionPausedForFocus =>
      motionEnabled &&
      WidgetsBinding.instance.lifecycleState == AppLifecycleState.inactive &&
      !prefersReducedMotion(context);

  bool get _appIsFocused => switch (WidgetsBinding.instance.lifecycleState) {
    null || AppLifecycleState.resumed => true,
    AppLifecycleState.inactive ||
    AppLifecycleState.hidden ||
    AppLifecycleState.paused ||
    AppLifecycleState.detached => false,
  };

  /// Start or stop the animation to match [motionAllowed].
  void syncMotion() {
    if (motionAllowed) {
      startMotion();
    } else {
      stopMotion();
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    syncMotion();
  }

  @override
  void didChangeAccessibilityFeatures() {
    super.didChangeAccessibilityFeatures();
    if (!mounted) return;
    // The painted frame, not just the ticker, depends on the preference.
    setState(() {});
    syncMotion();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    // Like reduced motion, focus and visibility can change the painted frame, not just the ticker.
    setState(() {});
    syncMotion();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }
}
