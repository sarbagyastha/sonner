import 'package:material_ui/material_ui.dart';

import 'morphing_shape.dart';

/// The colorful introduction at the top of a page.
class const PageBanner({
  super.key,
  required final String title,
  required final String text,

  /// The two large shapes in the background.
  required final (RoundedPolygon, RoundedPolygon) shapes,

  /// Shown above the title.
  final Widget? leading,

  /// Shown below the text.
  final Widget? action,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final colors = ColorScheme.of(context);
    final styles = TextTheme.of(context);
    final wide = MediaQuery.widthOf(context) >= 840;
    final size = wide ? 320.0 : 220.0;
    return ClipRRect(
      borderRadius: .circular(36),
      child: ColoredBox(
        color: colors.primaryContainer,
        child: Stack(
          children: [
            PositionedDirectional(
              end: -size * 0.2,
              top: -size * 0.35,
              child: MorphingShape(
                size: size,
                color: colors.primary.withValues(alpha: 0.16),
                shape: shapes.$1,
              ),
            ),
            // Short banners have no room for it beside the text.
            if (wide || action != null)
              PositionedDirectional(
                end: size * 0.35,
                bottom: -size * 0.55,
                child: MorphingShape(
                  size: size * 0.8,
                  color: colors.tertiaryContainer,
                  shape: shapes.$2,
                ),
              ),
            Padding(
              padding: .all(wide ? 40 : 24),
              child: Column(
                crossAxisAlignment: .stretch,
                children: [
                  if (leading != null) ...[
                    leading!,
                    const SizedBox(height: 16),
                  ],
                  Semantics(
                    header: true,
                    child: Text(
                      title,
                      style:
                          (wide
                                  ? styles.displayMediumEmphasized
                                  : styles.headlineLargeEmphasized)
                              ?.copyWith(
                                fontWeight: .w800,
                                letterSpacing: -0.5,
                                color: colors.onPrimaryContainer,
                              ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 520),
                    child: Text(
                      text,
                      style: styles.bodyLarge?.copyWith(
                        color: colors.onPrimaryContainer,
                      ),
                    ),
                  ),
                  if (action != null) ...[
                    const SizedBox(height: 20),
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: action,
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
