import 'dart:math' as math;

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

  /// Responds to a tap on a toast that has an `onTap`.
  ///
  /// Taps [byPointer] may spread out a collapsed stack instead.
  void tap(ToastEntry entry, {required bool byPointer});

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
        ? SingleChildScrollView(
            primary: false,
            child: _Tappable(
              entry: entry,
              onTap: data.onTap == null ? null : delegate.tap,
              color: style.foregroundColor!,
              child: _StandardContent(this),
            ),
          )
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
      content = _Surface(
        entry: entry,
        style: style,
        // Custom content has no badge for the light to come from.
        glow: data.builder == null ? style.glow! : 0,
        child: content,
      );
    }
    // Always there, so that a loading toast keeps its state when it finishes.
    content = _SwipeDetector(
      entry: entry,
      delegate: delegate,
      enabled: swipeable,
      child: content,
    );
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
        (options.showCloseIcon ?? false) && resolved.isClosable(data.type);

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

/// Makes the whole toast respond to taps, unless [onTap] is null.
class const _Tappable({
  required final ToastEntry entry,
  required final void Function(ToastEntry entry, {required bool byPointer})?
  onTap,

  /// Tints the surface while hovered, focused or pressed.
  required final Color color,
  required final Widget child,
}) extends StatefulWidget {
  @override
  State<_Tappable> createState() => _TappableState();
}

class _TappableState extends State<_Tappable> {
  // An update can add or remove the tap, which must not reset the content.
  final GlobalKey _content = GlobalKey();
  var _hovered = false;
  var _focused = false;
  var _pressed = false;

  @override
  void didUpdateWidget(_Tappable oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.onTap == null) _hovered = _focused = _pressed = false;
  }

  void _activate() => widget.onTap?.call(widget.entry, byPointer: false);

  @override
  Widget build(BuildContext context) {
    final child = KeyedSubtree(key: _content, child: widget.child);
    final onTap = widget.onTap;
    if (onTap == null) return child;
    // The text merges into this node. Buttons keep their own.
    return Semantics(
      container: true,
      button: true,
      onTap: _activate,
      child: FocusableActionDetector(
        mouseCursor: SystemMouseCursors.click,
        onShowHoverHighlight: (value) => setState(() => _hovered = value),
        onShowFocusHighlight: (value) => setState(() => _focused = value),
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) => _activate(),
          ),
          ButtonActivateIntent: CallbackAction<ButtonActivateIntent>(
            onInvoke: (_) => _activate(),
          ),
        },
        child: GestureDetector(
          behavior: .opaque,
          excludeFromSemantics: true,
          onTapDown: (_) => setState(() => _pressed = true),
          onTapCancel: () => setState(() => _pressed = false),
          onTap: () {
            setState(() => _pressed = false);
            onTap(widget.entry, byPointer: true);
          },
          child: CustomPaint(
            foregroundPainter: _HighlightPainter(
              entry: widget.entry,
              color: widget.color,
              opacity: _pressed || _focused
                  ? 0.1
                  : _hovered
                  ? 0.06
                  : 0,
              ring: _focused,
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

/// Tints a surface, following its outline as it changes shape.
class _HighlightPainter({
  required final ToastEntry entry,
  required final Color color,
  required final double opacity,

  /// Whether to outline the surface, to show keyboard focus.
  required final bool ring,
}) extends CustomPainter {
  this : super(repaint: entry.surface);

  @override
  void paint(Canvas canvas, Size size) {
    final spec = entry.surface.value;
    if (opacity == 0 || spec.rect.isEmpty) return;
    final outline = surfaceRRect(spec);
    canvas.drawRRect(
      outline,
      Paint()..color = color.withValues(alpha: opacity),
    );
    if (!ring) return;
    canvas.drawRRect(
      outline.deflate(1),
      Paint()
        ..style = .stroke
        ..strokeWidth = 2
        ..color = color,
    );
  }

  // Taps belong to the content, not the highlight.
  @override
  bool? hitTest(Offset position) => false;

  @override
  bool shouldRepaint(_HighlightPainter old) =>
      old.entry != entry ||
      old.color != color ||
      old.opacity != opacity ||
      old.ring != ring;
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
  required final double glow,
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
  ColorTween? _light;

  @override
  void forEachTween(TweenVisitor<dynamic> visitor) {
    _background = visitor(
      _background,
      widget.style.backgroundColor,
      (value) => ColorTween(begin: value as Color),
    ) as ColorTween?;
    _light = visitor(
      _light,
      glowColorOf(widget.style).withValues(alpha: widget.glow.clamp(0, 1)),
      (value) => ColorTween(begin: value as Color),
    ) as ColorTween?;
  }

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _SurfacePainter(
      entry: widget.entry,
      background: _background!.animate(animation),
      light: _light!.animate(animation),
      style: widget.style,
      configuration: createLocalImageConfiguration(context),
    ),
    child: widget.child,
  );
}

class _SurfacePainter({
  required final ToastEntry entry,
  required final Animation<Color?> background,

  /// The badge's colour, as opaque as the glow is strong.
  required final Animation<Color?> light,
  required final ToastStyle style,
  required final ImageConfiguration configuration,
}) extends CustomPainter {
  this
    : super(
        repaint: Listenable.merge([
          entry.surface,
          entry.bloom,
          background,
          light,
        ]),
      );

  /// A wide shadow for depth and a tight one that grounds the edge.
  List<BoxShadow> get _defaultShadows {
    final elevation = style.elevation!;
    if (elevation <= 0) return const [];
    final color = style.shadowColor!;
    return [
      for (final (opacity, drop, blur) in [(0.16, 2.0, 7.0), (0.14, 0.35, 1.0)])
        BoxShadow(
          color: color.withValues(alpha: color.a * opacity),
          offset: Offset(0, elevation * drop),
          blurRadius: elevation * blur,
        ),
    ];
  }

  void _paintShadow(Canvas canvas, RRect outline, {required bool seeThrough}) {
    final shadows = style.shadows ?? _defaultShadows;
    if (shadows.isEmpty) return;
    if (seeThrough) {
      // Keeps the shadow from showing through the surface.
      canvas
        ..save()
        ..clipPath(
          Path()
            ..fillType = .evenOdd
            ..addRect(
              shadows.fold(
                outline.outerRect,
                (area, shadow) => area.expandToInclude(
                  outline.outerRect
                      .shift(shadow.offset)
                      .inflate(shadow.spreadRadius + shadow.blurRadius * 2),
                ),
              ),
            )
            ..addRRect(outline),
        );
    }
    for (final shadow in shadows) {
      canvas.drawRRect(
        outline.shift(shadow.offset).inflate(shadow.spreadRadius),
        shadow.toPaint(),
      );
    }
    if (seeThrough) canvas.restore();
  }

  /// Lights the surface from the badge.
  void _paintLight(Canvas canvas, Size size, RRect outline) {
    final color = light.value!;
    if (color.a == 0) return;
    final rect = outline.outerRect;
    final padding = style.padding!.resolve(configuration.textDirection);
    final inset = style.badgeSize! / 2;
    final badge = Offset(
      configuration.textDirection == .rtl
          ? size.width - padding.right - inset
          : padding.left + inset,
      // Anything below the first row moves the badge up from the middle.
      math.min(size.height / 2, 48),
    );
    // The badge starts in the middle of the seed.
    final center = Offset.lerp(
      size.center(.zero),
      badge,
      entry.open.value.clamp(0, 1),
    )!;
    void shine(double radius, List<double> opacities, List<double> stops) =>
        canvas.drawRRect(
          outline,
          Paint()
            ..shader = RadialGradient(
              colors: [
                for (final opacity in opacities)
                  color.withValues(alpha: (color.a * opacity).clamp(0, 1)),
              ],
              stops: stops,
            ).createShader(Rect.fromCircle(center: center, radius: radius)),
        );

    shine(
      math.max(120, size.width * 0.62),
      [1, 0.77, 0.5, 0.27, 0.11, 0.03, 0],
      [0, 0.15, 0.32, 0.5, 0.68, 0.84, 1],
    );
    final bloom = entry.bloom.value;
    if (bloom >= 1) return;
    final travelled = Curves.easeOutCubic.transform(bloom);
    final strength = 1.2 * (1 - bloom);
    shine(
      70 + (rect.width * 1.4) * travelled,
      [0, strength * 0.3, strength, strength * 0.3, 0],
      [0, 0.35, 0.65, 0.85, 1],
    );
  }

  /// A hairline that catches light from above.
  void _paintEdge(Canvas canvas, RRect outline, Color surface) {
    final bright = surface.computeLuminance() > 0.4;
    const white = Color(0xFFFFFFFF);
    canvas.drawRRect(
      outline.deflate(0.5),
      Paint()
        ..style = .stroke
        ..strokeWidth = 1
        ..shader = LinearGradient(
          begin: .topCenter,
          end: .bottomCenter,
          colors: [
            white.withValues(alpha: bright ? 0.75 : 0.2),
            white.withValues(alpha: bright ? 0.15 : 0.04),
          ],
        ).createShader(outline.outerRect),
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    final spec = entry.surface.value;
    if (spec.rect.isEmpty) return;
    final outline = surfaceRRect(spec);
    final color = background.value!;
    _paintShadow(canvas, outline, seeThrough: color.a < 1);
    canvas.drawRRect(outline, Paint()..color = color);
    _paintLight(canvas, size, outline);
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
    switch (style.side) {
      case null:
        _paintEdge(canvas, outline, color);
      case final side when side.style != .none:
        canvas.drawRRect(outline.deflate(side.width / 2), side.toPaint());
      default:
    }
  }

  @override
  bool shouldRepaint(_SurfacePainter old) =>
      old.style != style || old.entry != entry;
}

class const _SwipeDetector({
  required final ToastEntry entry,
  required final ToastCardDelegate delegate,
  required final bool enabled,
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
      if (widget.enabled)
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
