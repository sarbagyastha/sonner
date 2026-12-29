import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'models.dart';
import 'motion.dart';
import 'theme.dart';
import 'toast_card.dart' show ToastPartBuilder;
import 'toast_controller.dart';
import 'toast_group.dart';

export 'toast_card.dart' show ToastPartBuilder;

/// Shows toasts above [child].
///
/// Place it in [MaterialApp.builder], so that toasts stay above every page and
/// dialog and pick up the app's theme:
///
/// ```dart
/// MaterialApp(
///   builder: (context, child) => Toaster(child: child!),
///   home: const HomePage(),
/// );
/// ```
///
/// Toasts never block the app: everything outside them stays interactive.
///
/// The app must use `package:material_ui`. Apps built with
/// `package:flutter/material.dart` are not supported.
class const Toaster({
  super.key,

  /// The app, or the part of it toasts appear over.
  required final Widget child,

  /// Shows only toasts sent to this `toasterId`, or those without one if null.
  final String? id,

  /// The source of toasts. Defaults to the one behind the global `toast`.
  final ToastController? controller,

  /// Where toasts appear.
  ///
  /// Defaults to [ToastPosition.bottomEnd], or [ToastPosition.bottomCenter] on
  /// compact layouts.
  final ToastPosition? position,

  /// How many toasts are visible at once. Others wait behind them.
  final int maxVisible = 3,

  /// The gap between expanded toasts. Defaults to the theme's, then 6.
  final double? spacing,

  /// The width of toasts on wide layouts. Defaults to the theme's, then 356.
  final double? width,

  /// The space to the screen edges. Defaults to the theme's, then 24.
  final EdgeInsetsGeometry? margin,

  /// Replaces [margin] on compact layouts. Defaults to the theme's, then 16.
  final EdgeInsetsGeometry? compactMargin,

  /// The width below which the layout counts as compact.
  final double compactBreakpoint = 600,

  /// How far each toast in a collapsed stack sticks out behind the next.
  final double stackPeek = 12,

  /// How much smaller each toast in a collapsed stack is than the next.
  final double stackScaleStep = 0.05,

  /// Whether hovering spreads the stack out.
  final bool expandOnHover = true,

  /// Whether the stack is always spread out.
  final bool alwaysExpanded = false,

  /// How far a toast must be swiped to dismiss it.
  final double swipeThreshold = 45,

  /// How fast a shorter swipe must be to dismiss, in pixels per second.
  final double swipeVelocity = 300,

  /// Moves keyboard focus to the toasts. Null turns this off.
  final ShortcutActivator? shortcut = const SingleActivator(
    LogicalKeyboardKey.keyT,
    alt: true,
  ),

  /// Whether toasts at the bottom move above the on-screen keyboard.
  final bool avoidKeyboard = true,

  /// Whether repeats of a toast are counted on the existing one.
  final bool groupDuplicates = false,

  /// Defaults for every toast shown here.
  final ToastOptions? toastOptions,

  /// Defaults for individual kinds of toast, on top of [toastOptions].
  final Map<ToastType, ToastOptions> typeOptions = const {},

  /// Replaces the default icons.
  final Map<ToastType, Widget> icons = const {},

  /// How toasts move. Defaults to the theme's, then [ToastMotion.expressive].
  final ToastMotion? motion,

  /// A theme to use instead of the app's.
  final ThemeData? theme,

  /// Replaces the badge.
  final ToastPartBuilder? badgeBuilder,

  /// Replaces the title and description.
  final ToastPartBuilder? contentBuilder,

  /// Describes the close button. Defaults to the app's localized label.
  final String? closeButtonLabel,

  /// Describes loading toasts to screen readers.
  final String loadingLabel = 'Loading',
}) extends StatefulWidget {
  this
    : assert(maxVisible > 0),
      assert(swipeThreshold > 0),
      assert(stackScaleStep >= 0);

  @override
  State<Toaster> createState() => _ToasterState();

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(StringProperty('id', id, defaultValue: null))
      ..add(EnumProperty('position', position, defaultValue: null))
      ..add(IntProperty('maxVisible', maxVisible))
      ..add(DiagnosticsProperty<ToastOptions>('toastOptions', toastOptions));
  }
}

class _ToasterState extends State<Toaster> {
  late ToastController _controller;
  late final AppLifecycleListener _lifecycle;
  late bool _hidden = _isHidden(SchedulerBinding.instance.lifecycleState);
  ToastResolver? _resolver;

  // A null key is the toaster's own position, so that its toasts move rather
  // than restart when that changes.
  final Map<ToastPosition?, GlobalKey<ToastGroupState>> _groups = {
    null: GlobalKey(),
  };

  static bool _isHidden(AppLifecycleState? state) => switch (state) {
    .hidden || .paused || .detached => true,
    .resumed || .inactive || null => false,
  };

  @override
  void initState() {
    super.initState();
    _attach();
    _lifecycle = AppLifecycleListener(
      onStateChange: (state) {
        final hidden = _isHidden(state);
        if (hidden != _hidden) setState(() => _hidden = hidden);
      },
    );
    HardwareKeyboard.instance.addHandler(_onKey);
  }

  void _attach() {
    _controller = widget.controller ?? ToastController.instance;
    _controller
      ..addListener(_onToasts)
      ..setGroupingDefault(widget.id, enabled: widget.groupDuplicates);
  }

  void _detach(String? id) {
    _controller
      ..removeListener(_onToasts)
      ..setGroupingDefault(id, enabled: null);
  }

  @override
  void didUpdateWidget(Toaster oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller ||
        oldWidget.id != widget.id ||
        oldWidget.groupDuplicates != widget.groupDuplicates) {
      _detach(oldWidget.id);
      _attach();
    }
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_onKey);
    _lifecycle.dispose();
    _detach(widget.id);
    super.dispose();
  }

  void _onToasts() {
    if (SchedulerBinding.instance.schedulerPhase == .persistentCallbacks) {
      // Shown while building. Wait for the frame to finish.
      SchedulerBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() {});
      });
    } else {
      setState(() {});
    }
  }

  bool _onKey(KeyEvent event) {
    final shortcut = widget.shortcut;
    if (shortcut == null ||
        !shortcut.accepts(event, HardwareKeyboard.instance)) {
      return false;
    }
    for (final key in _groups.values) {
      if (key.currentState case final group? when group.hasToasts) {
        group.focusToasts();
        return true;
      }
    }
    return false;
  }

  @override
  Widget build(BuildContext context) => Stack(
    alignment: .topLeft,
    fit: .passthrough,
    children: [
      widget.child,
      Positioned.fill(
        child: RepaintBoundary(
          child: Overlay.wrap(
            clipBehavior: .none,
            child: LayoutBuilder(builder: _buildToasts),
          ),
        ),
      ),
    ],
  );

  Widget _buildToasts(BuildContext context, BoxConstraints constraints) {
    final theme = widget.theme ?? Theme.of(context);
    if (_resolver?.theme != theme ||
        _resolver?.toasterOptions != widget.toastOptions ||
        !mapEquals(_resolver?.typeOptions, widget.typeOptions)) {
      _resolver = ToastResolver(
        theme: theme,
        toasterOptions: widget.toastOptions,
        typeOptions: widget.typeOptions,
      );
    }
    final defaults = _resolver!.toasterTheme;
    final compact = constraints.maxWidth < widget.compactBreakpoint;
    final position = widget.position ?? (compact ? .bottomCenter : .bottomEnd);

    final padding = MediaQuery.viewPaddingOf(context);
    final keyboard = widget.avoidKeyboard
        ? MediaQuery.viewInsetsOf(context).bottom
        : 0.0;
    final margin =
        (compact
                ? widget.compactMargin ??
                      defaults.compactMargin ??
                      const EdgeInsets.all(16)
                : widget.margin ?? defaults.margin ?? const EdgeInsets.all(24))
            .resolve(Directionality.of(context)) +
        padding.copyWith(bottom: math.max(padding.bottom, keyboard));

    var motion = widget.motion ?? defaults.motion ?? .expressive;
    if (MediaQuery.disableAnimationsOf(context)) motion = .none;

    final config = ToastGroupConfig(
      controller: _controller,
      resolver: _resolver!,
      motion: motion,
      maxVisible: widget.maxVisible,
      spacing: widget.spacing ?? defaults.spacing ?? 6,
      stackPeek: widget.stackPeek,
      stackScaleStep: widget.stackScaleStep,
      width: compact
          ? widget.compactBreakpoint
          : widget.width ?? defaults.width ?? 356,
      margin: margin,
      expandOnHover: widget.expandOnHover,
      alwaysExpanded: widget.alwaysExpanded,
      swipeThreshold: widget.swipeThreshold,
      swipeVelocity: widget.swipeVelocity,
      icons: widget.icons,
      closeLabel:
          widget.closeButtonLabel ??
          Localizations.of<MaterialLocalizations>(
            context,
            MaterialLocalizations,
          )?.closeButtonTooltip ??
          'Close',
      loadingLabel: widget.loadingLabel,
      appHidden: _hidden,
      badgeBuilder: widget.badgeBuilder,
      contentBuilder: widget.contentBuilder,
    );

    final toasts = <ToastPosition?, List<ToastData>>{};
    for (final data in _controller.active) {
      if (data.toasterId != widget.id) continue;
      final key = data.position == position ? null : data.position;
      _groups[key] ??= GlobalKey();
      (toasts[key] ??= []).add(data);
    }
    final layer = Stack(
      fit: .expand,
      clipBehavior: .none,
      children: [
        for (final MapEntry(:key, value: groupKey) in _groups.entries)
          ToastGroup(
            key: groupKey,
            position: key ?? position,
            toasts: toasts[key] ?? const [],
            config: config,
          ),
      ],
    );
    return widget.theme == null ? layer : Theme(data: theme, child: layer);
  }
}
