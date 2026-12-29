import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/scheduler.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'models.dart';
import 'motion.dart';
import 'theme.dart';
import 'toast_card.dart';
import 'toast_controller.dart';
import 'toast_stack.dart';

/// What a [ToastGroup] needs to know from its toaster.
class const ToastGroupConfig({
  required final ToastController controller,
  required final ToastResolver resolver,
  required final ToastMotion motion,
  required final int maxVisible,
  required final double spacing,
  required final double stackPeek,
  required final double stackScaleStep,
  required final double width,
  required final EdgeInsets margin,
  required final bool expandOnHover,
  required final bool alwaysExpanded,
  required final double swipeThreshold,
  required final double swipeVelocity,
  required final Map<ToastType, Widget> icons,
  required final String closeLabel,
  required final String loadingLabel,
  required final bool appHidden,
  final ToastPartBuilder? badgeBuilder,
  final ToastPartBuilder? contentBuilder,
});

/// All toasts at one position.
class const ToastGroup({
  super.key,
  required final ToastPosition position,

  /// The toasts to show, oldest first.
  required final List<ToastData> toasts,
  required final ToastGroupConfig config,
}) extends StatefulWidget {
  @override
  State<ToastGroup> createState() => ToastGroupState();
}

/// Owns the springs and timers of a group's toasts.
class ToastGroupState extends State<ToastGroup>
    with TickerProviderStateMixin
    implements ToastCardDelegate {
  final List<ToastEntry> _entries = [];
  final FocusScopeNode _scope = FocusScopeNode(debugLabel: 'Toasts');
  late final AnimationController _expansion = .unbounded(
    vsync: this,
    value: widget.config.alwaysExpanded ? 1 : 0,
  );
  late final StackMotion _motion = StackMotion(_layout, _expansion);
  FocusNode? _previousFocus;
  Axis? _dragAxis;
  var _letGo = false;

  var _hovered = false;
  var _tapped = false;
  var _focused = false;
  var _expanded = false;

  ToastGroupConfig get _config => widget.config;

  /// Whether any toast is showing.
  bool get hasToasts => _entries.any((entry) => !entry.exiting);

  StackLayout get _layout => StackLayout(
    isTop: widget.position.isTop,
    maxVisible: _config.maxVisible,
    spacing: _config.spacing,
    peek: _config.stackPeek,
    scaleStep: _config.stackScaleStep,
    edgeMargin: widget.position.isTop
        ? _config.margin.top
        : _config.margin.bottom,
    swipeThreshold: _config.swipeThreshold,
    motion: _config.motion,
  );

  @override
  void initState() {
    super.initState();
    _expanded = _config.alwaysExpanded;
  }

  var _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return _syncTimers();
    _started = true;
    _sync();
  }

  @override
  void didUpdateWidget(ToastGroup oldWidget) {
    super.didUpdateWidget(oldWidget);
    _motion.layout = _layout;
    if (oldWidget.config.resolver != _config.resolver) {
      for (final entry in _entries) {
        entry.resolved = _config.resolver.resolve(entry.data);
      }
    }
    _sync();
  }

  @override
  void dispose() {
    _motion.dispose();
    for (final entry in _entries) {
      entry.dispose();
    }
    _expansion.dispose();
    _scope.dispose();
    super.dispose();
  }

  // --- Coming and going ---

  void _sync() {
    final current = {
      for (final entry in _entries)
        if (!entry.exiting) entry.data.serial: entry,
    };
    for (final (i, data) in widget.toasts.indexed) {
      final entry = current.remove(data.serial);
      if (entry == null) {
        final queued = widget.toasts.length - 1 - i > _config.maxVisible;
        _enter(data, animate: !queued);
      } else if (entry.data.revision != data.revision) {
        _update(entry, data);
      }
    }
    final leaving = current.values.toSet();
    var covered = false;
    for (final entry in _entries.reversed.toList()) {
      if (leaving.contains(entry)) {
        _exit(entry, covered: covered);
      } else if (!entry.exiting) {
        covered = true;
      }
    }
    _motion.entries = _built;
    _syncExpansion();
    _syncTimers();
    if (!hasToasts && _scope.hasFocus) _restoreFocus();
  }

  /// The toasts worth building: those that can be seen, plus custom ones, whose
  /// state would otherwise be lost.
  List<ToastEntry> get _built {
    var newer = 0;
    final result = <ToastEntry>[];
    for (final entry in _entries.reversed) {
      if (entry.exiting ||
          newer <= _config.maxVisible ||
          entry.data.builder != null ||
          entry.data.content != null) {
        result.add(entry);
      }
      if (!entry.exiting) newer++;
    }
    return result.reversed.toList();
  }

  void _enter(ToastData data, {required bool animate}) {
    final entry = ToastEntry(
      vsync: this,
      data: data,
      resolved: _config.resolver.resolve(data),
    );
    _entries.add(entry);
    entry.remaining = entry.resolved.duration;
    final motion = _config.motion;
    if (!animate) {
      entry.presence.value = 1;
      entry.cover.value = 1;
      entry.arrived.value = true;
    } else if (!motion.enabled) {
      entry.presence.value = 1;
      entry.cover.value = 1;
      entry.arrived.value = true;
      entry.fade
        ..value = 0
        ..springTo(1, motion.effectsSpring);
    } else {
      final seeds =
          motion.entrance == .seed && (data.builder == null || data.surface);
      if (seeds) entry.open.value = 0;
      if (motion.entrance case .fade || .scale) {
        entry.fade
          ..value = 0
          ..springTo(1, motion.effectsSpring);
      }
      void land() {
        if (entry.presence.value < 0.6) return;
        entry.presence.removeListener(land);
        entry.arrived.value = true;
        if (motion.bloom) entry.bloom.forward(from: 0);
        if (seeds) entry.open.springTo(1, motion.spatial);
      }

      entry.presence
        ..addListener(land)
        ..springTo(
          1,
          motion.entrance == .seed ? motion.fastSpatial : motion.spatial,
        );
      entry.cover.springTo(1, _steady(motion));
    }
    _greet(entry);
  }

  void _update(ToastEntry entry, ToastData data) {
    final old = entry.data;
    entry
      ..data = data
      ..resolved = _config.resolver.resolve(data)
      ..remaining = entry.resolved.duration
      ..timer?.cancel()
      ..timer = null;
    entry.countdown.value = 1;
    if (data.count > old.count && _config.motion.enabled) {
      entry.bump.springTo(0, _config.motion.fastSpatial, velocity: 1.6);
    }
    if (data.type != old.type &&
        data.type != .loading &&
        entry.arrived.value &&
        _config.motion.enabled &&
        _config.motion.bloom) {
      entry.bloom.forward(from: 0);
    }
    if (data.type != old.type ||
        data.title != old.title ||
        data.description != old.description) {
      _greet(entry);
    }
  }

  /// Makes [entry] leave. It is [covered] when a newer toast stays.
  void _exit(ToastEntry entry, {required bool covered}) {
    entry
      ..exiting = true
      ..tucked =
          covered && !_expanded && !entry.swiped && _config.motion.enabled
      ..timer?.cancel()
      ..timer = null;
    entry.countdown.stop();
    final visible =
        _motion.entries.contains(entry) &&
        entry.size != null &&
        entry.placement.opacity > 0;
    if (!visible) {
      _entries.remove(entry);
      // Its render object may still be attached until this frame is built.
      SchedulerBinding.instance.addPostFrameCallback((_) => entry.dispose());
      return;
    }

    final motion = _config.motion;
    var running = 0;
    void track(TickerFuture future) {
      running++;
      future.whenCompleteOrCancel(() {
        if (--running == 0) _remove(entry);
      });
    }

    track(
      entry.fade.springTo(
        0,
        // Fades more gently when there is movement to watch.
        motion.enabled && !entry.swiped
            ? _gentle(motion)
            : motion.effectsSpring,
        tolerance: 0.01,
      ),
    );
    if (!motion.enabled) return;
    // Leaving shouldn't bounce, or the toast would reappear.
    final spring = motion.spatialSpring;
    for (final controller in [entry.presence, entry.cover]) {
      track(
        controller.springTo(0, _steady(motion), velocity: 0, tolerance: 0.004),
      );
    }
    if (motion.entrance == .seed &&
        !entry.swiped &&
        !entry.tucked &&
        (entry.data.builder == null || entry.data.surface)) {
      // The surface closes ahead of the slide, so the seed is seen leaving.
      entry.open.springTo(
        0,
        SpringDescription.withDampingRatio(
          mass: spring.mass,
          stiffness: spring.stiffness * 2.4,
        ),
        velocity: 0,
        tolerance: 0.004,
      );
    }
  }

  /// The spatial spring without any bounce.
  static SpringDescription _steady(ToastMotion motion) =>
      SpringDescription.withDampingRatio(
        mass: motion.spatialSpring.mass,
        stiffness: motion.spatialSpring.stiffness,
      );

  static SpringDescription _gentle(ToastMotion motion) =>
      SpringDescription.withDampingRatio(
        mass: motion.effectsSpring.mass,
        stiffness: motion.effectsSpring.stiffness * 0.35,
      );

  void _remove(ToastEntry entry) {
    if (!mounted || !_entries.contains(entry)) return;
    setState(() {
      _entries.remove(entry);
      _motion.entries = _built;
    });
    SchedulerBinding.instance.addPostFrameCallback((_) => entry.dispose());
  }

  /// Announces a toast to screen readers and fingertips.
  void _greet(ToastEntry entry) {
    final data = entry.data;
    if (entry.resolved.options.haptics ?? false) {
      unawaited(switch (data.type) {
        .success => HapticFeedback.successNotification(),
        .warning => HapticFeedback.warningNotification(),
        .error => HapticFeedback.errorNotification(),
        .normal || .info => HapticFeedback.lightImpact(),
        .loading => HapticFeedback.selectionClick(),
      });
    }
    final message = [
      data.title,
      data.description,
    ].nonNulls.where((text) => text.isNotEmpty).join('. ');
    if (message.isNotEmpty && MediaQuery.supportsAnnounceOf(context)) {
      unawaited(
        SemanticsService.sendAnnouncement(
          View.of(context),
          message,
          Directionality.of(context),
          assertiveness: data.type == .error ? .assertive : .polite,
        ),
      );
    }
  }

  // --- Time ---

  bool _timesOut(ToastEntry entry) =>
      !entry.exiting &&
      entry.data.type != .loading &&
      !(entry.resolved.options.persist ?? false) &&
      // Someone using a screen reader needs time to reach the controls.
      !((entry.data.action ?? entry.data.cancel ?? entry.data.onTap) != null &&
          MediaQuery.accessibleNavigationOf(context));

  bool _isPaused(ToastEntry entry) =>
      _config.appHidden ||
      _focused ||
      entry.held ||
      entry.dragging ||
      ((_hovered || _tapped) && (entry.resolved.options.pauseOnHover ?? true));

  void _syncTimers() {
    final clock = _config.controller.clock;
    for (final entry in _entries) {
      final run = _timesOut(entry) && !_isPaused(entry);
      if (run == (entry.timer != null)) continue;
      if (run) {
        entry
          ..startedAt = clock()
          ..timer = Timer(
            entry.remaining,
            () => close(entry, ToastClosedReason.timeout),
          );
        final total = entry.resolved.duration;
        if ((entry.resolved.options.showCountdown ?? false) &&
            total > Duration.zero) {
          entry.countdown
            ..value = entry.remaining.inMicroseconds / total.inMicroseconds
            ..animateTo(0, duration: entry.remaining);
        }
      } else {
        final left = entry.remaining - clock().difference(entry.startedAt!);
        entry
          ..remaining = left.isNegative ? .zero : left
          ..timer?.cancel()
          ..timer = null;
        entry.countdown.stop();
      }
    }
  }

  // --- Expanding ---

  void _syncExpansion() {
    final many = _entries.where((entry) => !entry.exiting).length > 1;
    if (!many) _tapped = false;
    final expanded =
        _config.alwaysExpanded ||
        many &&
            ((_hovered && _config.expandOnHover) ||
                _tapped ||
                _focused ||
                // Collapsing under a finger would be jarring.
                (_expanded && _entries.any((entry) => entry.dragging)));
    if (expanded == _expanded) return;
    _expanded = expanded;
    final target = expanded ? 1.0 : 0.0;
    if (_config.motion.enabled) {
      _expansion.springTo(target, _config.motion.spatial);
    } else {
      _expansion.value = target;
    }
  }

  void _setInteraction(VoidCallback change) {
    if (!mounted) return;
    setState(change);
    _syncExpansion();
    _syncTimers();
  }

  /// Moves keyboard focus into the toasts.
  void focusToasts() {
    if (!hasToasts || _scope.hasFocus) return;
    _previousFocus = FocusManager.instance.primaryFocus;
    _scope.requestFocus();
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (mounted && _scope.hasFocus) _scope.nextFocus();
    });
  }

  void _restoreFocus() {
    final previous = _previousFocus;
    _previousFocus = null;
    if (previous?.context != null) {
      previous!.requestFocus();
    } else {
      _scope.unfocus();
    }
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent || event.logicalKey != .escape) return .ignored;
    _restoreFocus();
    _setInteraction(() => _tapped = false);
    return .handled;
  }

  // --- Card delegate ---

  @override
  void close(ToastEntry entry, ToastClosedReason reason) {
    // The id may belong to a newer toast by now.
    final id = entry.data.id;
    if (_config.controller.find(id)?.serial != entry.data.serial) return;
    _config.controller.dismiss(id, reason: reason);
  }

  @override
  void tap(ToastEntry entry, {required bool byPointer}) {
    if (entry.exiting) return;
    final newest = _entries.lastWhere((entry) => !entry.exiting);
    if (byPointer && !_expanded && entry != newest) {
      // Only a sliver of it can be seen, so show what it is first.
      return _setInteraction(() => _tapped = true);
    }
    entry.data.onTap?.call();
    close(entry, .tap);
  }

  Set<AxisDirection> _directions(ToastEntry entry) {
    final chosen = entry.resolved.options.swipeDirections;
    if (chosen != null) return chosen;
    final position = widget.position;
    final x = position.alignment.resolve(Directionality.of(context)).x;
    return {
      position.isTop ? .up : .down,
      if (x <= 0) .left,
      if (x >= 0) .right,
    };
  }

  bool _isSwipeable(ToastEntry entry) =>
      entry.resolved.isClosable(entry.data.type) &&
      _directions(entry).isNotEmpty;

  @override
  void dragStart(ToastEntry entry) {
    if (entry.exiting) return;
    _dragAxis = null;
    _letGo = false;
    _setInteraction(() => entry.dragging = true);
  }

  @override
  void dragUpdate(ToastEntry entry, Offset delta) {
    if (!entry.dragging || entry.exiting) return;
    if (_dragAxis == null && delta.distance < 1) return;
    final swipe = dominant(delta, _dragAxis);
    _dragAxis = swipe.axis;
    final allowed = _directions(entry).contains(swipe.direction);
    final shift = allowed ? swipe.distance : dampen(swipe.distance);
    if (swipe.axis == .vertical) {
      entry.dragY.value = shift;
      return;
    }
    entry.dragX.value = shift;
    final motion = _config.motion;
    if (!motion.enabled || motion.neighborPull == 0) return;
    if (_letGo) return;
    if (allowed && shift.abs() >= _config.swipeThreshold) {
      // Past the threshold the neighbours let go, until the next swipe.
      _letGo = true;
      entry.pull.springTo(0, motion.fastSpatial, tolerance: 0.1);
      if (entry.resolved.options.haptics ?? false) {
        unawaited(HapticFeedback.selectionClick());
      }
    } else {
      entry.pull.value = shift;
    }
  }

  @override
  void dragEnd(ToastEntry entry, Offset velocity) {
    if (!entry.dragging) return;
    // A flick can end before the first update, leaving only its velocity.
    final axis =
        _dragAxis ?? (velocity == .zero ? null : dominant(velocity).axis);
    final controller = axis == .vertical ? entry.dragY : entry.dragX;
    final distance = controller.value;
    final speed = axis == .vertical ? velocity.dy : velocity.dx;
    final heading = distance == 0 ? speed.sign : distance.sign;
    final direction = dominant(
      axis == .vertical ? Offset(0, heading) : Offset(heading, 0),
      axis,
    ).direction;
    final motion = _config.motion;
    final leaves =
        axis != null &&
        heading != 0 &&
        _directions(entry).contains(direction) &&
        (distance.abs() >= _config.swipeThreshold ||
            (speed.sign == heading && speed.abs() >= _config.swipeVelocity));

    entry.pull.springTo(0, motion.fastSpatial, tolerance: 0.1);
    if (leaves) {
      entry.swiped = true;
      final size = entry.size ?? Size.zero;
      final travel =
          math.max(
            distance.abs(),
            axis == .vertical ? size.height : size.width,
          ) +
          80;
      controller.springTo(
        travel * heading,
        motion.effectsSpring,
        velocity: speed.sign == heading ? speed : 0,
        tolerance: 0.5,
      );
      entry.dragging = false;
      close(entry, .swipe);
      return;
    }
    for (final (drag, start) in [
      (entry.dragX, axis == .horizontal ? speed : 0.0),
      (entry.dragY, axis == .vertical ? speed : 0.0),
    ]) {
      drag.springTo(0, motion.fastSpatial, velocity: start, tolerance: 0.1);
    }
    _setInteraction(() => entry.dragging = false);
  }

  @override
  ToastHandle handleFor(ToastEntry entry) => _Handle(this, entry);

  static const Map<ToastType, Widget> _defaultIcons = {
    ToastType.normal: Icon(Icons.notifications_rounded),
    ToastType.success: Icon(Icons.check_rounded),
    ToastType.info: Icon(Icons.info_outline_rounded),
    ToastType.warning: Icon(Icons.priority_high_rounded),
    ToastType.error: Icon(Icons.close_rounded),
    ToastType.loading: SizedBox.shrink(),
  };

  @override
  Widget build(BuildContext context) {
    final entries = _motion.entries;
    final announces = MediaQuery.supportsAnnounceOf(context);
    return MouseRegion(
      hitTestBehavior: .deferToChild,
      onEnter: (_) => _setInteraction(() => _hovered = true),
      onExit: (_) => _setInteraction(() => _hovered = false),
      child: TapRegion(
        onTapOutside: _tapped
            ? (_) => _setInteraction(() => _tapped = false)
            : null,
        child: GestureDetector(
          excludeFromSemantics: true,
          supportedDevices: const {.touch, .stylus, .invertedStylus},
          onTap: () => _setInteraction(() => _tapped = !_tapped),
          child: FocusScope(
            node: _scope,
            onKeyEvent: _onKey,
            onFocusChange: (focused) =>
                _setInteraction(() => _focused = focused),
            child: ToastStack(
              motion: _motion,
              width: _config.width,
              margin: _config.margin,
              alignment: widget.position.alignment
                  .resolve(Directionality.of(context))
                  .x,
              fillGaps: _expanded,
              children: [
                for (final entry in entries)
                  ToastSlot(
                    key: ObjectKey(entry),
                    entry: entry,
                    child: IgnorePointer(
                      ignoring: entry.exiting,
                      child: ToastCard(
                        entry: entry,
                        data: entry.data,
                        resolved: entry.resolved,
                        motion: _config.motion,
                        delegate: this,
                        icon:
                            entry.resolved.options.icon ??
                            _config.icons[entry.data.type] ??
                            _defaultIcons[entry.data.type]!,
                        closeLabel: _config.closeLabel,
                        loadingLabel: _config.loadingLabel,
                        swipeable: _isSwipeable(entry),
                        liveRegion: !announces,
                        badgeBuilder: _config.badgeBuilder,
                        contentBuilder: _config.contentBuilder,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Handle(final ToastGroupState _group, final ToastEntry _entry)
    implements ToastHandle {
  @override
  Object get id => _entry.data.id;

  @override
  void dismiss() => _group.close(_entry, .dismiss);

  @override
  void pause() => _group._setInteraction(() => _entry.held = true);

  @override
  void resume() => _group._setInteraction(() => _entry.held = false);
}
