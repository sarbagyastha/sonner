import 'package:flutter/physics.dart';
import 'package:material_ui/material_ui.dart';

/// A Material shape that springs into the next one when [shape] changes.
class const MorphingShape({
  super.key,
  required final RoundedPolygon shape,
  required final Color color,
  final double? size,
  final Widget? child,
}) extends StatefulWidget {
  @override
  State<MorphingShape> createState() => _MorphingShapeState();
}

class _MorphingShapeState extends State<MorphingShape>
    with SingleTickerProviderStateMixin {
  late final _morph = AnimationController.unbounded(vsync: this, value: 1)
    ..addStatusListener(_onStatus);
  late RoundedPolygon _from = widget.shape;
  late RoundedPolygon _to = widget.shape;

  @override
  void didUpdateWidget(MorphingShape oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_morph.isAnimating) _next();
  }

  // A half-finished morph can't be redirected smoothly, so each one finishes
  // before the next begins.
  void _onStatus(AnimationStatus status) {
    if (status.isCompleted && mounted) setState(_next);
  }

  void _next() {
    if (widget.shape == _to) return;
    _from = _to;
    _to = widget.shape;
    if (MediaQuery.disableAnimationsOf(context)) {
      _morph.value = 1;
      return;
    }
    _morph
      ..value = 0
      ..animateWith(
        SpringSimulation(
          Springs.expressiveFastSpatial,
          0,
          1,
          0,
          tolerance: const Tolerance(distance: 0.01, velocity: 0.1),
          snapToEnd: true,
        ),
      );
  }

  @override
  void dispose() {
    _morph.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: widget.size,
    child: CustomPaint(
      painter: _ShapePainter(
        from: MaterialShapeBorder(shape: _from),
        to: MaterialShapeBorder(shape: _to),
        morph: _morph,
        color: widget.color,
      ),
      child: widget.child == null ? null : Center(child: widget.child),
    ),
  );
}

class _ShapePainter({
  required final ShapeBorder from,
  required final ShapeBorder to,
  required final Animation<double> morph,
  required final Color color,
}) extends CustomPainter {
  this : super(repaint: morph);

  @override
  void paint(Canvas canvas, Size size) {
    final shape = morph.value == 1
        ? to
        : ShapeBorder.lerp(from, to, morph.value)!;
    canvas.drawPath(
      shape.getOuterPath(Offset.zero & size),
      Paint()..color = color,
    );
  }

  @override
  bool shouldRepaint(_ShapePainter old) =>
      old.from != from || old.to != to || old.color != color;
}
