import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sonner/sonner.dart';
import 'package:sonner_example/demos.dart';
import 'package:sonner_example/main.dart';
import 'package:sonner_example/settings.dart';
import 'package:sonner_example/shell.dart';
import 'package:sonner_example/widgets/code_sheet.dart';
import 'package:sonner_example/widgets/demo_card.dart';

final _pages = {
  Destination.toasts: [...kinds, ...actions],
  Destination.futures: futures,
  Destination.style: styles,
};

Future<void> _pumpApp(
  WidgetTester tester, {
  double width = 360,
  double textScale = 1,
}) async {
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = Size(width, 800);
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);
  addTearDown(ToastController.instance.reset);
  await tester.pumpWidget(const ExampleApp());
  await tester.pumpAndSettle();
}

Future<void> _open(WidgetTester tester, Destination page) async {
  final bar = find.byType(NavigationBar);
  await tester.tap(
    find.descendant(
      of: bar.evaluate().isEmpty ? find.byType(NavigationRail) : bar,
      matching: find.byIcon(page.icon).hitTestable(),
    ),
  );
  await tester.pumpAndSettle();
}

/// Scrolls through the page, so that anything that overflows is laid out.
Future<void> _scrollThrough(WidgetTester tester) async {
  final list = find.byType(ListView).first;
  for (var i = 0; i < 12; i++) {
    await tester.drag(list, const Offset(0, -500), warnIfMissed: false);
    await tester.pump(const Duration(milliseconds: 100));
  }
  await tester.pumpAndSettle();
  expect(tester.takeException(), isNull);
}

Finder _card(Demo demo) => find.byWidgetPredicate(
  (widget) =>
      widget is BigDemoCard && widget.demo == demo ||
      widget is DemoTile && widget.demo == demo,
);

void main() {
  for (final width in [360.0, 700.0, 1200.0]) {
    testWidgets('every demo runs from its card at $width', (tester) async {
      await _pumpApp(tester, width: width);
      for (final MapEntry(key: page, value: demos) in _pages.entries) {
        if (page != .toasts) await _open(tester, page);
        for (final demo in demos) {
          final card = _card(demo);
          await tester.scrollUntilVisible(
            card,
            200,
            scrollable: find
                .descendant(
                  of: find.byType(ListView),
                  matching: find.byType(Scrollable),
                )
                .first,
          );
          await tester.ensureVisible(card);
          await tester.pumpAndSettle();
          final shown = toast.history.length;
          await tester.tap(
            find.descendant(of: card, matching: find.text(demo.label)),
          );
          await tester.pump();
          await tester.pump(const Duration(seconds: 1));
          expect(tester.takeException(), isNull, reason: demo.label);
          if (demo.label == 'Over a dialog') {
            await tester.tap(find.text('Close'));
          } else if (demo.label != 'Dismiss all') {
            expect(
              toast.history.length,
              greaterThan(shown),
              reason: demo.label,
            );
          }
          await tester.pump(const Duration(seconds: 5));
          toast.dismissAll();
          await tester.pump(const Duration(seconds: 5));
          toast.dismissAll();
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull, reason: demo.label);
        }
      }
    });
  }

  for (final width in [360.0, 599.0, 600.0, 700.0, 760.0, 840.0, 1200.0]) {
    for (final scale in [1.0, 1.3, 2.0]) {
      testWidgets('every page fits at $width with text at $scale', (
        tester,
      ) async {
        await _pumpApp(tester, width: width, textScale: scale);
        for (final page in Destination.values) {
          if (page != .toasts) await _open(tester, page);
          await _scrollThrough(tester);
        }
      });
    }
  }

  testWidgets('every page works right to left and in the dark', (tester) async {
    await _pumpApp(tester);
    await tester.tap(find.byTooltip('Dark theme'));
    await _open(tester, .playground);
    await tester.scrollUntilVisible(
      find.text('Right to left'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.text('Right to left'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Right to left'));
    await tester.pumpAndSettle();
    final context = tester.element(find.byType(NavigationBar));
    expect(Directionality.of(context), TextDirection.rtl);
    expect(Theme.brightnessOf(context), Brightness.dark);
    for (final page in Destination.values.reversed) {
      if (page != .playground) await _open(tester, page);
      await _scrollThrough(tester);
    }
  });

  testWidgets('a code sheet opens and runs its demo', (tester) async {
    await _pumpApp(tester);
    await tester.ensureVisible(find.byTooltip('Code for Info'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Code for Info'));
    await tester.pumpAndSettle();
    expect(find.byType(CodeBlock), findsOneWidget);
    await tester.tap(find.text('Try it'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(CodeBlock), findsNothing);
    expect(find.text('Version 2.0 is out'), findsOneWidget);
    toast.dismissAll();
    await tester.pumpAndSettle();
  });

  testWidgets('toasts stay clear of the navigation bar', (tester) async {
    await _pumpApp(tester);
    toast('Hello', persist: true);
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    expect(
      tester.getBottomLeft(find.text('Hello')).dy,
      lessThan(tester.getTopLeft(find.byType(NavigationBar)).dy),
    );
    // Its buttons still work.
    await _open(tester, .style);
    expect(find.text('Make it yours'), findsOneWidget);
    toast.dismissAll();
    await tester.pumpAndSettle();
  });

  testWidgets('settings change the toaster', (tester) async {
    await _pumpApp(tester, width: 1200);
    await _open(tester, .playground);
    await tester.tap(find.bySemanticsLabel('Top start'));
    await tester.pump();
    final toaster = tester.widget<Toaster>(find.byType(Toaster));
    expect(toaster.position, ToastPosition.topStart);
    expect(find.textContaining('position: .topStart'), findsOneWidget);
    toast.dismissAll();
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Reset everything'));
    await tester.pumpAndSettle();
    expect(find.textContaining('position:'), findsNothing);
  });

  test('code lists only what changed, and reset clears it', () {
    final settings = Settings();
    addTearDown(settings.dispose);
    final initial = settings.code;
    settings.update(
      () => settings
        ..maxVisible = 5
        ..richColors = true
        ..overshoot = 0.5,
    );
    expect(settings.code, contains('maxVisible: 5'));
    expect(settings.code, contains('richColors: true'));
    expect(settings.code, contains('overshoot: 0.5'));
    settings.reset();
    expect(settings.code, initial);
  });
}
