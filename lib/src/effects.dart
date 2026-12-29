import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// A visual change applied while painting.
typedef Effect = ({double opacity, Offset offset, double scale, double turn});

/// Leaves a widget as it is.
const Effect noEffect = (opacity: 1, offset: .zero, scale: 1, turn: 0);

/// Paints its child with an [Effect] that follows [listenable].
///
/// Only paints again when the listenable changes; it never rebuilds or lays out.
class const PaintEffect({
  super.key,

  /// Triggers a repaint.
  required final Listenable listenable,

  /// Computes the effect, given the box being painted.
  required final Effect Function(RenderBox box) effect,
  super.child,
}) extends SingleChildRenderObjectWidget {
  @override
  RenderPaintEffect createRenderObject(BuildContext context) =>
      RenderPaintEffect(listenable, effect);

  @override
  void updateRenderObject(
    BuildContext context,
    RenderPaintEffect renderObject,
  ) {
    renderObject
      ..listenable = listenable
      ..effect = effect;
  }
}

/// The render object of [PaintEffect].
class RenderPaintEffect(
  var Listenable _listenable,
  var Effect Function(RenderBox box) _effect,
) extends RenderProxyBox {
  var _resting = false;

  void _onChange() {
    markNeedsPaint();
    if (!hasSize) return;
    final resting = _effect(this) == noEffect;
    if (resting == _resting) return;
    _resting = resting;
    // What was out of place may have been left out for assistive technology.
    markNeedsSemanticsUpdate();
  }

  set listenable(Listenable value) {
    if (identical(value, _listenable)) return;
    if (attached) _listenable.removeListener(_onChange);
    _listenable = value;
    if (attached) _listenable.addListener(_onChange);
    markNeedsPaint();
  }

  set effect(Effect Function(RenderBox box) value) {
    if (value == _effect) return;
    _effect = value;
    markNeedsPaint();
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _listenable.addListener(_onChange);
  }

  @override
  void detach() {
    _listenable.removeListener(_onChange);
    super.detach();
  }

  @override
  bool get alwaysNeedsCompositing => child != null;

  Matrix4 _matrix(Effect effect) {
    final center = size.center(.zero);
    return Matrix4.translationValues(
        center.dx + effect.offset.dx,
        center.dy + effect.offset.dy,
        0,
      )
      ..rotateZ(effect.turn)
      ..scaleByDouble(effect.scale, effect.scale, 1, 1)
      ..translateByDouble(-center.dx, -center.dy, 0, 1);
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    if (child == null) return;
    final effect = _effect(this);
    if (effect.opacity <= 0 || effect.scale <= 0) return;
    void paintMoved(PaintingContext context, Offset offset) {
      if (effect.scale == 1 && effect.turn == 0) {
        super.paint(context, offset + effect.offset);
      } else {
        context.pushTransform(
          needsCompositing,
          offset,
          _matrix(effect),
          super.paint,
        );
      }
    }

    if (effect.opacity >= 1) {
      paintMoved(context, offset);
    } else {
      context.pushOpacity(
        offset,
        (effect.opacity * 255).round().clamp(0, 255),
        paintMoved,
      );
    }
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    final effect = _effect(this);
    // Things that can't be seen can't be pressed.
    if (effect.opacity < 0.1 || effect.scale <= 0) return false;
    return result.addWithPaintTransform(
      transform: _matrix(effect),
      position: position,
      hitTest: (result, position) =>
          super.hitTestChildren(result, position: position),
    );
  }

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) {
    if (!hasSize) return;
    final effect = _effect(this);
    if (effect.scale <= 0) return transform.setZero();
    transform.multiply(_matrix(effect));
  }
}
