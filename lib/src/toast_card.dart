import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

import 'buttons.dart';
import 'effects.dart';
import 'models.dart';
import 'motion.dart';
import 'shape_badge.dart';
import 'theme.dart';
import 'toast_stack.dart';

/// Replaces part of a toast. [child] is what would be shown by default.
typedef ToastPartBuilder = Widget Function(
  BuildContext context,
  ToastData data,
  Widget child,
);

/// The gestures and buttons a card reports to its group.
abstract interface class ToastCardDelegate {
  /// Closes the toast.
  void close(ToastEntry entry, ToastClosedReason reason);

  /// Follows a swipe.
  void dragStart(ToastEntry entry);

  /// Follows a swipe. [delta] is the total movement so far.
  void dragUpdate(ToastEntry entry, Offset delta);

  /// Ends a swipe.
  void dragEnd(ToastEntry entry, Offset velocity);

  /// Controls the toast from custom content.
  ToastHandle handleFor(ToastEntry entry);
}

/// One toast: its surface, content and gestures.
class const ToastCard({
  super.key,
  required final ToastEntry entry,

  /// Passed separately from [entry], which is mutable, so changes are noticed.
  required final ToastData data,
  required final ResolvedToast resolved,
  required final ToastMotion motion,
  required final ToastCardDelegate delegate,
  required final Widget icon,
  required final String closeLabel,
  required final String loadingLabel,
  required final bool swipeable,
  required final bool liveRegion,
  final ToastPartBuilder? badgeBuilder,
  final ToastPartBuilder? contentBuilder,
}) extends StatelessWidget {
  bool get _hasSurface => data.builder == null || data.surface;

  @override
  Widget build(BuildContext context) {
    final style = resolved.style;
    Widget content = data.builder == null
        // Only scrolls if the toast is taller than the screen.
        ? SingleChildScrollView(primary: false, child: _StandardContent(this))
        : _CustomContent(
            builder: data.builder!,
            handle: delegate.handleFor(entry),
          );
    if (data.builder != null && data.surface) {
      content = _Reveal(
        entry: entry,
        child: Padding(padding: style.padding!, child: content),
      );
    }
    content = _SurfaceClip(
      entry: entry,
      enabled: _hasSurface,
      child: PaintEffect(
        listenable: entry.surface,
        effect: (_) => (
          opacity: entry.surface.value.content,
          offset: .zero,
          scale: 1,
          turn: 0,
        ),
        child: Material(type: .transparency, child: content),
      ),
    );
    if (_hasSurface) {
      content = _Surface(entry: entry, style: style, child: content);
    }
    if (swipeable) {
      content = _SwipeDetector(
        entry: entry,
        delegate: delegate,
        child: content,
      );
    }
    return RepaintBoundary(
      child: Semantics(
        container: true,
        explicitChildNodes: true,
        liveRegion: liveRegion,
        label: switch (data) {
          ToastData(builder: != null, :final title) when title.isNotEmpty =>
            title,
          ToastData(type: .loading) => loadingLabel,
          _ => null,
        },
        onDismiss: swipeable ? () => delegate.close(entry, .swipe) : null,
        child: content,
      ),
    );
  }
}

class const _CustomContent({
  required final ToastWidgetBuilder builder,
  required final ToastHandle handle,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => builder(context, handle);
}

/// Fades content in once the seed has opened far enough to hold it.
class const _Reveal({
  required final ToastEntry entry,
  required final Widget child,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => PaintEffect(
    listenable: entry.open,
    effect: (_) {
      final open = entry.open.value;
      if (open >= 1) return noEffect;
      final shown = ((open - 0.45) / 0.45).clamp(0.0, 1.0);
      return (
        opacity: shown,
        offset: Offset(0, 6 * (1 - shown)),
        scale: 1,
        turn: 0,
      );
    },
    child: child,
  );
}

class const _StandardContent(final ToastCard card) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final ToastCard(:entry, :data, :resolved, :motion, :delegate) = card;
    final style = resolved.style;
    final options = resolved.options;
    final textTheme = Theme.of(context).textTheme;
    final titleStyle =
        (textTheme.titleSmallEmphasized ??
                textTheme.titleSmall?.copyWith(fontWeight: .w600) ??
                const TextStyle())
            .copyWith(color: style.foregroundColor)
            .merge(style.titleTextStyle);
    final descriptionStyle = (textTheme.bodySmall ?? const TextStyle())
        .copyWith(color: style.descriptionColor)
        .merge(style.descriptionTextStyle);
    final fade = motion.enabled
        ? const Duration(milliseconds: 200)
        : Duration.zero;

    Widget badge = ValueListenableBuilder(
      valueListenable: entry.arrived,
      builder: (context, arrived, _) => ShapeBadge(
        data: data,
        style: style,
        motion: motion,
        icon: card.icon,
        arrived: arrived,
        countdown:
            (options.showCountdown ?? false) &&
                !(options.persist ?? false) &&
                data.type != .loading
            ? entry.countdown
            : null,
      ),
    );
    if (card.badgeBuilder case final builder?) {
      badge = builder(context, data, badge);
    }

    final description = switch (data) {
      ToastData(descriptionWidget: final widget?) => widget,
      ToastData(description: final text?) => Text(text),
      _ => null,
    };
    Widget text = Column(
      crossAxisAlignment: .stretch,
      mainAxisSize: .min,
      children: [
        AnimatedDefaultTextStyle(
          style: titleStyle,
          duration: fade,
          child: data.titleWidget ?? Text(data.title),
        ),
        if (description != null)
          Padding(
            padding: const .only(top: 2),
            child: AnimatedDefaultTextStyle(
              style: descriptionStyle,
              duration: fade,
              child: description,
            ),
          ),
      ],
    );
    if (card.contentBuilder case final builder?) {
      text = builder(context, data, text);
    }

    Widget button(ToastAction action, {required bool primary}) => ToastButton(
      action: action,
      primary: primary,
      style: style,
      colored: resolved.colored,
      morph: motion.enabled && motion.morphOnPress,
      onPressed: () {
        action.onPressed();
        if (action.dismissOnPressed) {
          delegate.close(entry, primary ? .action : .cancel);
        }
      },
    );
    final buttons = [
      if (data.cancel case final cancel? when resolved.dismissible)
        button(cancel, primary: false),
      if (data.action case final action?) button(action, primary: true),
    ];
    final largeText = MediaQuery.textScalerOf(context).scale(14) > 14 * 1.3;
    final longLabel = [
      data.cancel,
      data.action,
    ].nonNulls.any((action) => action.label.length > 12);
    final inline = buttons.length == 1 && !largeText && !longLabel;
    final showClose =
        (options.showCloseIcon ?? false) &&
        resolved.dismissible &&
        data.type != .loading;

    final isRtl = Directionality.of(context) == .rtl;

    return Padding(
      padding: style.padding!,
      child: Column(
        mainAxisSize: .min,
        crossAxisAlignment: .stretch,
        children: [
          PaintEffect(
            listenable: entry.open,
            effect: (row) => _towardsCenter(row, isRtl: isRtl),
            child: Row(
              children: [
                badge,
                const SizedBox(width: 12),
                Expanded(
                  child: _Reveal(
                    entry: entry,
                    child: Row(
                      children: [
                        Expanded(child: text),
                        if (data.trailing case final trailing?)
                          Padding(
                            padding: const .directional(start: 8),
                            child: trailing,
                          ),
                        if (inline)
                          Padding(
                            padding: const .directional(start: 8),
                            child: buttons.single,
                          ),
                        if (showClose)
                          Padding(
                            padding: const .directional(start: 4),
                            child: ToastCloseButton(
                              label: card.closeLabel,
                              style: style,
                              morph: motion.enabled && motion.morphOnPress,
                              onPressed: () =>
                                  delegate.close(entry, .closeButton),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (data.content case final content?)
            _Reveal(
              entry: entry,
              child: Padding(padding: const .only(top: 8), child: content),
            ),
          if (buttons.isNotEmpty && !inline)
            _Reveal(
              entry: entry,
              child: Padding(
                padding: const .only(top: 6),
                child: OverflowBar(
                  alignment: .end,
                  overflowAlignment: .end,
                  spacing: 8,
                  overflowSpacing: 4,
                  children: buttons,
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// Keeps the badge in the middle of the seed, and the text beside it, while
  /// the surface opens.
  Effect _towardsCenter(RenderBox box, {required bool isRtl}) {
    final open = card.entry.open.value;
    if (open >= 1) return noEffect;
    RenderObject? root = box.parent;
    while (root != null && root is! _RenderSurfaceClip) {
      root = root.parent;
    }
    if (root is! _RenderSurfaceClip) return noEffect;
    final inset = card.resolved.style.badgeSize! / 2;
    final center = MatrixUtils.transformPoint(
      box.getTransformTo(root),
      Offset(isRtl ? box.size.width - inset : inset, box.size.height / 2),
    );
    return (
      opacity: 1,
      offset: (root.size.center(.zero) - center) * (1 - open.clamp(0.0, 1.0)),
      scale: 1,
      turn: 0,
    );
  }
}

/// Clips content to the surface, but only while it could stick out.
class const _SurfaceClip({
  required final ToastEntry entry,
  required final bool enabled,
  required super.child,
}) extends SingleChildRenderObjectWidget {
  @override
  _RenderSurfaceClip createRenderObject(BuildContext context) =>
      _RenderSurfaceClip(entry, enabled);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderSurfaceClip renderObject,
  ) => renderObject.enabled = enabled;
}

class _RenderSurfaceClip(final ToastEntry entry, var bool _enabled)
    extends RenderProxyBox {
  set enabled(bool value) {
    if (value == _enabled) return;
    _enabled = value;
    markNeedsPaint();
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    entry.surface.addListener(markNeedsPaint);
  }

  @override
  void detach() {
    entry.surface.removeListener(markNeedsPaint);
    super.detach();
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final spec = entry.surface.value;
    if (!_enabled || !spec.clip) return super.paint(context, offset);
    context.pushClipRRect(
      needsCompositing,
      offset,
      spec.rect,
      surfaceRRect(spec),
      super.paint,
    );
  }
}

/// The outline of a surface.
RRect surfaceRRect(ToastSurfaceSpec spec) => RRect.fromRectAndCorners(
  spec.rect,
  topLeft: .circular(spec.top),
  topRight: .circular(spec.top),
  bottomLeft: .circular(spec.bottom),
  bottomRight: .circular(spec.bottom),
);

/// Paints the toast's background, easing between colours.
class const _Surface({
  required final ToastEntry entry,
  required final ToastStyle style,
  required final Widget child,
}) extends ImplicitlyAnimatedWidget {
  this
    : super(
        duration: const Duration(milliseconds: 250),
        curve: Easing.standard,
      );

  @override
  ImplicitlyAnimatedWidgetState<_Surface> createState() => _SurfaceState();
}

class _SurfaceState extends ImplicitlyAnimatedWidgetState<_Surface> {
  ColorTween? _background;

  @override
  void forEachTween(TweenVisitor<dynamic> visitor) {
    _background = visitor(
      _background,
      widget.style.backgroundColor,
      (value) => ColorTween(begin: value as Color),
    ) as ColorTween?;
  }

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _SurfacePainter(
      entry: widget.entry,
      background: _background!.animate(animation),
      style: widget.style,
      configuration: createLocalImageConfiguration(context),
    ),
    child: widget.child,
  );
}

class _SurfacePainter({
  required final ToastEntry entry,
  required final Animation<Color?> background,
  required final ToastStyle style,
  required final ImageConfiguration configuration,
}) extends CustomPainter {
  this : super(repaint: Listenable.merge([entry.surface, background]));

  @override
  void paint(Canvas canvas, Size size) {
    final spec = entry.surface.value;
    if (spec.rect.isEmpty) return;
    final outline = surfaceRRect(spec);
    final color = background.value!;
    final elevation = style.elevation!;
    if (elevation > 0) {
      canvas.drawShadow(
        Path()..addRRect(outline),
        style.shadowColor!,
        elevation,
        color.a < 1,
      );
    }
    canvas.drawRRect(outline, Paint()..color = color);
    if (style.decoration case final decoration?) {
      canvas
        ..save()
        ..clipRRect(outline);
      final painter = decoration.createBoxPainter();
      painter.paint(
        canvas,
        spec.rect.topLeft,
        configuration.copyWith(size: spec.rect.size),
      );
      painter.dispose();
      canvas.restore();
    }
    if (style.side case final side? when side.style != .none) {
      canvas.drawRRect(outline.deflate(side.width / 2), side.toPaint());
    }
  }

  @override
  bool shouldRepaint(_SurfacePainter old) =>
      old.style != style || old.entry != entry;
}

class const _SwipeDetector({
  required final ToastEntry entry,
  required final ToastCardDelegate delegate,
  required final Widget child,
}) extends StatefulWidget {
  @override
  State<_SwipeDetector> createState() => _SwipeDetectorState();
}

class _SwipeDetectorState extends State<_SwipeDetector> {
  var _delta = Offset.zero;

  @override
  Widget build(BuildContext context) => RawGestureDetector(
    excludeFromSemantics: true,
    gestures: {
      PanGestureRecognizer:
          GestureRecognizerFactoryWithHandlers<PanGestureRecognizer>(
            () => PanGestureRecognizer(debugOwner: this),
            (recognizer) => recognizer
              // Pans need twice the touch slop. Halving it keeps small flicks.
              ..gestureSettings = const DeviceGestureSettings(
                touchSlop: kTouchSlop / 2,
              )
              ..onStart = (_) {
                _delta = .zero;
                widget.delegate.dragStart(widget.entry);
              }
              ..onUpdate = (details) {
                _delta += details.delta;
                widget.delegate.dragUpdate(widget.entry, _delta);
              }
              ..onEnd = (details) {
                widget.delegate.dragEnd(
                  widget.entry,
                  details.velocity.pixelsPerSecond,
                );
              }
              ..onCancel = () {
                if (widget.entry.dragging) {
                  widget.delegate.dragEnd(widget.entry, .zero);
                }
              },
          ),
    },
    child: widget.child,
  );
}

/// Resists being dragged the wrong way, more the further it goes.
double dampen(double distance) => distance / (1.5 + distance.abs() / 20);

/// The larger axis of [delta], as a direction and a signed distance.
({Axis axis, double distance, AxisDirection direction}) dominant(
  Offset delta, [
  Axis? locked,
]) {
  final axis =
      locked ?? (delta.dx.abs() >= delta.dy.abs() ? .horizontal : .vertical);
  final distance = axis == .horizontal ? delta.dx : delta.dy;
  return (
    axis: axis,
    distance: distance,
    direction: switch (axis) {
      .horizontal => distance < 0 ? .left : .right,
      .vertical => distance < 0 ? .up : .down,
    },
  );
}
