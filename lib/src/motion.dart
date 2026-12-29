import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/foundation.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show Springs;

import 'models.dart';

/// How a toast enters and leaves the screen.
enum ToastEntrance {
  /// Arrives as a small shape holding only the icon, then springs open.
  seed,

  /// Slides in from the nearest edge at full size.
  slide,

  /// Grows into place.
  scale,

  /// Fades in without moving.
  fade,
}

/// The one-shot flourish a toast's badge plays when it arrives.
enum ToastArrival {
  /// No flourish.
  none,

  /// Swells past its size and settles.
  pop,

  /// Shakes from side to side.
  shake,

  /// Rocks like a bell.
  rock,

  /// Beats twice.
  pulse,
}

/// How toasts move: springs, entrance, flourishes and morphing.
///
/// Start from [expressive], [standard] or [none] and adjust with [copyWith]:
///
/// ```dart
/// ToasterThemeData(motion: ToastMotion.expressive.copyWith(neighborPull: 0));
/// ```
///
/// When the platform asks for reduced motion, toasts fade regardless of what is
/// set here.
@immutable
class const ToastMotion({
  /// Drives stack movement, expansion and the surface opening.
  final SpringDescription spatialSpring = Springs.expressiveDefaultSpatial,

  /// Drives small or quick movement: arrival, badge morphs and swipe returns.
  final SpringDescription fastSpatialSpring = Springs.expressiveFastSpatial,

  /// Drives colour and opacity, which should never overshoot.
  final SpringDescription effectsSpring = Springs.expressiveSlowEffects,

  /// How toasts enter and leave.
  final ToastEntrance entrance = ToastEntrance.seed,

  /// Overrides the arrival flourish of individual toast types.
  final Map<ToastType, ToastArrival> arrivals = const {},

  /// Whether badges morph between shapes.
  final bool morphShapes = true,

  /// Whether a wave of the badge's colour crosses the surface on arrival.
  final bool bloom = true,

  /// Whether neighbouring toasts share small inner corners when expanded.
  final bool connectCorners = true,

  /// Whether buttons change shape while pressed.
  final bool morphOnPress = true,

  /// How far neighbours follow a toast being swiped sideways, from 0 to 1.
  final double neighborPull = 0.22,

  /// How bouncy spatial springs are.
  ///
  /// 1 uses the springs as given, 0 removes all bounce, and values above 1
  /// exaggerate it.
  final double overshoot = 1,

  /// Whether toasts move at all. When false they only fade.
  final bool enabled = true,
}) with Diagnosticable {
  this
    : assert(neighborPull >= 0 && neighborPull <= 1),
      assert(overshoot >= 0 && overshoot <= 2);

  /// Bouncy and playful. The default.
  static const ToastMotion expressive = ToastMotion();

  /// Quicker to settle, with barely any bounce.
  static const ToastMotion standard = ToastMotion(
    spatialSpring: Springs.standardDefaultSpatial,
    fastSpatialSpring: Springs.standardFastSpatial,
    effectsSpring: Springs.standardSlowEffects,
    entrance: ToastEntrance.slide,
    arrivals: {
      ToastType.success: ToastArrival.none,
      ToastType.info: ToastArrival.none,
      ToastType.warning: ToastArrival.none,
      ToastType.error: ToastArrival.none,
    },
    bloom: false,
    neighborPull: 0.1,
  );

  /// Fades only.
  static const ToastMotion none = ToastMotion(
    entrance: ToastEntrance.fade,
    morphShapes: false,
    bloom: false,
    morphOnPress: false,
    neighborPull: 0,
    enabled: false,
  );

  /// The flourish used for [type].
  ToastArrival arrivalFor(ToastType type) => !enabled
      ? .none
      : arrivals[type] ??
            switch (type) {
              .success => .pop,
              .info => .pulse,
              .warning => .rock,
              .error => .shake,
              .normal || .loading => .none,
            };

  /// [spatialSpring] with [overshoot] applied.
  SpringDescription get spatial => _withOvershoot(spatialSpring);

  /// [fastSpatialSpring] with [overshoot] applied.
  SpringDescription get fastSpatial => _withOvershoot(fastSpatialSpring);

  SpringDescription _withOvershoot(SpringDescription spring) {
    if (overshoot == 1) return spring;
    final critical = 2 * math.sqrt(spring.mass * spring.stiffness);
    final damping = lerpDouble(critical, spring.damping, overshoot)!;
    return SpringDescription(
      mass: spring.mass,
      stiffness: spring.stiffness,
      // A spring without damping would never settle.
      damping: math.max(damping, critical * 0.2),
    );
  }

  /// Returns a copy with the given fields replaced.
  ToastMotion copyWith({
    SpringDescription? spatialSpring,
    SpringDescription? fastSpatialSpring,
    SpringDescription? effectsSpring,
    ToastEntrance? entrance,
    Map<ToastType, ToastArrival>? arrivals,
    bool? morphShapes,
    bool? bloom,
    bool? connectCorners,
    bool? morphOnPress,
    double? neighborPull,
    double? overshoot,
    bool? enabled,
  }) => ToastMotion(
    spatialSpring: spatialSpring ?? this.spatialSpring,
    fastSpatialSpring: fastSpatialSpring ?? this.fastSpatialSpring,
    effectsSpring: effectsSpring ?? this.effectsSpring,
    entrance: entrance ?? this.entrance,
    arrivals: arrivals ?? this.arrivals,
    morphShapes: morphShapes ?? this.morphShapes,
    bloom: bloom ?? this.bloom,
    connectCorners: connectCorners ?? this.connectCorners,
    morphOnPress: morphOnPress ?? this.morphOnPress,
    neighborPull: neighborPull ?? this.neighborPull,
    overshoot: overshoot ?? this.overshoot,
    enabled: enabled ?? this.enabled,
  );

  static (double, double, double) _parts(SpringDescription s) =>
      (s.mass, s.stiffness, s.damping);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ToastMotion &&
          _parts(other.spatialSpring) == _parts(spatialSpring) &&
          _parts(other.fastSpatialSpring) == _parts(fastSpatialSpring) &&
          _parts(other.effectsSpring) == _parts(effectsSpring) &&
          other.entrance == entrance &&
          mapEquals(other.arrivals, arrivals) &&
          other.morphShapes == morphShapes &&
          other.bloom == bloom &&
          other.connectCorners == connectCorners &&
          other.morphOnPress == morphOnPress &&
          other.neighborPull == neighborPull &&
          other.overshoot == overshoot &&
          other.enabled == enabled;

  @override
  int get hashCode => Object.hash(
    _parts(spatialSpring),
    _parts(fastSpatialSpring),
    _parts(effectsSpring),
    entrance,
    Object.hashAllUnordered(
      arrivals.entries.map((e) => Object.hash(e.key, e.value)),
    ),
    morphShapes,
    bloom,
    connectCorners,
    morphOnPress,
    neighborPull,
    overshoot,
    enabled,
  );

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(EnumProperty('entrance', entrance))
      ..add(DoubleProperty('neighborPull', neighborPull))
      ..add(DoubleProperty('overshoot', overshoot))
      ..add(FlagProperty('enabled', value: enabled, ifFalse: 'fades only'));
  }
}

/// Spring helpers for unbounded [AnimationController]s.
extension SpringAnimationController on AnimationController {
  /// Springs to [target], keeping the current velocity unless one is given.
  TickerFuture springTo(
    double target,
    SpringDescription spring, {
    double? velocity,
    double tolerance = 0.001,
  }) => animateWith(
    SpringSimulation(
      spring,
      value,
      target,
      velocity ?? this.velocity,
      snapToEnd: true,
      tolerance: Tolerance(distance: tolerance, velocity: tolerance * 10),
    ),
  );
}

/// A [Curve] that follows a spring over [seconds].
class const SpringCurve(
  final SpringDescription spring, {
  final double seconds = 0.5,
}) extends Curve {
  @override
  double transformInternal(double t) =>
      SpringSimulation(spring, 0, 1, 0).x(t * seconds);
}
