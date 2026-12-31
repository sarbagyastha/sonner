import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sonner/sonner.dart';
import 'package:sonner/src/buttons.dart';
import 'package:sonner/src/shape_badge.dart';
import 'package:sonner/src/toast_card.dart';

late ToastController controller;
late Toast toast;

const wide = Size(1000, 800);
const compact = Size(400, 800);

Future<void> pumpApp(
  WidgetTester tester, {
  Toaster Function(Widget child)? toaster,
  Widget home = const SizedBox.expand(),
  ThemeData? theme,
  Size size = wide,
  TextDirection direction = .ltr,
  MediaQueryData Function(MediaQueryData data)? media,
}) async {
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = size;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: theme,
      themeAnimationDuration: .zero,
      builder: (context, child) => MediaQuery(
        data: media?.call(MediaQuery.of(context)) ?? MediaQuery.of(context),
        child: Directionality(
          textDirection: direction,
          child:
              toaster?.call(child!) ??
              Toaster(controller: controller, child: child!),
        ),
      ),
      home: Scaffold(body: home),
    ),
  );
}

/// Pumps long enough for springs to rest, without running out the timers.
Future<void> settle(WidgetTester tester) async {
  await tester.pump();
  for (var i = 0; i < 80; i++) {
    await tester.pump(const Duration(milliseconds: 16));
  }
}

Rect surfaceOf(WidgetTester tester, String title) {
  final card = find.ancestor(
    of: find.text(title),
    matching: find.byType(ToastCard),
  );
  return tester.getRect(card);
}

Future<TestGesture> hover(WidgetTester tester, Offset position) async {
  final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
  await mouse.addPointer(location: const Offset(1, 1));
  addTearDown(mouse.removePointer);
  await mouse.moveTo(position);
  await tester.pump();
  return mouse;
}

void main() {
  setUp(() {
    controller = ToastController(
      clock: () => TestWidgetsFlutterBinding.instance.clock.now(),
    );
    toast = Toast(controller);
  });

  group('time', () {
    testWidgets('closes after the duration', (tester) async {
      await pumpApp(tester);
      ToastClosedReason? reason;
      toast('Hello', onClosed: (value) => reason = value);
      await tester.pump();
      expect(find.text('Hello'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 3900));
      expect(reason, isNull);
      await tester.pump(const Duration(milliseconds: 200));
      expect(reason, ToastClosedReason.timeout);
      await tester.pumpAndSettle();
      expect(find.text('Hello'), findsNothing);
    });

    testWidgets('loading and persistent toasts stay', (tester) async {
      await pumpApp(tester);
      toast.loading('Busy');
      toast('Sticky', persist: true);
      await tester.pump();
      await tester.pump(const Duration(minutes: 5));
      expect(controller.active, hasLength(2));
      controller.reset();
      await tester.pumpAndSettle();
    });

    testWidgets('hovering pauses and keeps the time left', (tester) async {
      await pumpApp(tester);
      toast('Hello');
      await settle(tester);
      await tester.pump(const Duration(milliseconds: 1700)); // ~3 s in.
      final mouse = await hover(tester, surfaceOf(tester, 'Hello').center);
      await tester.pump(const Duration(seconds: 20));
      expect(controller.active, hasLength(1));
      await mouse.moveTo(const Offset(1, 1));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 700));
      expect(controller.active, hasLength(1));
      await tester.pump(const Duration(milliseconds: 500));
      expect(controller.active, isEmpty);
      await tester.pumpAndSettle();
    });

    testWidgets('pauseOnHover can be turned off', (tester) async {
      await pumpApp(tester);
      toast('Hello', options: const ToastOptions(pauseOnHover: false));
      await settle(tester);
      await hover(tester, surfaceOf(tester, 'Hello').center);
      await tester.pump(const Duration(seconds: 4));
      expect(controller.active, isEmpty);
      await tester.pumpAndSettle();
    });

    testWidgets('pauses while the app is hidden', (tester) async {
      await pumpApp(tester);
      toast('Hello');
      await tester.pump();
      for (final state in [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
      // Frames are off while hidden, so build by hand.
      tester.binding.scheduleForcedFrame();
      await tester.pump();
      await tester.pump(const Duration(seconds: 30));
      expect(controller.active, hasLength(1));
      for (final state in [
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
      await tester.pump();
      await tester.pump(const Duration(seconds: 5));
      expect(controller.active, isEmpty);
      await tester.pumpAndSettle();
    });

    testWidgets('updating restarts the timer', (tester) async {
      await pumpApp(tester);
      toast('One', id: 'x');
      await tester.pump();
      await tester.pump(const Duration(seconds: 3));
      toast('Two', id: 'x');
      await tester.pump();
      await tester.pump(const Duration(seconds: 3));
      expect(find.text('Two'), findsOneWidget);
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      expect(find.text('Two'), findsNothing);
    });

    testWidgets('actions wait for people using a screen reader', (
      tester,
    ) async {
      await pumpApp(
        tester,
        media: (data) => data.copyWith(accessibleNavigation: true),
      );
      toast(
        'Hello',
        action: ToastAction(label: 'Undo', onPressed: () {}),
      );
      toast('Plain');
      await tester.pump();
      await tester.pump(const Duration(seconds: 10));
      expect(controller.active.single.title, 'Hello');
      controller.reset();
      await tester.pumpAndSettle();
    });
  });

  group('never blocks the app', () {
    testWidgets('taps, scrolling and typing work around toasts', (
      tester,
    ) async {
      var taps = 0;
      final scroll = ScrollController();
      addTearDown(scroll.dispose);
      await pumpApp(
        tester,
        home: ListView(
          controller: scroll,
          children: [
            const TextField(),
            FilledButton(onPressed: () => taps++, child: const Text('App')),
            const SizedBox(height: 3000),
          ],
        ),
      );
      toast('One', persist: true);
      toast('Two', persist: true);
      await settle(tester);

      await tester.tap(find.text('App'));
      expect(taps, 1);
      await tester.enterText(find.byType(TextField), 'typed');
      expect(find.text('typed'), findsOneWidget);
      // Right beside the toast, on the same row.
      final rect = surfaceOf(tester, 'Two');
      await tester.dragFrom(
        rect.centerLeft - const Offset(20, 0),
        const Offset(0, -200),
      );
      await tester.pump();
      expect(scroll.offset, greaterThan(0));
      expect(controller.active, hasLength(2));
      controller.reset();
      await tester.pumpAndSettle();
    });

    testWidgets('a toast stays above dialogs, which stay usable', (
      tester,
    ) async {
      await pumpApp(tester);
      final context = tester.element(find.byType(Scaffold));
      var undone = false;
      toast(
        'Hello',
        persist: true,
        action: ToastAction(label: 'Undo', onPressed: () => undone = true),
      );
      showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('OK'),
            ),
          ],
        ),
      ).ignore();
      await settle(tester);
      await tester.tap(find.text('Undo'));
      expect(undone, isTrue);
      await tester.pumpAndSettle();
      expect(find.text('OK'), findsOneWidget);
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(find.text('OK'), findsNothing);
    });

    testWidgets('showing toasts never rebuilds the app', (tester) async {
      var builds = 0;
      await pumpApp(
        tester,
        home: Builder(
          builder: (context) {
            builds++;
            return const SizedBox();
          },
        ),
      );
      expect(builds, 1);
      toast('One');
      toast.success('Two');
      await settle(tester);
      controller.dismissAll();
      await tester.pumpAndSettle();
      expect(builds, 1);
    });
  });

  group('swiping', () {
    Future<void> show(WidgetTester tester, [ToastOptions? options]) async {
      toast('Hello', persist: true, options: options);
      await settle(tester);
    }

    testWidgets('past the threshold dismisses', (tester) async {
      await pumpApp(tester);
      ToastClosedReason? reason;
      toast('Hello', persist: true, onClosed: (value) => reason = value);
      await settle(tester);
      await tester.timedDrag(
        find.text('Hello'),
        const Offset(120, 0),
        const Duration(seconds: 1),
      );
      expect(reason, ToastClosedReason.swipe);
      await tester.pumpAndSettle();
      expect(find.text('Hello'), findsNothing);
    });

    testWidgets('a short slow swipe springs back', (tester) async {
      await pumpApp(tester);
      await show(tester);
      final before = surfaceOf(tester, 'Hello');
      await tester.timedDrag(
        find.text('Hello'),
        const Offset(40, 0),
        const Duration(seconds: 1),
      );
      await settle(tester);
      expect(controller.active, hasLength(1));
      expect(surfaceOf(tester, 'Hello').left, closeTo(before.left, 0.5));
      controller.reset();
      await tester.pumpAndSettle();
    });

    testWidgets('a short quick flick dismisses', (tester) async {
      await pumpApp(tester);
      await show(tester);
      await tester.fling(find.text('Hello'), const Offset(40, 0), 1200);
      expect(controller.active, isEmpty);
      await tester.pumpAndSettle();
    });

    testWidgets('blocked directions resist', (tester) async {
      await pumpApp(tester);
      await show(tester);
      final before = surfaceOf(tester, 'Hello').left;
      final finger = await tester.startGesture(
        tester.getCenter(find.text('Hello')),
      );
      for (var i = 0; i < 20; i++) {
        await finger.moveBy(const Offset(-10, 0));
      }
      await tester.pump();
      final moved = before - surfaceOf(tester, 'Hello').left;
      expect(moved, inExclusiveRange(1, 20));
      await finger.up();
      await settle(tester);
      expect(controller.active, hasLength(1));
      controller.reset();
      await tester.pumpAndSettle();
    });

    testWidgets('custom, empty and non-dismissible directions', (tester) async {
      await pumpApp(tester);
      for (final (options, offset, leaves) in [
        (
          const ToastOptions(swipeDirections: {AxisDirection.up}),
          const Offset(0, -120),
          true,
        ),
        (const ToastOptions(swipeDirections: {}), const Offset(120, 0), false),
        (const ToastOptions(dismissible: false), const Offset(120, 0), false),
      ]) {
        await show(tester, options);
        await tester.drag(find.text('Hello'), offset);
        expect(controller.active, hasLength(leaves ? 0 : 1));
        controller.reset();
        await tester.pumpAndSettle();
      }
    });
  });

  group('stack', () {
    testWidgets('only the newest are visible', (tester) async {
      await pumpApp(tester);
      for (var i = 0; i < 30; i++) {
        toast('Toast $i', persist: true);
      }
      await settle(tester);
      // One more than visible is kept ready behind the others.
      expect(find.byType(ToastCard), findsNWidgets(4));
      expect(find.text('Toast 29'), findsOneWidget);
      expect(find.text('Toast 25'), findsNothing);
      controller.reset();
      await tester.pumpAndSettle();
      expect(find.byType(ToastCard), findsNothing);
    });

    testWidgets('older toasts move back steadily behind a new one', (
      tester,
    ) async {
      await pumpApp(tester);
      toast('Old', persist: true);
      await settle(tester);
      final old = tester.widget<ToastCard>(find.byType(ToastCard)).entry;
      toast('New', persist: true);
      await tester.pump();
      var scale = old.placement.scale;
      var distance = old.placement.distance;
      var content = old.surface.value.content;
      for (var i = 0; i < 60; i++) {
        await tester.pump(const Duration(milliseconds: 16));
        final next = old.surface.value.content;
        // Never bounces, and never loses its content in a few frames.
        expect(old.placement.scale, lessThanOrEqualTo(scale));
        expect(old.placement.distance, greaterThanOrEqualTo(distance));
        expect(content - next, inInclusiveRange(0, 0.15));
        scale = old.placement.scale;
        distance = old.placement.distance;
        content = next;
      }
      expect(scale, closeTo(0.95, 0.001));
      expect(content, closeTo(0, 0.001));
      controller.reset();
      await tester.pumpAndSettle();
    });

    testWidgets('older toasts leave behind the newest', (tester) async {
      await pumpApp(tester);
      for (final title in ['Oldest', 'Old', 'New']) {
        toast(title, id: title, persist: true);
      }
      await settle(tester);
      final cards = tester.widgetList<ToastCard>(find.byType(ToastCard));
      final [oldest, old, newest] = [for (final card in cards) card.entry];
      final width = old.surface.value.rect.width;
      toast.dismiss('Old');
      await tester.pump();
      var distance = old.placement.distance;
      var behind = oldest.placement.distance;
      while (old.placement.opacity > 0.02) {
        await tester.pump(const Duration(milliseconds: 16));
        // Never pokes out on the other side, nor shrinks into a seed.
        expect(old.placement.distance, inInclusiveRange(0, distance));
        expect(old.surface.value.rect.width, width);
        expect(oldest.placement.distance, lessThanOrEqualTo(behind));
        expect(newest.placement.distance, 0);
        distance = old.placement.distance;
        behind = oldest.placement.distance;
      }
      await tester.pumpAndSettle();
      expect(find.text('Old'), findsNothing);
      controller.reset();
      await tester.pumpAndSettle();
    });

    testWidgets('hidden toasts still time out', (tester) async {
      await pumpApp(tester);
      for (var i = 0; i < 10; i++) {
        toast('Toast $i');
      }
      await tester.pump();
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      expect(controller.active, isEmpty);
    });

    testWidgets('expands on hover without gaps losing the pointer', (
      tester,
    ) async {
      await pumpApp(tester);
      toast('One', persist: true);
      toast('Two', persist: true);
      await settle(tester);
      expect(
        surfaceOf(tester, 'One').overlaps(surfaceOf(tester, 'Two')),
        isTrue,
      );
      final mouse = await hover(tester, surfaceOf(tester, 'Two').center);
      await settle(tester);
      final (one, two) = (surfaceOf(tester, 'One'), surfaceOf(tester, 'Two'));
      expect(two.top - one.bottom, closeTo(6, 0.1));
      await mouse.moveTo(Offset(two.center.dx, two.top - 3));
      await settle(tester);
      expect(surfaceOf(tester, 'One').top, closeTo(one.top, 0.1));
      await mouse.moveTo(const Offset(1, 1));
      await settle(tester);
      expect(surfaceOf(tester, 'One').top, greaterThan(one.top + 20));
      controller.reset();
      await tester.pumpAndSettle();
    });

    testWidgets('tapping expands and tapping outside collapses', (
      tester,
    ) async {
      await pumpApp(tester, size: compact);
      toast('One', persist: true);
      toast('Two', persist: true);
      await settle(tester);
      final collapsed = surfaceOf(tester, 'One').top;
      await tester.tap(find.text('Two'));
      await settle(tester);
      expect(surfaceOf(tester, 'One').top, lessThan(collapsed - 20));
      await tester.tapAt(const Offset(20, 20));
      await settle(tester);
      expect(surfaceOf(tester, 'One').top, closeTo(collapsed, 0.5));
      controller.reset();
      await tester.pumpAndSettle();
    });

    testWidgets('moves without rebuilding or laying out content', (
      tester,
    ) async {
      await pumpApp(tester);
      var builds = 0;
      var layouts = 0;
      toast.custom(
        (context, handle) => Builder(
          builder: (context) {
            builds++;
            return LayoutBuilder(
              builder: (context, constraints) {
                layouts++;
                return const SizedBox(height: 60);
              },
            );
          },
        ),
        options: const ToastOptions(persist: true),
      );
      toast('Two', persist: true);
      await settle(tester);
      final before = (builds, layouts);
      controller.dismiss(2);
      await tester.pump();
      final started = (builds, layouts);
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect((builds, layouts), started);
      expect(before.$1, greaterThan(0));
      controller.reset();
      await tester.pumpAndSettle();
    });

    testWidgets('no frames are scheduled once at rest', (tester) async {
      await pumpApp(tester);
      toast.success('Hello', persist: true);
      toast('Two', persist: true);
      await settle(tester);
      await tester.pump(const Duration(seconds: 1));
      await tester.pump();
      expect(tester.binding.hasScheduledFrame, isFalse);
      controller.reset();
      await tester.pumpAndSettle();
    });

    testWidgets('survives rapid adding, hovering and dismissing', (
      tester,
    ) async {
      await pumpApp(tester);
      final mouse = await hover(tester, const Offset(850, 730));
      for (var i = 0; i < 40; i++) {
        toast.success('Toast $i', description: i.isEven ? 'More\nlines' : null);
        if (i % 3 == 0) controller.dismiss(controller.active.first.id);
        if (i % 5 == 0) {
          await mouse.moveTo(Offset(i % 2 == 0 ? 1 : 850, 730));
        }
        await tester.pump(const Duration(milliseconds: 24));
      }
      controller.dismissAll();
      await tester.pumpAndSettle();
      expect(find.byType(ToastCard), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });

  group('position', () {
    for (final position in ToastPosition.values) {
      for (final direction in TextDirection.values) {
        testWidgets('$position in ${direction.name}', (tester) async {
          await pumpApp(
            tester,
            direction: direction,
            toaster: (child) => Toaster(
              controller: controller,
              position: position,
              child: child,
            ),
          );
          toast('Hello', persist: true);
          await settle(tester);
          final rect = surfaceOf(tester, 'Hello');
          expect(rect.width, 356);
          expect(
            position.isTop ? rect.top : wide.height - rect.bottom,
            closeTo(24, 0.5),
          );
          final x = position.alignment.resolve(direction).x;
          expect(
            rect.left,
            closeTo(24 + (wide.width - 48 - 356) * (x + 1) / 2, 0.5),
          );
          controller.reset();
          await tester.pumpAndSettle();
        });
      }
    }

    testWidgets('fills compact layouts and clears the keyboard', (
      tester,
    ) async {
      await pumpApp(
        tester,
        size: compact,
        media: (data) =>
            data.copyWith(viewInsets: const EdgeInsets.only(bottom: 300)),
      );
      toast('Hello', persist: true);
      await settle(tester);
      final rect = surfaceOf(tester, 'Hello');
      expect(rect.width, 400 - 32);
      expect(rect.bottom, closeTo(800 - 300 - 16, 0.5));
      controller.reset();
      await tester.pumpAndSettle();
    });

    testWidgets('toasts can choose their own position and toaster', (
      tester,
    ) async {
      final other = ToastController();
      await pumpApp(
        tester,
        toaster: (child) => Toaster(
          controller: controller,
          child: Toaster(
            controller: controller,
            id: 'second',
            position: .topStart,
            child: child,
          ),
        ),
      );
      toast('Own', persist: true, position: .topCenter);
      toast('Second', persist: true, toasterId: 'second');
      Toast(other)('Elsewhere');
      await settle(tester);
      expect(surfaceOf(tester, 'Own').center.dx, closeTo(500, 0.5));
      expect(surfaceOf(tester, 'Second').left, closeTo(24, 0.5));
      expect(find.text('Elsewhere'), findsNothing);
      controller.reset();
      await tester.pumpAndSettle();
      other.dispose();
    });
  });

  group('buttons', () {
    testWidgets('action closes unless told not to', (tester) async {
      await pumpApp(tester);
      final reasons = <ToastClosedReason>[];
      var presses = 0;
      for (final stays in [true, false]) {
        toast(
          'Hello',
          persist: true,
          onClosed: reasons.add,
          action: ToastAction(
            label: 'Go',
            onPressed: () => presses++,
            dismissOnPressed: !stays,
          ),
        );
        await settle(tester);
        await tester.tap(find.text('Go'));
        await settle(tester);
        expect(controller.active, hasLength(stays ? 1 : 0));
        controller.reset();
        await tester.pumpAndSettle();
      }
      expect(presses, 2);
      expect(reasons, [ToastClosedReason.action]);
    });

    testWidgets('close button', (tester) async {
      await pumpApp(tester);
      ToastClosedReason? reason;
      toast(
        'Hello',
        persist: true,
        showCloseIcon: true,
        onClosed: (value) => reason = value,
      );
      await settle(tester);
      await tester.tap(find.byTooltip('Close'));
      expect(reason, ToastClosedReason.closeButton);
      await tester.pumpAndSettle();
    });
  });

  group('tapping', () {
    for (final kind in [PointerDeviceKind.touch, PointerDeviceKind.mouse]) {
      testWidgets('runs onTap once and closes, by ${kind.name}', (
        tester,
      ) async {
        await pumpApp(tester);
        var taps = 0;
        final reasons = <ToastClosedReason>[];
        toast('Hello', onTap: () => taps++, onClosed: reasons.add);
        await settle(tester);
        final corner = surfaceOf(tester, 'Hello').bottomRight;
        await tester.tapAt(corner - const Offset(24, 8), kind: kind);
        await tester.pumpAndSettle();
        expect(taps, 1);
        expect(reasons, [ToastClosedReason.tap]);
      });
    }

    testWidgets('leaves buttons and swipes alone', (tester) async {
      await pumpApp(tester);
      var taps = 0;
      final reasons = <ToastClosedReason>[];
      void show() => toast(
        'Hello',
        onTap: () => taps++,
        onClosed: reasons.add,
        action: ToastAction(label: 'Go', onPressed: () {}),
      );
      show();
      await settle(tester);
      await tester.tap(find.text('Go'));
      await tester.pumpAndSettle();
      show();
      await settle(tester);
      await tester.drag(find.text('Hello'), const Offset(120, 0));
      await tester.pumpAndSettle();
      expect(taps, 0);
      expect(reasons, [ToastClosedReason.action, ToastClosedReason.swipe]);
    });

    testWidgets('a covered toast spreads the stack out first', (tester) async {
      await pumpApp(tester);
      final taps = <String>[];
      for (final title in ['old', 'new']) {
        toast(title, persist: true, onTap: () => taps.add(title));
      }
      await settle(tester);
      final front = surfaceOf(tester, 'new');
      await tester.tapAt(front.topCenter - const Offset(0, 5));
      await settle(tester);
      expect(taps, isEmpty);
      expect(surfaceOf(tester, 'old').bottom, lessThanOrEqualTo(front.top));
      await tester.tap(find.text('old'));
      await settle(tester);
      expect(taps, ['old']);
      await tester.tap(find.text('new'));
      await tester.pumpAndSettle();
      expect(taps, ['old', 'new']);
    });

    testWidgets('works from the keyboard', (tester) async {
      await pumpApp(tester);
      var taps = 0;
      toast('Hello', persist: true, onTap: () => taps++);
      await settle(tester);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.altLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyT);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.altLeft);
      await tester.pump();
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(taps, 1);
      expect(controller.active, isEmpty);
    });

    testWidgets('is one labelled button to screen readers, and waits', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await pumpApp(
        tester,
        media: (data) => data.copyWith(accessibleNavigation: true),
      );
      var taps = 0;
      toast(
        'Hello',
        description: 'There',
        onTap: () => taps++,
        action: ToastAction(label: 'Go', onPressed: () {}),
      );
      toast('Plain', onTap: () {});
      controller.dismiss(controller.active.last.id);
      await settle(tester);
      final node = find.semantics.byLabel('Hello\nThere');
      expect(node, findsOne);
      expect(
        node.evaluate().single,
        isSemantics(isButton: true, hasTapAction: true),
      );
      expect(find.semantics.byLabel('Go'), findsOne);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      tester.semantics.tap(node);
      await tester.pumpAndSettle();
      expect(taps, 1);

      toast('Waits', onTap: () {});
      await settle(tester);
      await tester.pump(const Duration(seconds: 30));
      expect(controller.active, hasLength(1));
      controller.reset();
      await tester.pumpAndSettle();
      semantics.dispose();
    });

    testWidgets('can be added by an update, which keeps the badge', (
      tester,
    ) async {
      await pumpApp(tester);
      final id = toast.loading('Saving');
      await settle(tester);
      final badge = tester.state(find.byType(ShapeBadge));
      toast.success('Saved', id: id, persist: true, onTap: () {});
      await settle(tester);
      expect(tester.state(find.byType(ShapeBadge)), same(badge));
      toast.success('Saved', id: id, persist: true, replace: true);
      await settle(tester);
      expect(tester.state(find.byType(ShapeBadge)), same(badge));
      controller.reset();
      await tester.pumpAndSettle();
    });
  });

  group('loading', () {
    testWidgets('can be swiped or closed only by opting in', (tester) async {
      await pumpApp(tester);
      for (final dismissible in [null, true]) {
        final reasons = <ToastClosedReason>[];
        final closes = dismissible ?? false;
        void show() => toast.loading(
          'Saving',
          id: 'x',
          showCloseIcon: true,
          dismissible: dismissible,
          onClosed: reasons.add,
        );
        show();
        await settle(tester);
        final button = find.byTooltip('Close');
        expect(button, closes ? findsOneWidget : findsNothing);
        await tester.drag(find.text('Saving'), const Offset(120, 0));
        await settle(tester);
        expect(reasons, closes ? [ToastClosedReason.swipe] : isEmpty);
        if (closes) {
          show();
          await settle(tester);
          await tester.tap(button);
          await settle(tester);
          expect(reasons.last, ToastClosedReason.closeButton);
        }
        controller.reset();
        await tester.pump(const Duration(seconds: 1));
      }
    });

    testWidgets('a wavy ring fills up with the progress', (tester) async {
      await pumpApp(tester);
      final progress = ValueNotifier(0.25);
      addTearDown(progress.dispose);
      toast.loading('Saving', progress: progress);
      await settle(tester);

      final ring = find
          .ancestor(
            of: find.byType(LoadingIndicator),
            matching: find.byType(CustomPaint),
          )
          .first;
      final semantics = find.byWidgetPredicate(
        (widget) =>
            widget is Semantics &&
            widget.properties.role == SemanticsRole.progressBar,
      );
      const gap = 8 / 23.5;
      PaintPattern filledTo(double value) => paints
        ..arc(
          startAngle: -math.pi / 2 + 2 * math.pi * value + gap,
          sweepAngle: 2 * math.pi * (1 - value) - 2 * gap,
          strokeWidth: 4,
        )
        ..path(style: .stroke, strokeWidth: 4);

      for (final value in [0.25, 0.5]) {
        final before = progress.value;
        progress.value = value;
        await tester.pump();
        expect(ring, filledTo(before), reason: 'it moves there gradually');
        await settle(tester);
        expect(ring, filledTo(value));
        expect(
          tester.widget<Semantics>(semantics).properties.value,
          '${(value * 100).round()}',
        );
      }

      progress.value = 2;
      await settle(tester);
      expect(ring, isNot(paints..arc()), reason: 'no track is left');
      expect(tester.widget<Semantics>(semantics).properties.value, '100');
    });

    testWidgets('a cancelled wait stays closed and returns its value', (
      tester,
    ) async {
      await pumpApp(tester);
      final completer = Completer<int>();
      var cancels = 0;
      final result = toast.wait(
        completer.future,
        loading: 'Saving',
        cancel: ToastAction(label: 'Cancel', onPressed: () => cancels++),
        success: (_) => const ToastMessage('Saved'),
      );
      await settle(tester);
      await tester.tap(find.text('Cancel'));
      await settle(tester);
      completer.complete(7);
      expect(await result, 7);
      await tester.pumpAndSettle();
      expect(cancels, 1);
      expect(find.byType(ToastCard), findsNothing);
    });
  });

  group('keyboard', () {
    testWidgets('the shortcut focuses toasts and Escape returns', (
      tester,
    ) async {
      final field = FocusNode();
      addTearDown(field.dispose);
      await pumpApp(tester, home: TextField(focusNode: field));
      field.requestFocus();
      toast(
        'Hello',
        action: ToastAction(label: 'Go', onPressed: () {}),
      );
      await settle(tester);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.altLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyT);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.altLeft);
      await tester.pump();
      await tester.pump();
      expect(field.hasFocus, isFalse);
      await tester.pump(const Duration(seconds: 20));
      expect(controller.active, hasLength(1), reason: 'focus pauses');
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pump();
      expect(field.hasFocus, isTrue);
      controller.reset();
      await tester.pumpAndSettle();
    });
  });

  group('custom widgets', () {
    testWidgets('keep state on update, resize, and control the toast', (
      tester,
    ) async {
      await pumpApp(tester);
      Widget build(ToastHandle handle, double height) => SizedBox(
        height: height,
        child: Row(
          children: [
            const Expanded(child: TextField()),
            TextButton(onPressed: handle.pause, child: const Text('Pause')),
            TextButton(onPressed: handle.dismiss, child: const Text('Close')),
          ],
        ),
      );
      toast.custom((context, handle) => build(handle, 80), id: 'x');
      await settle(tester);
      await tester.enterText(find.byType(TextField), 'kept');
      toast.custom((context, handle) => build(handle, 160), id: 'x');
      await settle(tester);
      expect(find.text('kept'), findsOneWidget);
      expect(tester.getSize(find.byType(ToastCard)).height, 160);
      await tester.tap(find.text('Pause'));
      await tester.pump(const Duration(seconds: 30));
      expect(controller.active, hasLength(1));
      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();
      expect(find.byType(ToastCard), findsNothing);
    });

    testWidgets('tooltips and menus work', (tester) async {
      await pumpApp(tester);
      toast(
        'Hello',
        persist: true,
        trailing: const Tooltip(message: 'A tip', child: Text('Tip')),
      );
      await settle(tester);
      await tester.longPress(find.text('Tip'));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('A tip'), findsOneWidget);
      controller.reset();
      await tester.pumpAndSettle();
    });
  });

  group('motion', () {
    testWidgets('reduced motion only fades', (tester) async {
      await pumpApp(
        tester,
        media: (data) => data.copyWith(disableAnimations: true),
      );
      toast('Hello', persist: true);
      await tester.pump();
      final first = surfaceOf(tester, 'Hello');
      await settle(tester);
      expect(surfaceOf(tester, 'Hello'), first);
      controller.reset();
      await tester.pumpAndSettle();
      expect(find.byType(ToastCard), findsNothing);
    });

    for (final entrance in ToastEntrance.values) {
      testWidgets('${entrance.name} entrance ends in place', (tester) async {
        await pumpApp(
          tester,
          toaster: (child) => Toaster(
            controller: controller,
            motion: ToastMotion.expressive.copyWith(entrance: entrance),
            child: child,
          ),
        );
        toast.warning('Hello', persist: true);
        await settle(tester);
        expect(surfaceOf(tester, 'Hello').bottom, closeTo(776, 0.5));
        controller.dismissAll();
        await tester.pumpAndSettle();
        expect(find.byType(ToastCard), findsNothing);
      });
    }

    testWidgets('wait morphs the same toast into the result', (tester) async {
      await pumpApp(tester);
      final result = toast.wait(
        Future.delayed(const Duration(seconds: 1), () => 1),
        loading: 'Loading',
        success: (_) => const ToastMessage('Done'),
      );
      await tester.pump();
      final card = tester.element(find.byType(ToastCard));
      expect(find.byType(LoadingIndicator), findsOneWidget);
      await tester.pump(const Duration(seconds: 1));
      await tester.pump();
      expect(tester.element(find.byType(ToastCard)), same(card));
      await settle(tester);
      expect(find.text('Done'), findsOneWidget);
      expect(find.byType(LoadingIndicator), findsNothing);
      expect(await result, 1);
      controller.reset();
      await tester.pumpAndSettle();
    });

    testWidgets('light blooms on arrival and on a new type', (tester) async {
      double bloom() =>
          tester.widget<ToastCard>(find.byType(ToastCard)).entry.bloom.value;
      await pumpApp(tester);
      toast.loading('Hello', id: 'x');
      await tester.pump();
      while (!tester
          .widget<ToastCard>(find.byType(ToastCard))
          .entry
          .arrived
          .value) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(bloom(), lessThan(0.2));
      await settle(tester);
      expect(bloom(), 1);

      toast.success('Hello', id: 'x', persist: true);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(bloom(), lessThan(0.2));
      await tester.pumpAndSettle();
      expect(bloom(), 1);
      controller.reset();
      await tester.pumpAndSettle();
    });

    testWidgets('light does not bloom with reduced motion', (tester) async {
      await pumpApp(
        tester,
        media: (data) => data.copyWith(disableAnimations: true),
      );
      toast.success('Hello', persist: true);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      final card = tester.widget<ToastCard>(find.byType(ToastCard));
      expect(card.entry.bloom.value, 1);
      controller.reset();
      await tester.pumpAndSettle();
    });

    testWidgets('changing type mid-morph does not throw', (tester) async {
      await pumpApp(tester);
      toast('x', id: 'x');
      for (final type in [
        toast.success,
        toast.error,
        toast.info,
        toast.warning,
      ]) {
        await tester.pump(const Duration(milliseconds: 60));
        type('x', id: 'x');
      }
      await settle(tester);
      expect(tester.takeException(), isNull);
      controller.reset();
      await tester.pumpAndSettle();
    });
  });

  testWidgets('duplicates are counted and restart the timer', (tester) async {
    await pumpApp(
      tester,
      toaster: (child) =>
          Toaster(controller: controller, groupDuplicates: true, child: child),
    );
    toast('Copied');
    await tester.pump();
    await tester.pump(const Duration(seconds: 3));
    toast('Copied');
    await settle(tester);
    expect(find.byType(ToastCard), findsOneWidget);
    expect(find.text('×2'), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
    expect(controller.active, hasLength(1));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(controller.active, isEmpty);
  });

  testWidgets('large text, long labels and narrow screens fit', (tester) async {
    await pumpApp(
      tester,
      size: const Size(320, 640),
      media: (data) => data.copyWith(textScaler: const TextScaler.linear(2)),
    );
    toast.error(
      'Something went wrong while uploading',
      description: 'Check your connection and try again',
      showCloseIcon: true,
      action: ToastAction(label: 'Try uploading again', onPressed: () {}),
      cancel: ToastAction(label: 'Never mind', onPressed: () {}),
      persist: true,
    );
    await settle(tester);
    expect(tester.takeException(), isNull);
    controller.reset();
    await tester.pumpAndSettle();
  });

  testWidgets('works when toasts are shown while building', (tester) async {
    await pumpApp(
      tester,
      home: Builder(
        builder: (context) {
          toast('From build', id: 'build', persist: true);
          return const SizedBox();
        },
      ),
    );
    await settle(tester);
    expect(find.text('From build'), findsOneWidget);
    expect(tester.takeException(), isNull);
    controller.reset();
    await tester.pumpAndSettle();
  });

  testWidgets('toasts have semantics and labelled buttons', (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpApp(tester);
    toast.success(
      'Saved',
      persist: true,
      showCloseIcon: true,
      action: ToastAction(label: 'Undo', onPressed: () {}),
    );
    await settle(tester);
    expect(find.bySemanticsLabel('Saved'), findsOneWidget);
    expect(find.bySemanticsLabel('Undo'), findsOneWidget);
    // Unlike the finders above, these look at what screen readers are given.
    expect(find.semantics.byLabel('Undo'), findsOne);
    expect(
      find.semantics.byPredicate((node) => node.tooltip == 'Close'),
      findsOne,
    );
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    controller.reset();
    await tester.pumpAndSettle();
    semantics.dispose();
  });

  testWidgets('announces toasts where the platform supports it', (
    tester,
  ) async {
    for (final supported in [true, false]) {
      await pumpApp(
        tester,
        media: (data) => data.copyWith(supportsAnnounce: supported),
      );
      toast.error('Failed', description: 'Try again');
      await settle(tester);
      final announcements = tester.takeAnnouncements();
      if (supported) {
        expect(announcements.single.message, 'Failed. Try again');
        expect(announcements.single.assertiveness, Assertiveness.assertive);
      } else {
        expect(announcements, isEmpty);
      }
      controller.reset();
      await tester.pumpAndSettle();
    }
  });

  testWidgets('badges morph through custom shapes and rest on the last', (
    tester,
  ) async {
    await pumpApp(tester);
    toast(
      'Shapes',
      persist: true,
      style: ToastStyle(
        badgeShapes: [
          MaterialShapes.circle,
          MaterialShapes.flower,
          MaterialShapes.heart,
        ],
      ),
    );
    final shape = find.byType(MorphingShape);
    final seen = <ShapeBorder>{};
    for (var i = 0; i < 120; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      if (shape.evaluate().isEmpty) continue;
      final paint = tester.widget<CustomPaint>(
        find.descendant(of: shape.first, matching: find.byType(CustomPaint)),
      );
      seen.add((paint.painter! as dynamic).to as ShapeBorder);
    }
    expect(seen, [
      MaterialShapeBorder(shape: MaterialShapes.circle),
      MaterialShapeBorder(shape: MaterialShapes.flower),
      MaterialShapeBorder(shape: MaterialShapes.heart),
    ]);
  });

  testWidgets('custom shadows replace the default one', (tester) async {
    Finder surface() => find.byWidgetPredicate(
      (widget) =>
          widget is CustomPaint &&
          widget.painter.runtimeType.toString() == '_SurfacePainter',
    );
    Future<RenderObject> show(ToastStyle style) async {
      controller.reset();
      await tester.pumpAndSettle();
      toast('Shadow', persist: true, style: style);
      await settle(tester);
      return tester.renderObject(surface());
    }

    const surfaceColor = Color(0xFFEEEEEE);
    const shadowColor = Color(0x80FF0000);
    const base = ToastStyle(
      backgroundColor: surfaceColor,
      shadowColor: Color(0xFF00FF00),
    );
    await pumpApp(tester);

    final plain = await show(base);
    final toastRect = Offset.zero & (plain as RenderBox).size;
    expect(
      plain,
      paints
        ..rrect(color: const Color(0xFF00FF00).withValues(alpha: 0.16))
        ..rrect(color: const Color(0xFF00FF00).withValues(alpha: 0.14))
        ..rrect(color: surfaceColor),
    );

    final custom = await show(
      base.copyWith(
        shadows: const [
          BoxShadow(
            color: shadowColor,
            offset: Offset(0, 8),
            blurRadius: 24,
            spreadRadius: 2,
          ),
        ],
      ),
    );
    expect(
      custom,
      paints
        ..something((method, arguments) {
          if (method != #drawRRect) return false;
          final [RRect outline, Paint paint] = arguments;
          expect(paint.color, isSameColorAs(shadowColor));
          expect(
            outline.outerRect,
            rectMoreOrLessEquals(
              toastRect.shift(const Offset(0, 8)).inflate(2),
              epsilon: 0.5,
            ),
          );
          return true;
        })
        ..rrect(color: surfaceColor),
    );

    expect(
      await show(base.copyWith(shadows: const [])),
      isNot(
        paints..rrect(color: const Color(0xFF00FF00).withValues(alpha: 0.16)),
      ),
    );
  });

  testWidgets('settings apply to toasts already showing', (tester) async {
    Toaster build(Widget child, {bool changed = false}) => Toaster(
      controller: controller,
      position: changed ? .topStart : .bottomEnd,
      alwaysExpanded: changed,
      spacing: changed ? 20 : 6,
      width: changed ? 300 : 356,
      toastOptions: ToastOptions(showCloseIcon: changed),
      child: child,
    );
    await pumpApp(tester, toaster: build);
    toast('One', persist: true);
    toast('Two', persist: true);
    await settle(tester);
    expect(find.byType(ToastCloseButton), findsNothing);
    expect(surfaceOf(tester, 'Two').width, 356);

    await pumpApp(tester, toaster: (child) => build(child, changed: true));
    await settle(tester);
    expect(find.byType(ToastCloseButton), findsNWidgets(2));
    final (one, two) = (surfaceOf(tester, 'One'), surfaceOf(tester, 'Two'));
    expect(two.width, 300);
    expect(two.topLeft, const Offset(24, 24));
    expect(one.top - two.bottom, moreOrLessEquals(20, epsilon: 0.5));
  });

  testWidgets('neighbours follow a swipe, then let go at the threshold', (
    tester,
  ) async {
    await pumpApp(
      tester,
      toaster: (child) =>
          Toaster(controller: controller, alwaysExpanded: true, child: child),
    );
    toast('One', persist: true);
    toast('Two', persist: true);
    await settle(tester);
    final rest = surfaceOf(tester, 'One').left;
    final finger = await tester.startGesture(
      tester.getCenter(find.text('Two')),
    );
    for (var i = 0; i < 8; i++) {
      await finger.moveBy(const Offset(5, 0));
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(surfaceOf(tester, 'One').left, greaterThan(rest + 1));
    await finger.moveBy(const Offset(60, 0));
    await settle(tester);
    expect(surfaceOf(tester, 'One').left, moreOrLessEquals(rest, epsilon: 0.5));
    await finger.up();
    await settle(tester);
    expect(find.text('Two'), findsNothing);
  });
}
