import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sonner/sonner.dart';
import 'package:sonner/src/theme.dart';

double contrast(Color a, Color b) {
  final (la, lb) = (a.computeLuminance(), b.computeLuminance());
  return la > lb ? (la + 0.05) / (lb + 0.05) : (lb + 0.05) / (la + 0.05);
}

ResolvedToast resolve(
  ThemeData theme, {
  ToastType type = .normal,
  ToastOptions options = const ToastOptions(),
  ToastOptions? toaster,
  Map<ToastType, ToastOptions> types = const {},
}) => ToastResolver(
  theme: theme,
  toasterOptions: toaster,
  typeOptions: types,
).resolve(ToastData(id: 1, type: type, options: options));

void main() {
  final light = ThemeData(colorScheme: .fromSeed(seedColor: Colors.teal));
  final dark = ThemeData(
    colorScheme: .fromSeed(seedColor: Colors.teal, brightness: .dark),
  );

  test('colours come from the app by default', () {
    for (final theme in [light, dark]) {
      final scheme = theme.colorScheme;
      final style = resolve(theme).style;
      expect(style.backgroundColor, scheme.surfaceContainerHigh);
      expect(style.foregroundColor, scheme.onSurface);
      expect(style.descriptionColor, scheme.onSurfaceVariant);
      expect(style.badgeColor, scheme.primary);
      final error = resolve(theme, type: .error).style;
      expect(error.badgeColor, scheme.error);
      final inverted = resolve(
        theme,
        options: const ToastOptions(invert: true),
      ).style;
      expect(inverted.backgroundColor, scheme.inverseSurface);
    }
  });

  test('each level wins over the one below, field by field', () {
    final theme = light.copyWith(
      extensions: const [
        ToasterThemeData(
          style: ToastStyle(elevation: 1, badgeSize: 10, padding: .zero),
          successStyle: ToastStyle(badgeSize: 20, radius: Radius.circular(2)),
        ),
      ],
    );
    final style = resolve(
      theme,
      type: .success,
      toaster: const ToastOptions(
        style: ToastStyle(radius: Radius.circular(3), elevation: 3),
      ),
      types: const {.success: ToastOptions(style: ToastStyle(elevation: 4))},
      options: const ToastOptions(
        style: ToastStyle(connectedRadius: Radius.circular(5)),
      ),
    ).style;
    expect(style.padding, EdgeInsets.zero);
    expect(style.badgeSize, 20);
    expect(style.radius, const Radius.circular(3));
    expect(style.elevation, 4);
    expect(style.connectedRadius, const Radius.circular(5));
    expect(style.foregroundColor, theme.colorScheme.onSurface);
  });

  test('colour precedence: style, then color, then richColors', () {
    const color = Color(0xFF9C27B0);
    final rich = resolve(
      light,
      type: .success,
      options: const ToastOptions(richColors: true),
    ).style;
    final seeded = resolve(
      light,
      type: .success,
      options: const ToastOptions(richColors: true, color: color),
    ).style;
    final exact = resolve(
      light,
      type: .success,
      options: const ToastOptions(
        richColors: true,
        color: color,
        style: ToastStyle(backgroundColor: Colors.black),
      ),
    ).style;
    expect(seeded.backgroundColor, isNot(rich.backgroundColor));
    expect(exact.backgroundColor, Colors.black);
    expect(exact.foregroundColor, Colors.white);
  });

  test('text stays readable on every generated colour', () {
    for (final theme in [light, dark]) {
      for (var hue = 0; hue < 360; hue += 15) {
        for (final (saturation, lightness) in [
          (1.0, 0.5),
          (0.6, 0.3),
          (0.5, 0.8),
          (0.0, 0.5),
        ]) {
          final color = HSLColor.fromAHSL(
            1,
            hue.toDouble(),
            saturation,
            lightness,
          ).toColor();
          for (final options in [
            ToastOptions(color: color),
            ToastOptions(style: ToastStyle(backgroundColor: color)),
          ]) {
            final style = resolve(theme, options: options).style;
            final description = Color.alphaBlend(
              style.descriptionColor!,
              style.backgroundColor!,
            );
            for (final text in [style.foregroundColor!, description]) {
              expect(
                contrast(text, style.backgroundColor!),
                greaterThanOrEqualTo(4.5),
                reason: '$color ${theme.brightness}',
              );
            }
          }
        }
      }
      for (final type in ToastType.values) {
        for (final options in [
          const ToastOptions(),
          const ToastOptions(richColors: true),
          const ToastOptions(invert: true),
        ]) {
          final style = resolve(theme, type: type, options: options).style;
          for (final (text, background) in [
            (style.foregroundColor!, style.backgroundColor!),
            (style.descriptionColor!, style.backgroundColor!),
            (style.badgeForegroundColor!, style.badgeColor!),
          ]) {
            expect(
              contrast(Color.alphaBlend(text, background), background),
              greaterThanOrEqualTo(4.5),
              reason: '$type ${theme.brightness}',
            );
          }
        }
      }
    }
  });

  test('text stays readable where the badge glows', () {
    for (final theme in [light, dark]) {
      for (final type in ToastType.values) {
        for (final options in [
          const ToastOptions(),
          const ToastOptions(richColors: true),
          const ToastOptions(invert: true),
          const ToastOptions(color: Colors.pink),
          const ToastOptions(style: ToastStyle(badgeColor: Colors.black)),
          const ToastOptions(style: ToastStyle(badgeColor: Colors.white)),
        ]) {
          final style = resolve(theme, type: type, options: options).style;
          final lit = Color.alphaBlend(
            glowColorOf(style).withValues(alpha: style.glow),
            style.backgroundColor!,
          );
          for (final text in [
            style.foregroundColor!,
            style.descriptionColor!,
          ]) {
            expect(
              contrast(Color.alphaBlend(text, lit), lit),
              greaterThanOrEqualTo(4.5),
              reason: '$type ${theme.brightness}',
            );
          }
        }
      }
      expect(resolve(theme).style.glow, greaterThan(0.1));
    }
  });

  test('a background for every toast keeps a readable glow', () {
    for (final (theme, background) in [
      (light, Colors.white),
      (dark, const Color(0xFF2F383E)),
    ]) {
      ToastStyle themed(ToasterThemeData toasterTheme, {ToastStyle? own}) =>
          resolve(
            theme.copyWith(extensions: [toasterTheme]),
            type: .success,
            options: ToastOptions(style: own),
          ).style;
      final surface = ToastStyle(backgroundColor: background);

      final style = themed(ToasterThemeData(style: surface));
      expect(style.backgroundColor, background);
      expect(style.glow, greaterThan(0.1));
      final lit = Color.alphaBlend(
        glowColorOf(style).withValues(alpha: style.glow),
        background,
      );
      expect(contrast(style.foregroundColor!, lit), greaterThanOrEqualTo(4.5));

      expect(themed(ToasterThemeData(style: surface), own: surface).glow, 0);
      expect(themed(ToasterThemeData(successStyle: surface)).glow, 0);
      expect(
        themed(
          ToasterThemeData(
            style: ToastStyle(backgroundColor: background, glow: 0),
          ),
        ).glow,
        0,
      );
    }
  });

  test('glow can be set, and leaves exact backgrounds alone', () {
    ToastStyle style(ToastStyle style) =>
        resolve(light, options: ToastOptions(style: style)).style;
    expect(style(const ToastStyle(backgroundColor: Colors.black)).glow, 0);
    expect(
      style(const ToastStyle(backgroundColor: Colors.black, glow: 0.5)).glow,
      0.5,
    );
    expect(style(const ToastStyle(glow: 0)).glow, 0);
    expect(
      ToastStyle.lerp(
        const ToastStyle(glow: 0.2),
        const ToastStyle(glow: 0.4),
        0.5,
      )!.glow,
      closeTo(0.3, 1e-9),
    );
  });

  test('theme data interpolates, including from unset values', () {
    const a = ToasterThemeData();
    const b = ToasterThemeData(width: 400, style: ToastStyle(elevation: 2));
    const c = ToasterThemeData(width: 300, style: ToastStyle(elevation: 4));
    expect(a.lerp(b, 0.25).width, isNull);
    expect(a.lerp(b, 0.75).style, const ToastStyle(elevation: 2));
    expect(b.lerp(c, 0.5).width, 350);
    expect(b.lerp(c, 0.5).style!.elevation, 3);
    expect(b.copyWith(), b);
  });

  testWidgets('follows live theme changes, fonts and button themes', (
    tester,
  ) async {
    final controller = ToastController();
    addTearDown(controller.dispose);
    Widget app(ThemeData theme) => MaterialApp(
      theme: theme.copyWith(
        textTheme: theme.textTheme.apply(fontFamily: 'Custom'),
        filledButtonTheme: const FilledButtonThemeData(
          style: ButtonStyle(
            backgroundColor: WidgetStatePropertyAll(Color(0xFF123456)),
          ),
        ),
      ),
      builder: (context, child) =>
          Toaster(controller: controller, child: child!),
      home: const SizedBox(),
    );
    await tester.pumpWidget(app(light));
    Toast(controller)(
      'Hello',
      persist: true,
      action: ToastAction(label: 'Go', onPressed: () {}),
    );
    await tester.pumpAndSettle();
    TextStyle title() =>
        tester.renderObject<RenderParagraph>(find.text('Hello')).text.style!;
    expect(title().color, light.colorScheme.onSurface);
    expect(title().fontFamily, 'Custom');
    final button = tester.widget<Material>(
      find.ancestor(of: find.text('Go'), matching: find.byType(Material)).first,
    );
    expect(button.color, const Color(0xFF123456));

    await tester.pumpWidget(app(dark));
    await tester.pumpAndSettle();
    expect(title().color, dark.colorScheme.onSurface);
    controller.reset();
    await tester.pumpAndSettle();
  });

  testWidgets('Toaster.theme replaces the app theme', (tester) async {
    final controller = ToastController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: light,
        builder: (context, child) =>
            Toaster(controller: controller, theme: dark, child: child!),
        home: const SizedBox(),
      ),
    );
    Toast(controller)('Hello', persist: true);
    await tester.pumpAndSettle();
    expect(
      tester
          .renderObject<RenderParagraph>(find.text('Hello'))
          .text
          .style!
          .color,
      dark.colorScheme.onSurface,
    );
    controller.reset();
    await tester.pumpAndSettle();
  });
}
