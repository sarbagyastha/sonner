import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

import 'models.dart';
import 'motion.dart';

/// App-wide defaults for toasts, set on [ThemeData.extensions].
///
/// ```dart
/// ThemeData(
///   extensions: [
///     ToasterThemeData(
///       style: ToastStyle(radius: .circular(20)),
///       motion: .standard,
///     ),
///   ],
/// )
/// ```
///
/// Everything is optional. Whatever isn't set comes from the app's own colours,
/// text and button themes.
@immutable
class const ToasterThemeData({
  /// The look of every toast.
  ///
  /// A background set here is the app's own toast surface, so it keeps the
  /// default [ToastStyle.glow].
  final ToastStyle? style,

  /// Added to [style] for neutral toasts.
  final ToastStyle? normalStyle,

  /// Added to [style] for success toasts.
  final ToastStyle? successStyle,

  /// Added to [style] for info toasts.
  final ToastStyle? infoStyle,

  /// Added to [style] for warning toasts.
  final ToastStyle? warningStyle,

  /// Added to [style] for error toasts.
  final ToastStyle? errorStyle,

  /// Added to [style] for loading toasts.
  final ToastStyle? loadingStyle,

  /// The behaviour of every toast.
  final ToastOptions? options,

  /// How toasts move. Defaults to [ToastMotion.expressive].
  final ToastMotion? motion,

  /// The width of toasts on wide layouts. Defaults to 356.
  final double? width,

  /// The gap between expanded toasts. Defaults to 6.
  final double? spacing,

  /// The space between toasts and the screen edges. Defaults to 24 per side.
  final EdgeInsetsGeometry? margin,

  /// Replaces [margin] on compact layouts. Defaults to 16 per side.
  final EdgeInsetsGeometry? compactMargin,

  /// The colour success toasts are derived from.
  ///
  /// This and the other status colours shift slightly towards the app's primary
  /// colour unless set here.
  final Color? successColor,

  /// The colour info toasts are derived from.
  final Color? infoColor,

  /// The colour warning toasts are derived from.
  final Color? warningColor,
}) extends ThemeExtension<ToasterThemeData> with DiagnosticableTreeMixin {
  /// The style added for toasts of the given [type].
  ToastStyle? styleFor(ToastType type) => switch (type) {
    .normal => normalStyle,
    .success => successStyle,
    .info => infoStyle,
    .warning => warningStyle,
    .error => errorStyle,
    .loading => loadingStyle,
  };

  @override
  ToasterThemeData copyWith({
    ToastStyle? style,
    ToastStyle? normalStyle,
    ToastStyle? successStyle,
    ToastStyle? infoStyle,
    ToastStyle? warningStyle,
    ToastStyle? errorStyle,
    ToastStyle? loadingStyle,
    ToastOptions? options,
    ToastMotion? motion,
    double? width,
    double? spacing,
    EdgeInsetsGeometry? margin,
    EdgeInsetsGeometry? compactMargin,
    Color? successColor,
    Color? infoColor,
    Color? warningColor,
  }) => ToasterThemeData(
    style: style ?? this.style,
    normalStyle: normalStyle ?? this.normalStyle,
    successStyle: successStyle ?? this.successStyle,
    infoStyle: infoStyle ?? this.infoStyle,
    warningStyle: warningStyle ?? this.warningStyle,
    errorStyle: errorStyle ?? this.errorStyle,
    loadingStyle: loadingStyle ?? this.loadingStyle,
    options: options ?? this.options,
    motion: motion ?? this.motion,
    width: width ?? this.width,
    spacing: spacing ?? this.spacing,
    margin: margin ?? this.margin,
    compactMargin: compactMargin ?? this.compactMargin,
    successColor: successColor ?? this.successColor,
    infoColor: infoColor ?? this.infoColor,
    warningColor: warningColor ?? this.warningColor,
  );

  @override
  ToasterThemeData lerp(ToasterThemeData? other, double t) {
    if (other == null || identical(this, other)) return this;
    final nearest = t < 0.5 ? this : other;
    double? number(double? a, double? b) =>
        a == null || b == null ? (t < 0.5 ? a : b) : lerpDouble(a, b, t);
    Color? color(Color? a, Color? b) =>
        a == null || b == null ? (t < 0.5 ? a : b) : Color.lerp(a, b, t);
    return ToasterThemeData(
      style: ToastStyle.lerp(style, other.style, t),
      normalStyle: ToastStyle.lerp(normalStyle, other.normalStyle, t),
      successStyle: ToastStyle.lerp(successStyle, other.successStyle, t),
      infoStyle: ToastStyle.lerp(infoStyle, other.infoStyle, t),
      warningStyle: ToastStyle.lerp(warningStyle, other.warningStyle, t),
      errorStyle: ToastStyle.lerp(errorStyle, other.errorStyle, t),
      loadingStyle: ToastStyle.lerp(loadingStyle, other.loadingStyle, t),
      options: nearest.options,
      motion: nearest.motion,
      width: number(width, other.width),
      spacing: number(spacing, other.spacing),
      margin: margin == null || other.margin == null
          ? nearest.margin
          : EdgeInsetsGeometry.lerp(margin, other.margin, t),
      compactMargin: compactMargin == null || other.compactMargin == null
          ? nearest.compactMargin
          : EdgeInsetsGeometry.lerp(compactMargin, other.compactMargin, t),
      successColor: color(successColor, other.successColor),
      infoColor: color(infoColor, other.infoColor),
      warningColor: color(warningColor, other.warningColor),
    );
  }

  List<Object?> get _props => [
    style,
    normalStyle,
    successStyle,
    infoStyle,
    warningStyle,
    errorStyle,
    loadingStyle,
    options,
    motion,
    width,
    spacing,
    margin,
    compactMargin,
    successColor,
    infoColor,
    warningColor,
  ];

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ToasterThemeData && listEquals(other._props, _props);

  @override
  int get hashCode => Object.hashAll(_props);

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(DiagnosticsProperty<ToastStyle>('style', style))
      ..add(DiagnosticsProperty<ToastOptions>('options', options))
      ..add(DiagnosticsProperty<ToastMotion>('motion', motion))
      ..add(DoubleProperty('width', width))
      ..add(DoubleProperty('spacing', spacing))
      ..add(DiagnosticsProperty<EdgeInsetsGeometry>('margin', margin));
  }
}

/// The colour of the light the badge of [style] casts on its surface.
///
/// Badges are dark on light surfaces, where their own colour would look like
/// dirt rather than light, so a brighter tone of the same hue is used there.
Color glowColorOf(ToastStyle style) {
  final badge = style.badgeColor!;
  if (style.backgroundColor!.computeLuminance() < 0.4) return badge;
  final hsl = HSLColor.fromColor(badge);
  return hsl
      .withLightness(math.max(hsl.lightness, 0.6))
      // Greys have no hue to bring out.
      .withSaturation(
        hsl.saturation < 0.08 ? hsl.saturation : math.max(hsl.saturation, 0.7),
      )
      .toColor();
}

/// A toast's look and behaviour with every level applied.
class const ResolvedToast({
  /// Behaviour, with all levels merged.
  required final ToastOptions options,

  /// Look, with all levels merged and every colour set.
  required final ToastStyle style,

  /// Whether the surface departs from the app's own surface colours, so that
  /// buttons must follow the toast rather than the app's theme.
  required final bool colored,
}) {
  /// How long the toast stays.
  Duration get duration => options.duration ?? const Duration(seconds: 4);

  /// Whether the user may dismiss the toast.
  bool get dismissible => options.dismissible ?? true;

  /// Whether the user may swipe or close a toast of the given [type].
  ///
  /// Loading toasts have to opt in, so that work isn't hidden by accident.
  bool isClosable(ToastType type) =>
      options.dismissible ?? type != ToastType.loading;
}

/// Resolves toasts against the app's theme, caching generated colours.
class ToastResolver({
  required final ThemeData theme,
  required final ToastOptions? toasterOptions,
  required final Map<ToastType, ToastOptions> typeOptions,
}) {
  /// The toast defaults found in [theme].
  late final ToasterThemeData toasterTheme =
      theme.extension<ToasterThemeData>() ?? const ToasterThemeData();

  static const _success = Color(0xFF2E7D32);
  static const _info = Color(0xFF0277BD);
  static const _warning = Color(0xFFF9A825);

  // Generating a scheme costs around a millisecond, too much to repeat.
  static final Map<(Color, Brightness, bool), ColorScheme> _schemes = {};

  static ColorScheme _scheme(
    Color seed,
    Brightness brightness, {
    bool vivid = false,
  }) {
    if (_schemes.length > 64) _schemes.clear();
    return _schemes[(seed, brightness, vivid)] ??= .fromSeed(
      seedColor: seed,
      brightness: brightness,
      dynamicSchemeVariant: vivid ? .fidelity : .tonalSpot,
    );
  }

  /// Turns [color]'s hue up to 8 degrees towards the app's primary colour.
  Color _harmonize(Color color) {
    final from = HSLColor.fromColor(color);
    final to = HSLColor.fromColor(theme.colorScheme.primary);
    if (to.saturation < 0.05) return color;
    final difference = (to.hue - from.hue + 540) % 360 - 180;
    final shift = (difference / 2).clamp(-8.0, 8.0);
    return from.withHue((from.hue + shift) % 360).toColor();
  }

  /// The strong and container colours that stand for [type].
  ({Color strong, Color onStrong, Color container, Color onContainer}) _roles(
    ToastType type,
    Brightness brightness,
  ) {
    final app = theme.colorScheme;
    if (type == .error && brightness == app.brightness) {
      return (
        strong: app.error,
        onStrong: app.onError,
        container: app.errorContainer,
        onContainer: app.onErrorContainer,
      );
    }
    final scheme = switch (type) {
      .success => _scheme(
        toasterTheme.successColor ?? _harmonize(_success),
        brightness,
      ),
      .info => _scheme(toasterTheme.infoColor ?? _harmonize(_info), brightness),
      .warning => _scheme(
        toasterTheme.warningColor ?? _harmonize(_warning),
        brightness,
      ),
      .error => _scheme(app.error, brightness),
      .normal || .loading =>
        brightness == app.brightness ? app : _scheme(app.primary, brightness),
    };
    if (type == .warning) {
      // Yellow turns brown at the tone other colours use, so keep it bright.
      final amber = toasterTheme.warningColor ?? _harmonize(_warning);
      return (
        strong: amber,
        onStrong: _bestOn(amber),
        container: scheme.primaryContainer,
        onContainer: scheme.onPrimaryContainer,
      );
    }
    return (
      strong: scheme.primary,
      onStrong: scheme.onPrimary,
      container: scheme.primaryContainer,
      onContainer: scheme.onPrimaryContainer,
    );
  }

  static List<RoundedPolygon> _shapes(ToastType type) => switch (type) {
    .normal => [MaterialShapes.softBoom, MaterialShapes.circle],
    .success => [MaterialShapes.circle, MaterialShapes.cookie9Sided],
    .info => [MaterialShapes.circle, MaterialShapes.clover4Leaf],
    .warning => [MaterialShapes.circle, MaterialShapes.triangle],
    .error => [MaterialShapes.circle, MaterialShapes.softBurst],
    .loading => const [],
  };

  /// Resolves the options and style of [data].
  ResolvedToast resolve(ToastData data) {
    final type = data.type;
    final extension = toasterTheme;
    final levels = <(ToastOptions?, ToastStyle?)>[
      (extension.options, extension.style),
      (null, extension.styleFor(type)),
      (toasterOptions, null),
      (typeOptions[type], null),
      (data.options, null),
    ];

    var options = const ToastOptions();
    for (final (level, _) in levels) {
      options = options.merge(level);
    }

    final app = theme.colorScheme;
    final invert = options.invert ?? false;
    final rich = options.richColors ?? false;
    final brightness = invert
        ? (app.brightness == .dark ? Brightness.light : Brightness.dark)
        : app.brightness;
    final roles = _roles(type, brightness);
    var colored = invert || rich;

    var style = ToastStyle(
      backgroundColor: rich
          ? roles.container
          : invert
          ? app.inverseSurface
          : app.surfaceContainerHigh,
      foregroundColor: rich
          ? roles.onContainer
          : invert
          ? app.onInverseSurface
          : app.onSurface,
      descriptionColor: rich
          ? roles.onContainer
          : invert
          ? app.onInverseSurface.withValues(alpha: 0.8)
          : app.onSurfaceVariant,
      badgeColor: roles.strong,
      badgeForegroundColor: roles.onStrong,
      badgeShapes: _shapes(type),
      badgeSize: 40,
      radius: const Radius.circular(28),
      connectedRadius: const Radius.circular(8),
      elevation: 3,
      padding: const EdgeInsetsDirectional.fromSTEB(12, 10, 16, 10),
    );

    // An exact background is left as it is, without any glow. The theme's is
    // the surface of every toast, and is lit like the default one.
    var exact = false;
    for (final (index, (level, extra)) in levels.indexed) {
      if (level?.color case final seed?) {
        final scheme = _scheme(seed, brightness, vivid: true);
        final container = scheme.primaryContainer;
        // A vivid container can be too close to its own "on" colour for text.
        final onContainer =
            _contrast(container, scheme.onPrimaryContainer) >= 4.5
            ? scheme.onPrimaryContainer
            : _bestOn(container);
        colored = true;
        exact = false;
        style = style.copyWith(
          backgroundColor: container,
          foregroundColor: onContainer,
          descriptionColor: onContainer,
          badgeColor: onContainer,
          badgeForegroundColor: container,
        );
      }
      for (final explicit in [extra, level?.style]) {
        if (explicit == null) continue;
        if (explicit.backgroundColor case final background?) {
          colored = true;
          exact = index > 0;
          final foreground = explicit.foregroundColor ?? _bestOn(background);
          style = style.copyWith(
            foregroundColor: foreground,
            descriptionColor: _soften(foreground, background),
          );
        } else if (explicit.foregroundColor case final foreground?) {
          style = style.copyWith(descriptionColor: foreground);
        }
        style = style.merge(explicit);
      }
    }
    style = style.copyWith(
      glow: style.glow ?? (exact ? 0 : _readableGlow(style)),
      shadowColor:
          style.shadowColor ??
          Color.lerp(
            app.shadow,
            colored ? style.backgroundColor : style.badgeColor,
            0.3,
          ),
    );
    return ResolvedToast(options: options, style: style, colored: colored);
  }

  /// The strongest glow, up to a soft tint, that text stays readable on.
  static double _readableGlow(ToastStyle style) {
    final background = style.backgroundColor!;
    final light = glowColorOf(style);
    final strongest = background.computeLuminance() < 0.4 ? 0.26 : 0.38;
    for (var glow = strongest; glow > 0.03; glow -= 0.04) {
      final lit = Color.alphaBlend(light.withValues(alpha: glow), background);
      final readable = [
        style.foregroundColor!,
        style.descriptionColor!,
      ].every((text) => _contrast(Color.alphaBlend(text, lit), lit) >= 4.5);
      if (readable) return glow;
    }
    return 0;
  }

  static double _contrast(Color a, Color b) {
    final (la, lb) = (a.computeLuminance(), b.computeLuminance());
    return la > lb ? (la + 0.05) / (lb + 0.05) : (lb + 0.05) / (la + 0.05);
  }

  /// Fades [text] a little where it stays readable on [background].
  static Color _soften(Color text, Color background) {
    final soft = text.withValues(alpha: 0.85);
    final contrast = _contrast(Color.alphaBlend(soft, background), background);
    return contrast >= 4.5 ? soft : text;
  }

  /// Black or white, whichever reads better.
  static Color _bestOn(Color background) {
    const black = Color(0xFF000000);
    const white = Color(0xFFFFFFFF);
    return _contrast(background, white) >= _contrast(background, black)
        ? white
        : black;
  }
}
