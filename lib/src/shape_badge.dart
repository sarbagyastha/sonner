import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import 'effects.dart';
import 'models.dart';
import 'motion.dart';

/// A filled Material shape that springs from one shape to the next.
class const MorphingShape({
  super.key,

  /// The shapes to pass through. It rests on the last.
  required final List<RoundedPolygon> shapes,
  required final Color color,
  required final ToastMotion motion,

  /// Whether morphing may begin; until then the first shape is shown.
  final bool started = true,
  final Widget? child,
}) extends StatefulWidget {
  @override
  State<MorphingShape> createState() => _MorphingShapeState();
}

class _MorphingShapeState extends State<MorphingShape>
    with TickerProviderStateMixin {
  late final _morph = AnimationController.unbounded(vsync: this, value: 1);
  late final _color = AnimationController(vsync: this, value: 1);
  late RoundedPolygon _from = widget.shapes.first;
  late RoundedPolygon _to = widget.shapes.first;
  late Color _fromColor = widget.color;
  final List<RoundedPolygon> _queue = [];

  bool get _moves => widget.motion.enabled && widget.motion.morphShapes;

  @override
  void initState() {
    super.initState();
    if (!_moves) {
      _from = _to = widget.shapes.last;
    } else {
      _queue.addAll(widget.shapes.skip(1));
    }
    _morph.addListener(_onMorph);
    if (widget.started) _next();
  }

  @override
  void didUpdateWidget(MorphingShape oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!listEquals(oldWidget.shapes, widget.shapes)) {
      _queue.clear();
      if (_moves) {
        // Skips targets that are already out of date.
        if (widget.shapes.last != _to) _queue.add(widget.shapes.last);
      } else {
        _morph.stop();
        setState(() => _from = _to = widget.shapes.last);
      }
    }
    if (oldWidget.color != widget.color) {
      _fromColor = Color.lerp(_fromColor, oldWidget.color, _color.value)!;
      _color.value = 0;
      _color.animateTo(
        1,
        duration: const Duration(milliseconds: 250),
        curve: Easing.standard,
      );
    }
    if (widget.started && !_morph.isAnimating) _next();
  }

  void _onMorph() {
    // A half-finished morph can't be redirected smoothly, so each one reaches
    // its shape before the next begins.
    if (_queue.isNotEmpty && _morph.value >= 1) _next();
  }

  void _next() {
    if (_queue.isEmpty) return;
    setState(() {
      _from = _to;
      _to = _queue.removeAt(0);
    });
    _morph
      ..value = 0
      ..springTo(1, widget.motion.fastSpatial, velocity: 0, tolerance: 0.004);
  }

  @override
  void dispose() {
    _morph.dispose();
    _color.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _ShapePainter(
      from: MaterialShapeBorder(shape: _from),
      to: MaterialShapeBorder(shape: _to),
      morph: _morph,
      fromColor: _fromColor,
      toColor: widget.color,
      color: _color,
    ),
    child: widget.child,
  );
}

class _ShapePainter({
  required final ShapeBorder from,
  required final ShapeBorder to,
  required final Animation<double> morph,
  required final Color fromColor,
  required final Color toColor,
  required final Animation<double> color,
}) extends CustomPainter {
  this : super(repaint: Listenable.merge([morph, color]));

  @override
  void paint(Canvas canvas, Size size) {
    final t = morph.value;
    final shape = from == to || t == 1 ? to : ShapeBorder.lerp(from, to, t)!;
    canvas.drawPath(
      shape.getOuterPath(Offset.zero & size),
      Paint()..color = Color.lerp(fromColor, toColor, color.value)!,
    );
  }

  @override
  bool shouldRepaint(_ShapePainter old) =>
      old.from != from ||
      old.to != to ||
      old.toColor != toColor ||
      old.fromColor != fromColor;
}

/// The shape at the start of a toast, holding its icon or loader.
class const ShapeBadge({
  super.key,
  required final ToastData data,
  required final ToastStyle style,
  required final ToastMotion motion,
  required final Widget icon,

  /// Whether the toast has arrived, so flourishes may play.
  required final bool arrived,

  /// Remaining time from 1 to 0, drawn as a ring, or null for no ring.
  final Animation<double>? countdown,
}) extends StatefulWidget {
  @override
  State<ShapeBadge> createState() => _ShapeBadgeState();
}

class _ShapeBadgeState extends State<ShapeBadge> with TickerProviderStateMixin {
  late final _loader = AnimationController.unbounded(
    vsync: this,
    value: _loading ? 1 : 0,
  );
  late final _flourish = AnimationController(
    vsync: this,
    value: 1,
    duration: const Duration(milliseconds: 650),
  );
  late bool _showLoader = _loading;

  bool get _loading => widget.data.type == .loading;

  @override
  void initState() {
    super.initState();
    if (widget.arrived && !_loading) _flourish.forward(from: 0);
  }

  @override
  void didUpdateWidget(ShapeBadge oldWidget) {
    super.didUpdateWidget(oldWidget);
    final wasLoading = oldWidget.data.type == .loading;
    if (wasLoading != _loading) {
      _showLoader = true;
      final target = _loading ? 1.0 : 0.0;
      if (widget.motion.enabled) {
        _loader.springTo(target, widget.motion.fastSpatial).whenComplete(() {
          if (mounted && !_loading) setState(() => _showLoader = false);
        });
      } else {
        _loader.value = target;
        _showLoader = _loading;
      }
    }
    final arrives = widget.arrived && !oldWidget.arrived;
    final changes = widget.data.type != oldWidget.data.type;
    if (widget.arrived && !_loading && (arrives || changes)) {
      _flourish.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _loader.dispose();
    _flourish.dispose();
    super.dispose();
  }

  Effect _flourishEffect(RenderBox _) {
    final t = _flourish.value;
    if (t >= 1) return noEffect;
    final fade = (1 - t) * (1 - t);
    return switch (widget.motion.arrivalFor(widget.data.type)) {
      .none => noEffect,
      .pop => (
        opacity: 1,
        offset: .zero,
        scale: 1 + 0.55 * math.sin(math.pi * t) * fade,
        turn: -1.1 * math.sin(math.pi * t) * fade,
      ),
      .shake => (
        opacity: 1,
        offset: Offset(7 * math.sin(6 * math.pi * t) * fade, 0),
        scale: 1,
        turn: 0,
      ),
      .rock => (
        opacity: 1,
        offset: .zero,
        scale: 1,
        turn: 0.5 * math.sin(5 * math.pi * t) * fade,
      ),
      .pulse => (
        opacity: 1,
        offset: .zero,
        scale: 1 + 0.2 * math.sin(2 * math.pi * t).abs() * (1 - t),
        turn: 0,
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final ToastStyle(:badgeColor, :badgeForegroundColor, :badgeSize) =
        widget.style;
    final size = badgeSize!;
    final shapes = widget.style.badgeShapes!;
    final data = widget.data;

    return RepaintBoundary(
      child: SizedBox.square(
        dimension: size,
        child: Stack(
          clipBehavior: .none,
          alignment: .center,
          fit: .expand,
          children: [
            if (widget.countdown case final countdown?)
              CustomPaint(painter: _RingPainter(countdown, badgeColor!)),
            if (_showLoader)
              PaintEffect(
                listenable: _loader,
                effect: (_) => (
                  opacity: _loader.value.clamp(0, 1),
                  offset: .zero,
                  scale: math.max(0, _loader.value),
                  turn: 0,
                ),
                child: _Loader(
                  progress: data.progress,
                  color: badgeColor!,
                  polygons: _loading && shapes.length > 1 ? shapes : null,
                  size: size,
                ),
              ),
            if (!_loading)
              PaintEffect(
                listenable: _loader,
                effect: (_) => (
                  opacity: 1,
                  offset: .zero,
                  scale: math.max(0, 1 - _loader.value),
                  turn: 0,
                ),
                child: PaintEffect(
                  listenable: _flourish,
                  effect: _flourishEffect,
                  child: MorphingShape(
                    shapes: shapes.isEmpty ? [MaterialShapes.circle] : shapes,
                    color: badgeColor!,
                    motion: widget.motion,
                    started: widget.arrived,
                    child: Center(
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 220),
                        transitionBuilder: (child, animation) =>
                            ScaleTransition(scale: animation, child: child),
                        child: KeyedSubtree(
                          key: ValueKey((data.type, widget.icon)),
                          child: IconTheme.merge(
                            data: IconThemeData(
                              color: badgeForegroundColor,
                              size: size * 0.55,
                            ),
                            child: widget.icon,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            if (data.count > 1)
              PositionedDirectional(
                top: -6,
                end: -8,
                child: _CountChip(
                  count: data.count,
                  background: widget.style.foregroundColor!,
                  foreground: widget.style.backgroundColor!,
                  motion: widget.motion,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class const _Loader({
  required final ValueListenable<double>? progress,
  required final Color color,
  required final List<RoundedPolygon>? polygons,
  required final double size,
}) extends StatelessWidget {
  Widget _indicator(double? value) => LoadingIndicator(
    value: value?.clamp(0, 1),
    color: color,
    polygons: polygons,
    constraints: .tight(Size.square(size * 1.1)),
  );

  @override
  Widget build(BuildContext context) => OverflowBox(
    maxWidth: size * 1.1,
    maxHeight: size * 1.1,
    child: switch (progress) {
      null => _indicator(null),
      final progress => ValueListenableBuilder(
        valueListenable: progress,
        builder: (context, value, _) => _indicator(value),
      ),
    },
  );
}

/// Counts repeats, changing shape each time.
class const _CountChip({
  required final int count,
  required final Color background,
  required final Color foreground,
  required final ToastMotion motion,
}) extends StatelessWidget {
  static final List<RoundedPolygon> _shapes = [
    MaterialShapes.circle,
    MaterialShapes.cookie6Sided,
    MaterialShapes.sunny,
    MaterialShapes.cookie7Sided,
  ];

  @override
  Widget build(BuildContext context) {
    final chip = SizedBox.square(
      dimension: 22,
      child: MorphingShape(
        shapes: [
          _shapes[(count - 1) % _shapes.length],
          _shapes[count % _shapes.length],
        ],
        color: background,
        motion: motion,
        child: Center(
          child: Text(
            count > 99 ? '99+' : '×$count',
            textScaler: .noScaling,
            style: TextStyle(
              color: foreground,
              fontSize: count > 9 ? 8 : 10,
              fontWeight: .w800,
              height: 1,
            ),
          ),
        ),
      ),
    );
    if (!motion.enabled) return chip;
    return TweenAnimationBuilder(
      // A new key per count makes every repeat bounce.
      key: ValueKey(count),
      tween: Tween(begin: 0.6, end: 1.0),
      duration: const Duration(milliseconds: 500),
      curve: SpringCurve(motion.fastSpatial),
      builder: (context, scale, child) =>
          Transform.scale(scale: scale, child: child),
      child: chip,
    );
  }
}

class _RingPainter(final Animation<double> remaining, final Color color)
    extends CustomPainter {
  this : super(repaint: remaining);

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).inflate(3.5);
    final paint = Paint()
      ..style = .stroke
      ..strokeWidth = 2.5
      ..strokeCap = .round;
    canvas
      ..drawOval(rect, paint..color = color.withValues(alpha: 0.2))
      ..drawArc(
        rect,
        -math.pi / 2,
        2 * math.pi * remaining.value,
        false,
        paint..color = color,
      );
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.color != color || old.remaining != remaining;
}
