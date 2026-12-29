import 'package:material_ui/material_ui.dart';

import '../demos.dart';
import '../theme.dart';
import 'code_sheet.dart';
import 'morphing_shape.dart';

/// Lays [children] out in rows of equal height.
class const CardGrid({
  super.key,
  required final int columns,
  required final double gap,
  required final List<Widget> children,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Column(
    spacing: gap,
    children: [
      for (var start = 0; start < children.length; start += columns)
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: .stretch,
            spacing: gap,
            children: [
              for (var i = start; i < start + columns; i++)
                Expanded(
                  child: i < children.length
                      ? children[i]
                      : const SizedBox.shrink(),
                ),
            ],
          ),
        ),
    ],
  );
}

/// Squeezes its corners while pressed and tells [builder] about it.
class const _Pressable({
  required final VoidCallback onTap,
  required final Color color,
  required final BorderRadius radius,
  required final Widget Function(BuildContext context, bool active) builder,
}) extends StatefulWidget {
  @override
  State<_Pressable> createState() => _PressableState();
}

class _PressableState extends State<_Pressable> {
  bool _pressed = false;
  bool _hovered = false;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<BorderRadius?>(
    tween: BorderRadiusTween(end: _pressed ? .circular(12) : widget.radius),
    duration: MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 200),
    curve: Easing.emphasizedDecelerate,
    builder: (context, radius, child) => Material(
      color: widget.color,
      borderRadius: radius,
      clipBehavior: .antiAlias,
      child: child,
    ),
    child: InkWell(
      onTap: widget.onTap,
      onHover: (value) => setState(() => _hovered = value),
      onHighlightChanged: (value) => setState(() => _pressed = value),
      child: widget.builder(context, _pressed || _hovered),
    ),
  );
}

class const _CodeButton({required final Demo demo, final Color? color})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: 'Code for ${demo.label}',
    onPressed: () => showCode(context, demo),
    color: color,
    icon: const Icon(Icons.code_rounded),
  );
}

/// A tall, colorful card for the most important demos.
class const BigDemoCard({super.key, required final Demo demo})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final text = TextTheme.of(context);
    final colors = switch (demo.color) {
      final color? => schemeFrom(color, Theme.brightnessOf(context)),
      null => ColorScheme.of(context),
    };
    return _Pressable(
      onTap: () => demo.run(context),
      color: colors.primaryContainer,
      radius: .circular(32),
      builder: (context, active) => Padding(
        padding: const .fromLTRB(16, 16, 16, 20),
        child: Column(
          crossAxisAlignment: .start,
          children: [
            Row(
              crossAxisAlignment: .start,
              mainAxisAlignment: .spaceBetween,
              children: [
                MorphingShape(
                  size: 72,
                  color: colors.primary,
                  shape: active ? _pressedShape(demo) : demo.shape,
                  child: Icon(demo.icon, size: 32, color: colors.onPrimary),
                ),
                _CodeButton(demo: demo, color: colors.onPrimaryContainer),
              ],
            ),
            const SizedBox(height: 20),
            Text(
              demo.label,
              style: text.titleLargeEmphasized?.copyWith(
                fontWeight: .w700,
                color: colors.onPrimaryContainer,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              demo.description,
              style: text.bodyMedium?.copyWith(
                color: colors.onPrimaryContainer,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A compact row for everything else.
class const DemoTile({
  super.key,
  required final Demo demo,
  required final BorderRadius radius,

  /// Decides the badge's color.
  required final int index,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final text = TextTheme.of(context);
    final colors = ColorScheme.of(context);
    final (background, foreground) = switch (index % 3) {
      0 => (colors.primary, colors.onPrimary),
      1 => (colors.tertiary, colors.onTertiary),
      _ => (colors.secondary, colors.onSecondary),
    };
    return _Pressable(
      onTap: () => demo.run(context),
      color: colors.surfaceContainer,
      radius: radius,
      builder: (context, active) => Padding(
        padding: const .fromSTEB(16, 14, 8, 14),
        child: Row(
          children: [
            MorphingShape(
              size: 52,
              color: background,
              shape: active ? _pressedShape(demo) : demo.shape,
              child: Icon(demo.icon, color: foreground),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                mainAxisAlignment: .center,
                crossAxisAlignment: .start,
                children: [
                  Text(demo.label, style: text.titleMediumEmphasized),
                  Text(
                    demo.description,
                    style: text.bodyMedium?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            _CodeButton(demo: demo, color: colors.onSurfaceVariant),
          ],
        ),
      ),
    );
  }
}

RoundedPolygon _pressedShape(Demo demo) =>
    demo.shape == MaterialShapes.circle || demo.shape == MaterialShapes.sunny
    ? MaterialShapes.cookie6Sided
    : MaterialShapes.circle;
