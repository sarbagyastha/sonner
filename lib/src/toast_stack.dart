import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import 'models.dart';
import 'motion.dart';
import 'theme.dart';

/// The diameter of the shape a toast grows from.
const double seedSize = 60;

/// The painted part of a toast, relative to its box.
typedef ToastSurfaceSpec = ({
  /// Where the surface is.
  Rect rect,

  /// The corner radius at the top and bottom.
  double top,
  double bottom,

  /// The opacity of everything on the surface.
  double content,

  /// Whether the content may stick out of the surface.
  bool clip,
});

/// Where a toast is painted.
typedef ToastPlacement = ({
  double x,

  /// Distance from the screen edge the stack sits at.
  double distance,
  double dy,
  double scale,

  /// The point that scaling leaves in place, measured from the box's top.
  double pivot,
  double opacity,
});

/// A toast on screen, with the springs that move it.
class ToastEntry({
  required TickerProvider vsync,
  required var ToastData data,
  required var ResolvedToast resolved,
}) {
  /// 0 when gone, 1 when in place.
  final AnimationController presence = .unbounded(vsync: vsync, value: 0);

  /// How far the toast has pushed older ones back, from 0 to 1.
  ///
  /// Separate from [presence], whose quick bounce would make the toasts behind
  /// snap back and wobble.
  final AnimationController cover = .unbounded(vsync: vsync, value: 0);

  /// 0 as a seed, 1 as a full surface.
  final AnimationController open = .unbounded(vsync: vsync, value: 1);

  /// Overall opacity.
  final AnimationController fade = .unbounded(vsync: vsync, value: 1);

  /// How far the toast has been swiped.
  final AnimationController dragX = .unbounded(vsync: vsync, value: 0);

  /// How far the toast has been swiped.
  final AnimationController dragY = .unbounded(vsync: vsync, value: 0);

  /// How strongly the swipe tugs at neighbours, in pixels.
  final AnimationController pull = .unbounded(vsync: vsync, value: 0);

  /// What is left of the last height change.
  final AnimationController heightDelta = .unbounded(vsync: vsync, value: 0);

  /// Extra scale from a bounce.
  final AnimationController bump = .unbounded(vsync: vsync, value: 0);

  /// The wave of light that crosses the surface, from 0 to 1 when it is over.
  final AnimationController bloom = AnimationController(
    vsync: vsync,
    value: 1,
    duration: const Duration(milliseconds: 1100),
  );

  /// Remaining time from 1 to 0. Only runs when a countdown is shown.
  final AnimationController countdown = AnimationController(
    vsync: vsync,
    value: 1,
    // Accessibility settings must not speed up a timer.
    animationBehavior: .preserve,
  );

  /// Whether the toast has landed, so that flourishes may play.
  final ValueNotifier<bool> arrived = ValueNotifier(false);

  /// How the surface is painted.
  final ValueNotifier<ToastSurfaceSpec> surface = ValueNotifier((
    rect: .zero,
    top: 0,
    bottom: 0,
    content: 1,
    clip: false,
  ));

  /// Where the toast is painted.
  ToastPlacement placement = (
    x: 0,
    distance: 0,
    dy: 0,
    scale: 1,
    pivot: 0,
    opacity: 0,
  );

  /// The laid out size, or null before the first layout.
  Size? size;

  /// Whether the toast is on its way out.
  bool exiting = false;

  /// Whether it leaves by slipping behind a newer toast that stays.
  bool tucked = false;

  /// Whether the user swiped it away.
  bool swiped = false;

  /// Whether a finger is on the toast.
  bool dragging = false;

  /// How many times a custom toast asked to be paused.
  bool held = false;

  /// Runs out when the toast should close.
  Timer? timer;

  /// When [timer] was started.
  DateTime? startedAt;

  /// The time left when [timer] was last started.
  Duration remaining = .zero;

  /// Everything that affects the stack's geometry.
  late final Listenable motion = Listenable.merge([
    presence,
    cover,
    open,
    fade,
    dragX,
    dragY,
    pull,
    heightDelta,
    bump,
  ]);

  /// The height to show, which lags behind the real one while it changes.
  double get shownHeight =>
      math.max(0, (size?.height ?? 0) + heightDelta.value);

  /// Releases everything the toast holds.
  void dispose() {
    timer?.cancel();
    for (final controller in [
      presence,
      cover,
      open,
      fade,
      dragX,
      dragY,
      pull,
      heightDelta,
      bump,
      bloom,
      countdown,
    ]) {
      controller.dispose();
    }
    arrived.dispose();
    surface.dispose();
  }
}

/// The parts of the configuration that decide the stack's geometry.
class const StackLayout({
  required final bool isTop,
  required final int maxVisible,
  required final double spacing,
  required final double peek,
  required final double scaleStep,
  required final double edgeMargin,
  required final double swipeThreshold,
  required final ToastMotion motion,
});

/// Turns the springs of all toasts into one consistent picture per frame.
class StackMotion(var StackLayout _layout, final AnimationController expansion)
    extends ChangeNotifier {
  this {
    expansion.addListener(_schedule);
  }

  /// The toasts being shown, oldest first.
  List<ToastEntry> get entries => _entries;
  List<ToastEntry> _entries = const [];
  set entries(List<ToastEntry> value) {
    for (final entry in _entries) {
      if (!value.contains(entry)) entry.motion.removeListener(_schedule);
    }
    for (final entry in value) {
      if (!_entries.contains(entry)) entry.motion.addListener(_schedule);
    }
    _entries = value;
    _schedule();
  }

  /// The current configuration.
  StackLayout get layout => _layout;
  set layout(StackLayout value) {
    _layout = value;
    _schedule();
  }

  var _scheduled = false;
  var _disposed = false;

  // Many springs tick in one frame. Microtasks run after all of them and
  // before the frame is drawn, so the work happens once.
  void _schedule() {
    if (_scheduled) return;
    _scheduled = true;
    scheduleMicrotask(() {
      _scheduled = false;
      if (_disposed) return;
      update();
      notifyListeners();
    });
  }

  /// Recomputes where everything is.
  void update() {
    final StackLayout(
      :isTop,
      :maxVisible,
      :spacing,
      :peek,
      :scaleStep,
      :motion,
    ) = _layout;
    final placed = [
      for (final entry in _entries.reversed)
        if (entry.size != null) entry,
    ];
    if (placed.isEmpty) return;

    final expanded = expansion.value;
    final settled = expanded.clamp(0.0, 1.0);
    var frontHeight = placed.last.shownHeight;
    for (final entry in placed.reversed) {
      frontHeight = lerpDouble(
        frontHeight,
        entry.shownHeight,
        entry.cover.value.clamp(0.0, 1.0),
      )!;
    }

    // How firmly each toast is joined to its neighbours, for the corners.
    final joins = <double>[];
    final slots = <double>[];
    var slot = 0.0;
    for (final entry in placed) {
      slots.add(slot);
      final dragged = entry.dragX.value.abs() + entry.dragY.value.abs();
      final detached = (dragged / (2 * _layout.swipeThreshold)).clamp(0.0, 1.0);
      joins.add(
        entry.presence.value.clamp(0.0, 1.0) *
            (1 - detached) *
            (maxVisible - slot).clamp(0.0, 1.0),
      );
      slot += math.max(0, entry.cover.value);
    }

    var offset = 0.0;
    for (final (i, entry) in placed.indexed) {
      final style = entry.resolved.style;
      final size = entry.size!;
      final presence = entry.presence.value;
      final height = entry.shownHeight;
      final slot = slots[i];
      final behind = slot.clamp(0.0, 1.0);

      var distance = lerpDouble(slot * peek, offset, expanded)!;
      var scale =
          lerpDouble(math.max(0, 1 - scaleStep * slot), 1, expanded)! *
          (1 + entry.bump.value);
      if (entry.tucked) {
        // Sliding to the edge would make it poke out from under the others.
        final tuck = (1 - presence) * peek * (1 - settled);
        distance = math.max(0, distance - tuck);
      } else if (!entry.swiped && motion.enabled) {
        switch (motion.entrance) {
          case .seed || .slide:
            distance -= (1 - presence) * (height + _layout.edgeMargin);
          case .scale:
            scale *= math.max(0, lerpDouble(0.7, 1, presence)!);
          case .fade:
            break;
        }
      }

      var x = entry.dragX.value;
      for (final (j, other) in placed.indexed) {
        if (j == i) continue;
        x +=
            other.pull.value *
            math.pow(motion.neighborPull, (i - j).abs()).toDouble();
      }

      final surfaceHeight = lerpDouble(
        lerpDouble(height, frontHeight, behind),
        height,
        settled,
      )!;
      final full = Rect.fromLTWH(
        0,
        isTop ? 0 : size.height - surfaceHeight,
        size.width,
        surfaceHeight,
      );
      final open = entry.open.value.clamp(0.0, 1.03);
      final seed = Rect.fromCenter(
        center: size.center(.zero),
        width: math.min(seedSize, size.width),
        height: math.min(seedSize, size.height),
      );
      final rect = open == 1 ? full : Rect.lerp(seed, full, open)!;

      final outer = style.radius!.x;
      final inner = motion.connectCorners
          ? math.min(style.connectedRadius!.x, outer)
          : outer;
      double joined(Iterable<double> neighbours) => lerpDouble(
        outer,
        inner,
        joins[i] *
            settled *
            neighbours.fold(0.0, (sum, join) => sum + join).clamp(0.0, 1.0),
      )!;
      // A swiped toast rounds off into a pill.
      final dragged = entry.dragX.value.abs() + entry.dragY.value.abs();
      final loose = (dragged / (2 * _layout.swipeThreshold)).clamp(0.0, 1.0);
      final pill = math.min(rect.shortestSide / 2, 36.0);
      double corner(double radius) => math.max(
        0,
        math.min(
          lerpDouble(
            lerpDouble(seedSize / 2, radius, open.clamp(0, 1)),
            math.max(radius, pill),
            loose,
          )!,
          rect.shortestSide / 2,
        ),
      );
      final edge = corner(joined(joins.take(i)));
      final far = corner(joined(joins.skip(i + 1)));

      entry
        ..placement = (
          x: x,
          distance: distance,
          dy: entry.dragY.value,
          scale: scale,
          pivot: isTop ? surfaceHeight : size.height - surfaceHeight,
          opacity: (entry.fade.value * (maxVisible - slot).clamp(0.0, 1.0))
              .clamp(0.0, 1.0),
        )
        ..surface.value = (
          rect: rect,
          top: isTop ? edge : far,
          bottom: isTop ? far : edge,
          content: lerpDouble(1 - behind, 1, settled)!,
          clip:
              open < 1 ||
              entry.heightDelta.value != 0 ||
              surfaceHeight < size.height - 0.5,
        );
      offset += (height + spacing) * math.max(0, presence);
    }
  }

  @override
  void dispose() {
    _disposed = true;
    expansion.removeListener(_schedule);
    for (final entry in _entries) {
      entry.motion.removeListener(_schedule);
    }
    super.dispose();
  }
}

/// Lays out toasts once and moves them while painting.
class const ToastStack({
  super.key,
  required final StackMotion motion,

  /// The width of each toast, space permitting.
  required final double width,
  required final EdgeInsets margin,

  /// Horizontal alignment from -1 (left) to 1 (right).
  required final double alignment,

  /// Whether gaps between toasts count as part of the stack.
  required final bool fillGaps,

  /// One [ToastSlot] per toast, oldest first.
  required super.children,
}) extends MultiChildRenderObjectWidget {
  @override
  RenderToastStack createRenderObject(BuildContext context) => RenderToastStack(
    motion: motion,
    width: width,
    margin: margin,
    alignment: alignment,
  )..fillGaps = fillGaps;

  @override
  void updateRenderObject(BuildContext context, RenderToastStack renderObject) {
    renderObject
      ..motion = motion
      ..width = width
      ..margin = margin
      ..alignment = alignment
      ..fillGaps = fillGaps;
  }
}

/// Connects a child of a [ToastStack] to its springs.
class const ToastSlot({
  super.key,
  required final ToastEntry entry,
  required super.child,
}) extends ParentDataWidget<ToastStackParentData> {
  @override
  void applyParentData(RenderObject renderObject) {
    final parentData = renderObject.parentData! as ToastStackParentData;
    if (parentData.entry == entry) return;
    parentData.entry = entry;
    renderObject.parent?.markNeedsLayout();
  }

  @override
  Type get debugTypicalAncestorWidgetClass => ToastStack;
}

/// Parent data for [RenderToastStack].
class ToastStackParentData extends ContainerBoxParentData<RenderBox> {
  /// The springs of this child.
  ToastEntry? entry;

  /// Whether assistive technology can reach this child.
  bool accessible = false;
}

/// The render object of [ToastStack].
class RenderToastStack({
  required var StackMotion _motion,
  required var double _width,
  required var EdgeInsets _margin,
  required var double _alignment,
}) extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, ToastStackParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, ToastStackParentData> {
  /// Whether gaps between toasts count as part of the stack.
  bool fillGaps = false;

  set motion(StackMotion value) {
    if (value == _motion) return;
    if (attached) _motion.removeListener(_onMotion);
    _motion = value;
    if (attached) _motion.addListener(_onMotion);
    markNeedsLayout();
  }

  set width(double value) {
    if (value == _width) return;
    _width = value;
    markNeedsLayout();
  }

  set margin(EdgeInsets value) {
    if (value == _margin) return;
    _margin = value;
    markNeedsLayout();
  }

  set alignment(double value) {
    if (value == _alignment) return;
    _alignment = value;
    markNeedsPaint();
  }

  void _onMotion() {
    markNeedsPaint();
    final moving = _motion.entries.any(
      (entry) =>
          entry.presence.isAnimating ||
          entry.cover.isAnimating ||
          entry.fade.isAnimating,
    );
    // Assistive technology only needs the places toasts come to rest.
    if (_syncAccessible() || !moving && !_motion.expansion.isAnimating) {
      markNeedsSemanticsUpdate();
    }
  }

  /// Records which toasts can be seen. Returns whether that changed.
  bool _syncAccessible() {
    var changed = false;
    for (var child = firstChild; child != null; child = childAfter(child)) {
      final parentData = child.parentData! as ToastStackParentData;
      final entry = parentData.entry!;
      final accessible = !entry.exiting && entry.placement.opacity > 0;
      if (parentData.accessible == accessible) continue;
      parentData.accessible = accessible;
      changed = true;
    }
    return changed;
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _motion.addListener(_onMotion);
  }

  @override
  void detach() {
    _motion.removeListener(_onMotion);
    super.detach();
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! ToastStackParentData) {
      child.parentData = ToastStackParentData();
    }
  }

  static ToastEntry _entryOf(RenderBox child) =>
      (child.parentData! as ToastStackParentData).entry!;

  @override
  bool get alwaysNeedsCompositing => childCount > 0;

  @override
  Size computeDryLayout(BoxConstraints constraints) => constraints.biggest;

  @override
  void performLayout() {
    size = constraints.biggest;
    final width = math.max(
      0.0,
      math.min(_width, size.width - _margin.horizontal),
    );
    final childConstraints = BoxConstraints(
      minWidth: width,
      maxWidth: width,
      maxHeight: math.max(0, size.height - _margin.vertical),
    );
    final resized = <ToastEntry>[];
    for (var child = firstChild; child != null; child = childAfter(child)) {
      child.layout(childConstraints, parentUsesSize: true);
      final entry = _entryOf(child);
      final before = entry.size;
      if (before == child.size) continue;
      entry.size = child.size;
      if (before != null &&
          before.width == width &&
          _motion.layout.motion.enabled) {
        entry.heightDelta.value += before.height - child.size.height;
        resized.add(entry);
      }
    }
    _motion.update();
    if (_syncAccessible()) markNeedsSemanticsUpdate();
    if (resized.isNotEmpty) {
      SchedulerBinding.instance.addPostFrameCallback((_) {
        for (final entry in resized) {
          if (!_motion.entries.contains(entry)) continue;
          entry.heightDelta.springTo(
            0,
            _motion.layout.motion.spatial,
            tolerance: 0.1,
          );
        }
      }, debugLabel: 'ToastStack.resize');
    }
  }

  Offset _offsetOf(RenderBox child, ToastPlacement placement) {
    final free = size.width - _margin.horizontal - child.size.width;
    return Offset(
      _margin.left + free * (_alignment + 1) / 2 + placement.x,
      placement.dy +
          (_motion.layout.isTop
              ? _margin.top + placement.distance
              : size.height -
                    _margin.bottom -
                    placement.distance -
                    child.size.height),
    );
  }

  static Matrix4 _scaling(RenderBox child, ToastPlacement placement) {
    final (x, y) = (child.size.width / 2, placement.pivot);
    return Matrix4.translationValues(x, y, 0)
      ..scaleByDouble(placement.scale, placement.scale, 1, 1)
      ..translateByDouble(-x, -y, 0, 1);
  }

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) {
    final placement = _entryOf(child).placement;
    final offset = _offsetOf(child, placement);
    transform
      ..translateByDouble(offset.dx, offset.dy, 0, 1)
      ..multiply(_scaling(child, placement));
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    for (var child = firstChild; child != null; child = childAfter(child)) {
      final box = child;
      final placement = _entryOf(box).placement;
      if (placement.opacity <= 0 || placement.scale <= 0) continue;
      void paintChild(PaintingContext context, Offset offset) =>
          context.paintChild(box, offset);
      void paintScaled(PaintingContext context, Offset offset) =>
          placement.scale == 1
          ? paintChild(context, offset)
          : context.pushTransform(
              needsCompositing,
              offset,
              _scaling(box, placement),
              paintChild,
            );
      final position = offset + _offsetOf(box, placement);
      if (placement.opacity >= 1) {
        paintScaled(context, position);
      } else {
        context.pushOpacity(
          position,
          (placement.opacity * 255).round(),
          paintScaled,
        );
      }
    }
  }

  @override
  void visitChildrenForSemantics(RenderObjectVisitor visitor) {
    visitChildren((child) {
      final parentData = child.parentData! as ToastStackParentData;
      if (parentData.accessible) visitor(child);
    });
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    for (var child = lastChild; child != null; child = childBefore(child)) {
      final box = child;
      final entry = _entryOf(box);
      final placement = entry.placement;
      if (entry.exiting || placement.opacity < 0.1 || placement.scale <= 0) {
        continue;
      }
      final hit = result.addWithPaintOffset(
        offset: _offsetOf(box, placement),
        position: position,
        hitTest: (result, position) => result.addWithPaintTransform(
          transform: _scaling(box, placement),
          position: position,
          hitTest: (result, position) =>
              entry.surface.value.rect.contains(position) &&
              box.hitTest(result, position: position),
        ),
      );
      if (hit) return true;
    }
    return false;
  }

  // Everything outside the toasts belongs to the app. The one exception is the
  // small gaps in an expanded stack, where the pointer passes between toasts.
  @override
  bool hitTestSelf(Offset position) {
    if (!fillGaps) return false;
    Rect? bounds;
    for (var child = firstChild; child != null; child = childAfter(child)) {
      final entry = _entryOf(child);
      if (entry.exiting || entry.placement.opacity < 0.1) continue;
      final rect = _offsetOf(child, entry.placement) & child.size;
      bounds = bounds?.expandToInclude(rect) ?? rect;
    }
    return bounds?.contains(position) ?? false;
  }
}
