import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show ButtonStyle, RoundedPolygon;

/// The kind of a toast, which decides its default shape, colour and flourish.
enum ToastType {
  /// A neutral message.
  normal,

  /// Something worked.
  success,

  /// Helpful information.
  info,

  /// Something needs attention.
  warning,

  /// Something failed.
  error,

  /// Work in progress. Loading toasts never time out.
  loading,
}

/// Where toasts appear.
///
/// Positions are directional, so `start` and `end` swap in right-to-left
/// layouts.
enum const ToastPosition(
  /// The matching alignment within the toaster.
  final AlignmentDirectional alignment,
) {
  /// The top edge, at the start.
  topStart(.topStart),

  /// The top edge, centred.
  topCenter(.topCenter),

  /// The top edge, at the end.
  topEnd(.topEnd),

  /// The bottom edge, at the start.
  bottomStart(.bottomStart),

  /// The bottom edge, centred.
  bottomCenter(.bottomCenter),

  /// The bottom edge, at the end.
  bottomEnd(.bottomEnd);

  /// Whether toasts sit against the top edge.
  bool get isTop => alignment.y < 0;

  /// Whether toasts are horizontally centred.
  bool get isCenter => alignment.start == 0;
}

/// Why a toast closed.
enum ToastClosedReason {
  /// Its duration ran out.
  timeout,

  /// The user swiped it away.
  swipe,

  /// The user tapped the toast, which has an `onTap`.
  tap,

  /// The user pressed the close button.
  closeButton,

  /// The user pressed the action button.
  action,

  /// The user pressed the cancel button.
  cancel,

  /// It was dismissed from code.
  dismiss,
}

/// A button shown on a toast.
@immutable
class const ToastAction({
  /// The button's text.
  required final String label,

  /// Called when the button is pressed.
  required final VoidCallback onPressed,

  /// Whether pressing the button also closes the toast.
  final bool dismissOnPressed = true,

  /// Overrides the button's style for this action only.
  final ButtonStyle? style,
});

/// The text a toast shows once a future given to `toast.wait` completes.
@immutable
class const ToastMessage(
  /// The main line of text.
  final String title, {

  /// Supporting text below the title.
  final String? description,

  /// An optional action button.
  final ToastAction? action,

  /// An optional cancel button.
  final ToastAction? cancel,

  /// Called when the finished toast is tapped, which also closes it.
  final VoidCallback? onTap,

  /// Behaviour and styling for the finished toast.
  final ToastOptions? options,
});

/// Lets a custom toast control itself.
///
/// Passed to the builder of `toast.custom`.
abstract interface class ToastHandle {
  /// The id of the toast.
  Object get id;

  /// Closes the toast.
  void dismiss();

  /// Stops the toast from timing out until [resume] is called.
  void pause();

  /// Lets the toast time out again, with the time it had left.
  void resume();
}

/// Builds a fully custom toast.
typedef ToastWidgetBuilder = Widget Function(
  BuildContext context,
  ToastHandle handle,
);

/// How a toast looks.
///
/// Every field is optional. Unset fields fall through to the next level:
/// the toast, the `Toaster`, the `ToasterThemeData` extension, and finally the
/// app's own theme.
@immutable
class const ToastStyle({
  /// The surface colour.
  final Color? backgroundColor,

  /// The title colour. If only [backgroundColor] is set, a readable colour is
  /// chosen.
  final Color? foregroundColor,

  /// The description colour.
  final Color? descriptionColor,

  /// The colour of the shape behind the icon.
  final Color? badgeColor,

  /// The colour of the icon.
  final Color? badgeForegroundColor,

  /// The shapes the badge morphs through on arrival, resting on the last.
  ///
  /// Loading toasts loop through them instead, which needs at least two.
  final List<RoundedPolygon>? badgeShapes,

  /// The diameter of the badge.
  final double? badgeSize,

  /// The corner radius of the surface.
  final Radius? radius,

  /// The corner radius between connected toasts in an expanded stack.
  final Radius? connectedRadius,

  /// How strongly the badge's colour lights the surface around it, from 0 to 1.
  ///
  /// By default it is a soft tint, faint enough to keep text readable. It is off
  /// when [backgroundColor] is set for a type or a single toast, but not when it
  /// is set for every toast in the theme.
  final double? glow,

  /// The outline of the surface. Defaults to a fine lit edge, which
  /// [BorderSide.none] removes.
  final BorderSide? side,

  /// The elevation of the surface.
  final double? elevation,

  /// The colour of the shadow. Defaults to the theme's, tinted by the toast.
  final Color? shadowColor,

  /// Shadows to paint in place of the one from [elevation] and [shadowColor],
  /// which are then ignored. An empty list removes the shadow.
  final List<BoxShadow>? shadows,

  /// Painted over the background and clipped to the surface, for gradients and
  /// images.
  final Decoration? decoration,

  /// The space around the content.
  final EdgeInsetsGeometry? padding,

  /// Merged over the title's text style.
  final TextStyle? titleTextStyle,

  /// Merged over the description's text style.
  final TextStyle? descriptionTextStyle,

  /// Merged over the action button's style.
  final ButtonStyle? actionStyle,

  /// Merged over the cancel button's style.
  final ButtonStyle? cancelStyle,

  /// Merged over the close button's style.
  final ButtonStyle? closeStyle,
}) with Diagnosticable {
  /// Returns a copy with the given fields replaced.
  ToastStyle copyWith({
    Color? backgroundColor,
    Color? foregroundColor,
    Color? descriptionColor,
    Color? badgeColor,
    Color? badgeForegroundColor,
    List<RoundedPolygon>? badgeShapes,
    double? badgeSize,
    Radius? radius,
    Radius? connectedRadius,
    double? glow,
    BorderSide? side,
    double? elevation,
    Color? shadowColor,
    List<BoxShadow>? shadows,
    Decoration? decoration,
    EdgeInsetsGeometry? padding,
    TextStyle? titleTextStyle,
    TextStyle? descriptionTextStyle,
    ButtonStyle? actionStyle,
    ButtonStyle? cancelStyle,
    ButtonStyle? closeStyle,
  }) => ToastStyle(
    backgroundColor: backgroundColor ?? this.backgroundColor,
    foregroundColor: foregroundColor ?? this.foregroundColor,
    descriptionColor: descriptionColor ?? this.descriptionColor,
    badgeColor: badgeColor ?? this.badgeColor,
    badgeForegroundColor: badgeForegroundColor ?? this.badgeForegroundColor,
    badgeShapes: badgeShapes ?? this.badgeShapes,
    badgeSize: badgeSize ?? this.badgeSize,
    radius: radius ?? this.radius,
    connectedRadius: connectedRadius ?? this.connectedRadius,
    glow: glow ?? this.glow,
    side: side ?? this.side,
    elevation: elevation ?? this.elevation,
    shadowColor: shadowColor ?? this.shadowColor,
    shadows: shadows ?? this.shadows,
    decoration: decoration ?? this.decoration,
    padding: padding ?? this.padding,
    titleTextStyle: titleTextStyle ?? this.titleTextStyle,
    descriptionTextStyle: descriptionTextStyle ?? this.descriptionTextStyle,
    actionStyle: actionStyle ?? this.actionStyle,
    cancelStyle: cancelStyle ?? this.cancelStyle,
    closeStyle: closeStyle ?? this.closeStyle,
  );

  /// Returns this style with the fields set in [other] taking precedence.
  ToastStyle merge(ToastStyle? other) {
    if (other == null) return this;
    return copyWith(
      backgroundColor: other.backgroundColor,
      foregroundColor: other.foregroundColor,
      descriptionColor: other.descriptionColor,
      badgeColor: other.badgeColor,
      badgeForegroundColor: other.badgeForegroundColor,
      badgeShapes: other.badgeShapes,
      badgeSize: other.badgeSize,
      radius: other.radius,
      connectedRadius: other.connectedRadius,
      glow: other.glow,
      side: other.side,
      elevation: other.elevation,
      shadowColor: other.shadowColor,
      shadows: other.shadows,
      decoration: other.decoration,
      padding: other.padding,
      titleTextStyle:
          titleTextStyle?.merge(other.titleTextStyle) ?? other.titleTextStyle,
      descriptionTextStyle:
          descriptionTextStyle?.merge(other.descriptionTextStyle) ??
          other.descriptionTextStyle,
      // ButtonStyle.merge keeps the receiver's values.
      actionStyle: other.actionStyle?.merge(actionStyle) ?? actionStyle,
      cancelStyle: other.cancelStyle?.merge(cancelStyle) ?? cancelStyle,
      closeStyle: other.closeStyle?.merge(closeStyle) ?? closeStyle,
    );
  }

  /// Linearly interpolates between two styles.
  static ToastStyle? lerp(ToastStyle? a, ToastStyle? b, double t) {
    if (identical(a, b)) return a;
    final nearest = t < 0.5 ? a : b;
    return ToastStyle(
      backgroundColor: _lerpSet(
        a?.backgroundColor,
        b?.backgroundColor,
        t,
        Color.lerp,
      ),
      foregroundColor: _lerpSet(
        a?.foregroundColor,
        b?.foregroundColor,
        t,
        Color.lerp,
      ),
      descriptionColor: _lerpSet(
        a?.descriptionColor,
        b?.descriptionColor,
        t,
        Color.lerp,
      ),
      badgeColor: _lerpSet(a?.badgeColor, b?.badgeColor, t, Color.lerp),
      badgeForegroundColor: _lerpSet(
        a?.badgeForegroundColor,
        b?.badgeForegroundColor,
        t,
        Color.lerp,
      ),
      badgeShapes: nearest?.badgeShapes,
      badgeSize: _lerpSet(a?.badgeSize, b?.badgeSize, t, _lerpNum),
      radius: _lerpSet(a?.radius, b?.radius, t, Radius.lerp),
      connectedRadius: _lerpSet(
        a?.connectedRadius,
        b?.connectedRadius,
        t,
        Radius.lerp,
      ),
      glow: _lerpSet(a?.glow, b?.glow, t, _lerpNum),
      side: _lerpSet(
        a?.side,
        b?.side,
        t,
        (a, b, t) => BorderSide.lerp(a!, b!, t),
      ),
      elevation: _lerpSet(a?.elevation, b?.elevation, t, _lerpNum),
      shadowColor: _lerpSet(a?.shadowColor, b?.shadowColor, t, Color.lerp),
      shadows: _lerpSet(a?.shadows, b?.shadows, t, BoxShadow.lerpList),
      decoration: _lerpSet(a?.decoration, b?.decoration, t, Decoration.lerp),
      padding: _lerpSet(a?.padding, b?.padding, t, EdgeInsetsGeometry.lerp),
      titleTextStyle: _lerpSet(
        a?.titleTextStyle,
        b?.titleTextStyle,
        t,
        TextStyle.lerp,
      ),
      descriptionTextStyle: _lerpSet(
        a?.descriptionTextStyle,
        b?.descriptionTextStyle,
        t,
        TextStyle.lerp,
      ),
      actionStyle: ButtonStyle.lerp(a?.actionStyle, b?.actionStyle, t),
      cancelStyle: ButtonStyle.lerp(a?.cancelStyle, b?.cancelStyle, t),
      closeStyle: ButtonStyle.lerp(a?.closeStyle, b?.closeStyle, t),
    );
  }

  /// Interpolates only when both sides are set.
  ///
  /// An unset field means "inherit", so there is nothing to blend with; fading
  /// from transparent or zero would flash. It switches halfway instead.
  static T? _lerpSet<T>(
    T? a,
    T? b,
    double t,
    T? Function(T? a, T? b, double t) lerp,
  ) => a != null && b != null
      ? lerp(a, b, t)
      : t < 0.5
      ? a
      : b;

  static double? _lerpNum(double? a, double? b, double t) => a! + (b! - a) * t;

  List<Object?> get _props => [
    backgroundColor,
    foregroundColor,
    descriptionColor,
    badgeColor,
    badgeForegroundColor,
    badgeSize,
    radius,
    connectedRadius,
    glow,
    side,
    elevation,
    shadowColor,
    decoration,
    padding,
    titleTextStyle,
    descriptionTextStyle,
    actionStyle,
    cancelStyle,
    closeStyle,
  ];

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ToastStyle &&
          listEquals(other._props, _props) &&
          listEquals(other.badgeShapes, badgeShapes) &&
          listEquals(other.shadows, shadows);

  @override
  int get hashCode => Object.hash(
    Object.hashAll(_props),
    badgeShapes == null ? null : Object.hashAll(badgeShapes!),
    shadows == null ? null : Object.hashAll(shadows!),
  );

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(ColorProperty('backgroundColor', backgroundColor))
      ..add(ColorProperty('foregroundColor', foregroundColor))
      ..add(ColorProperty('descriptionColor', descriptionColor))
      ..add(ColorProperty('badgeColor', badgeColor))
      ..add(ColorProperty('badgeForegroundColor', badgeForegroundColor))
      ..add(IterableProperty<RoundedPolygon>('badgeShapes', badgeShapes))
      ..add(DiagnosticsProperty<Radius>('radius', radius))
      ..add(DoubleProperty('glow', glow))
      ..add(DiagnosticsProperty<BorderSide>('side', side))
      ..add(DoubleProperty('elevation', elevation))
      ..add(IterableProperty<BoxShadow>('shadows', shadows))
      ..add(DiagnosticsProperty<EdgeInsetsGeometry>('padding', padding));
  }
}

/// How a toast behaves.
///
/// Every field is optional and falls through in the same order as
/// [ToastStyle].
@immutable
class const ToastOptions({
  /// How long the toast stays. Defaults to 4 seconds.
  final Duration? duration,

  /// Whether the toast stays until it is dismissed.
  final bool? persist,

  /// Whether the user can swipe, cancel or close the toast. Defaults to true.
  ///
  /// Loading toasts can only be swiped or closed if this is set to true, while
  /// their cancel button shows unless it is false.
  final bool? dismissible,

  /// Whether to show a close button. Defaults to false.
  final bool? showCloseIcon,

  /// Whether the whole surface takes the colour of the toast's type.
  final bool? richColors,

  /// Whether to use the theme's inverse surface, as a snackbar does.
  final bool? invert,

  /// A single colour from which the surface, text, badge and buttons are
  /// derived.
  final Color? color,

  /// Whether to give haptic feedback. Defaults to false.
  final bool? haptics,

  /// Whether to draw the remaining time as a ring around the badge.
  final bool? showCountdown,

  /// Whether repeats of the same toast are counted on the existing one.
  final bool? groupDuplicates,

  /// Whether hovering or expanding the stack pauses the timer. Defaults to
  /// true.
  final bool? pauseOnHover,

  /// The directions the toast can be swiped away in.
  ///
  /// Defaults to the nearest edges. An empty set disables swiping.
  final Set<AxisDirection>? swipeDirections,

  /// Replaces the default icon.
  final Widget? icon,

  /// How the toast looks.
  final ToastStyle? style,
}) with Diagnosticable {
  /// Returns a copy with the given fields replaced.
  ToastOptions copyWith({
    Duration? duration,
    bool? persist,
    bool? dismissible,
    bool? showCloseIcon,
    bool? richColors,
    bool? invert,
    Color? color,
    bool? haptics,
    bool? showCountdown,
    bool? groupDuplicates,
    bool? pauseOnHover,
    Set<AxisDirection>? swipeDirections,
    Widget? icon,
    ToastStyle? style,
  }) => ToastOptions(
    duration: duration ?? this.duration,
    persist: persist ?? this.persist,
    dismissible: dismissible ?? this.dismissible,
    showCloseIcon: showCloseIcon ?? this.showCloseIcon,
    richColors: richColors ?? this.richColors,
    invert: invert ?? this.invert,
    color: color ?? this.color,
    haptics: haptics ?? this.haptics,
    showCountdown: showCountdown ?? this.showCountdown,
    groupDuplicates: groupDuplicates ?? this.groupDuplicates,
    pauseOnHover: pauseOnHover ?? this.pauseOnHover,
    swipeDirections: swipeDirections ?? this.swipeDirections,
    icon: icon ?? this.icon,
    style: style ?? this.style,
  );

  /// Returns these options with the fields set in [other] taking precedence.
  ToastOptions merge(ToastOptions? other) {
    if (other == null) return this;
    return copyWith(
      duration: other.duration,
      // A more specific duration cancels a more general `persist`.
      persist: other.persist ?? (other.duration == null ? null : false),
      dismissible: other.dismissible,
      showCloseIcon: other.showCloseIcon,
      richColors: other.richColors,
      invert: other.invert,
      color: other.color,
      haptics: other.haptics,
      showCountdown: other.showCountdown,
      groupDuplicates: other.groupDuplicates,
      pauseOnHover: other.pauseOnHover,
      swipeDirections: other.swipeDirections,
      icon: other.icon,
      style: style?.merge(other.style) ?? other.style,
    );
  }

  List<Object?> get _props => [
    duration,
    persist,
    dismissible,
    showCloseIcon,
    richColors,
    invert,
    color,
    haptics,
    showCountdown,
    groupDuplicates,
    pauseOnHover,
    icon,
    style,
  ];

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ToastOptions &&
          listEquals(other._props, _props) &&
          setEquals(other.swipeDirections, swipeDirections);

  @override
  int get hashCode => Object.hash(
    Object.hashAll(_props),
    swipeDirections == null ? null : Object.hashAllUnordered(swipeDirections!),
  );

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(DiagnosticsProperty<Duration>('duration', duration))
      ..add(DiagnosticsProperty<bool>('persist', persist))
      ..add(DiagnosticsProperty<bool>('dismissible', dismissible))
      ..add(DiagnosticsProperty<bool>('richColors', richColors))
      ..add(DiagnosticsProperty<bool>('invert', invert))
      ..add(ColorProperty('color', color))
      ..add(DiagnosticsProperty<ToastStyle>('style', style));
  }
}

/// An immutable description of a toast.
@immutable
class const ToastData({
  /// Identifies the toast. Showing another toast with the same id updates it.
  required final Object id,

  /// The kind of toast.
  final ToastType type = ToastType.normal,

  /// The main line of text.
  final String title = '',

  /// Shown instead of [title].
  final Widget? titleWidget,

  /// Supporting text below the title.
  final String? description,

  /// Shown instead of [description].
  final Widget? descriptionWidget,

  /// Any widget, shown below the text.
  final Widget? content,

  /// Any widget, shown after the text.
  final Widget? trailing,

  /// Builds the whole toast, replacing the standard layout.
  final ToastWidgetBuilder? builder,

  /// Whether a custom toast sits on the standard surface.
  final bool surface = false,

  /// The main button.
  final ToastAction? action,

  /// The secondary button.
  final ToastAction? cancel,

  /// Called when the toast is tapped, which also closes it.
  ///
  /// Ignored if there is a [builder].
  final VoidCallback? onTap,

  /// Behaviour and styling for this toast.
  final ToastOptions options = const ToastOptions(),

  /// Where the toast appears, if not at the toaster's position.
  final ToastPosition? position,

  /// The id of the `Toaster` that shows this toast.
  final String? toasterId,

  /// Progress from 0 to 1 for loading toasts, or null if indeterminate.
  final ValueListenable<double>? progress,

  /// Called once, when the toast closes.
  final ValueChanged<ToastClosedReason>? onClosed,

  /// How many times the toast was repeated, when duplicates are grouped.
  final int count = 1,

  /// Distinguishes separate toasts that reuse the same id over time.
  final int serial = 0,

  /// Increases every time the toast is updated.
  final int revision = 0,
}) with Diagnosticable {
  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(DiagnosticsProperty<Object>('id', id))
      ..add(EnumProperty('type', type))
      ..add(StringProperty('title', title))
      ..add(StringProperty('description', description, defaultValue: null))
      ..add(IntProperty('count', count, defaultValue: 1));
  }
}

/// Helpers shared within the package.
extension ToastDataInternals on ToastData {
  /// Whether the toast has parts that can't safely be merged with a repeat.
  bool get isGroupable =>
      type != ToastType.loading &&
      builder == null &&
      content == null &&
      trailing == null &&
      titleWidget == null &&
      descriptionWidget == null &&
      action == null &&
      cancel == null &&
      onTap == null &&
      onClosed == null;

  /// Whether this is a repeat of [other].
  bool repeats(ToastData other) =>
      other.isGroupable &&
      type == other.type &&
      title == other.title &&
      description == other.description &&
      toasterId == other.toasterId &&
      position == other.position;

  /// Returns a copy with bookkeeping fields replaced.
  ToastData stamped({required int serial, required int revision, int? count}) =>
      ToastData(
        id: id,
        type: type,
        title: title,
        titleWidget: titleWidget,
        description: description,
        descriptionWidget: descriptionWidget,
        content: content,
        trailing: trailing,
        builder: builder,
        surface: surface,
        action: action,
        cancel: cancel,
        onTap: onTap,
        options: options,
        position: position,
        toasterId: toasterId,
        progress: progress,
        onClosed: onClosed,
        count: count ?? this.count,
        serial: serial,
        revision: revision,
      );

  /// Returns this toast with unset fields taken from [old].
  ToastData over(ToastData old) => ToastData(
    id: id,
    type: type,
    title: title,
    titleWidget: titleWidget,
    description: description ?? old.description,
    descriptionWidget: descriptionWidget ?? old.descriptionWidget,
    content: content ?? old.content,
    trailing: trailing ?? old.trailing,
    builder: builder,
    surface: surface,
    action: action ?? old.action,
    cancel: cancel ?? old.cancel,
    onTap: onTap ?? old.onTap,
    options: old.options.merge(options),
    position: position ?? old.position,
    toasterId: toasterId ?? old.toasterId,
    progress: progress ?? old.progress,
    onClosed: onClosed ?? old.onClosed,
  );
}
