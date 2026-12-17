/// Halo's shared motion tokens: how long a move takes and how it eases.
library;

import "package:flutter/animation.dart";

/// The durations and curves every Halo move draws from, so screens built at
/// different times keep one rhythm.
abstract final class PregoMotion() {
  /// A small change in place, such as a label swap or a press.
  static const quick = Duration(milliseconds: 200);

  /// A move between two resting places.
  static const standard = Duration(milliseconds: 360);

  /// An entrance, or a change of phase.
  static const gentle = Duration(milliseconds: 600);

  /// A large, calm change that the eye should follow.
  static const slow = Duration(milliseconds: 900);

  /// Entrances: a fast start and a long, soft landing.
  static const emphasizedCurve = Cubic(0.05, 0.7, 0.1, 1);

  /// Moves between two resting places.
  static const standardCurve = Cubic(0.2, 0, 0, 1);

  /// Exits: leave quickly and don't linger.
  static const exitCurve = Cubic(0.3, 0, 0.8, 0.15);
}
