import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show BoxShadow;
import 'package:sonner/src/models.dart';
import 'package:sonner/src/toast.dart';
import 'package:sonner/src/toast_controller.dart';

void main() {
  late ToastController controller;
  late Toast toast;

  setUp(() {
    controller = ToastController();
    toast = Toast(controller);
  });
  tearDown(() => controller.dispose());

  group('showing', () {
    test('returns increasing ids and keeps order', () {
      expect(toast('a'), 1);
      expect(toast.success('b'), 2);
      expect(toast.active.map((t) => t.title), ['a', 'b']);
      expect(toast.active.last.type, ToastType.success);
    });

    test('every kind has its own type', () {
      toast('a');
      toast.success('a');
      toast.info('a');
      toast.warning('a');
      toast.error('a');
      toast.loading('a');
      expect(toast.active.map((t) => t.type), ToastType.values);
    });

    test('shorthand arguments win over options', () {
      toast(
        'a',
        duration: const Duration(seconds: 1),
        options: const ToastOptions(
          duration: Duration(seconds: 9),
          haptics: true,
        ),
      );
      final options = toast.active.single.options;
      expect(options.duration, const Duration(seconds: 1));
      expect(options.haptics, isTrue);
    });
  });

  group('updating', () {
    test('keeps unspecified fields and the serial', () {
      toast.loading('Saving', id: 'x', description: 'Please wait');
      final before = toast.active.single;
      toast.success('Saved', id: 'x');
      final after = toast.active.single;
      expect(after.title, 'Saved');
      expect(after.type, ToastType.success);
      expect(after.description, 'Please wait');
      expect(after.serial, before.serial);
      expect(after.revision, before.revision + 1);
      expect(toast.history, [after]);
    });

    test('a dismissed id is shown as a new toast', () {
      toast('a', id: 'x', description: 'old');
      final serial = toast.active.single.serial;
      toast.dismiss('x');
      toast('b', id: 'x');
      expect(toast.active.single.serial, isNot(serial));
      expect(toast.active.single.description, isNull);
    });
  });

  group('closing', () {
    test('calls onClosed once with the reason', () {
      final reasons = <ToastClosedReason>[];
      final id = toast('a', onClosed: reasons.add);
      controller.dismiss(id, reason: ToastClosedReason.swipe);
      controller.dismiss(id);
      expect(reasons, [ToastClosedReason.swipe]);
    });

    test('dismissAll can be limited to one toaster', () {
      toast('a');
      toast('b', toasterId: 'other');
      toast.dismissAll(toasterId: 'other');
      expect(toast.active.single.title, 'a');
      toast.dismissAll();
      expect(toast.active, isEmpty);
      expect(toast.history, hasLength(2));
    });

    test('a toast shown from onClosed survives dismissAll', () {
      toast('a', onClosed: (_) => toast('b'));
      toast.dismissAll();
      expect(toast.active.single.title, 'b');
    });
  });

  test('history is capped', () {
    final controller = ToastController(historyLimit: 2);
    addTearDown(controller.dispose);
    final toast = Toast(controller);
    for (final title in ['a', 'b', 'c']) {
      toast(title);
    }
    expect(toast.history.map((t) => t.title), ['b', 'c']);
    expect(toast.active, hasLength(3));
  });

  group('grouping', () {
    setUp(() => controller.setGroupingDefault(null, enabled: true));

    test('counts repeats and returns the existing id', () {
      final id = toast.success('Copied');
      expect(toast.success('Copied'), id);
      expect(toast.success('Copied'), id);
      expect(toast.active.single.count, 3);
    });

    test('leaves different toasts and unsafe repeats alone', () {
      toast('a');
      toast.error('a');
      toast('a', description: 'b');
      toast('a', onClosed: (_) {});
      toast('a', onTap: () {});
      toast(
        'a',
        action: ToastAction(label: 'Undo', onPressed: () {}),
      );
      toast('a', id: 'own');
      toast('a', options: const ToastOptions(groupDuplicates: false));
      expect(toast.active, hasLength(8));
    });
  });

  test('replace drops what an update leaves out', () {
    final button = ToastAction(label: 'Cancel', onPressed: () {});
    for (final replace in [false, true]) {
      final id = toast.loading(
        'Saving',
        description: 'Please wait',
        action: button,
        cancel: button,
        onTap: () {},
        persist: true,
      );
      final old = toast.active.last;
      toast.success('Saved', id: id, replace: replace);
      final next = toast.active.last;
      expect(next.serial, old.serial);
      expect(next.title, 'Saved');
      expect(next.description, replace ? isNull : 'Please wait');
      expect(next.action, replace ? isNull : button);
      expect(next.cancel, replace ? isNull : button);
      expect(next.onTap, replace ? isNull : isNotNull);
      expect(next.options.persist, replace ? isNull : isTrue);
    }
  });

  group('wait', () {
    test('shows its buttons only while loading', () async {
      final completer = Completer<int>();
      final button = ToastAction(label: 'Cancel', onPressed: () {});
      void open() {}
      final result = toast.wait(
        completer.future,
        loading: 'Loading',
        action: button,
        cancel: button,
        success: (_) => ToastMessage('Done', onTap: open),
      );
      expect(toast.active.single.action, button);
      expect(toast.active.single.cancel, button);
      completer.complete(1);
      await result;
      expect(toast.active.single.action, isNull);
      expect(toast.active.single.cancel, isNull);
      expect(toast.active.single.onTap, open);
    });

    test('turns into success and returns the value', () async {
      final completer = Completer<int>();
      final result = toast.wait(
        completer.future,
        loading: 'Loading',
        description: 'Hold on',
        success: (value) => ToastMessage('Got $value'),
      );
      final loading = toast.active.single;
      expect(loading.type, ToastType.loading);
      completer.complete(42);
      expect(await result, 42);
      final done = toast.active.single;
      expect(done.type, ToastType.success);
      expect(done.title, 'Got 42');
      expect(done.description, isNull);
      expect(done.serial, loading.serial);
    });

    test('turns into error and still throws when awaited', () async {
      final result = toast.wait(
        Future<int>.error(StateError('no')),
        loading: 'Loading',
        error: (error, _) => ToastMessage('Failed'),
      );
      await expectLater(result, throwsStateError);
      expect(toast.active.single.type, ToastType.error);
    });

    test('an ignored error is not reported as unhandled', () async {
      final unhandled = <Object>[];
      await runZonedGuarded(() async {
        unawaited(
          toast.wait(
            Future<int>.error(StateError('no')),
            loading: 'Loading',
            error: (error, _) => ToastMessage('Failed'),
          ),
        );
        await pumpEventQueue();
      }, (error, _) => unhandled.add(error));
      expect(unhandled, isEmpty);
      expect(toast.active.single.title, 'Failed');
    });

    test('closes without a message for the outcome', () async {
      await toast.wait(Future.value(1), loading: 'Loading');
      expect(toast.active, isEmpty);
    });

    // Sonner reopens it; here an explicit dismiss wins.
    test('does not reopen a dismissed toast', () async {
      final completer = Completer<int>();
      final result = toast.wait(
        completer.future,
        loading: 'Loading',
        success: (_) => const ToastMessage('Done'),
      );
      toast.dismissAll();
      completer.complete(1);
      await result;
      expect(toast.active, isEmpty);
    });
  });

  group('merging', () {
    test('options fall through field by field', () {
      const base = ToastOptions(
        haptics: true,
        persist: true,
        style: ToastStyle(elevation: 2, badgeSize: 30),
      );
      final merged = base.merge(
        const ToastOptions(
          duration: Duration(seconds: 1),
          style: ToastStyle(elevation: 5),
        ),
      );
      expect(merged.haptics, isTrue);
      expect(merged.persist, isFalse);
      expect(merged.style, const ToastStyle(elevation: 5, badgeSize: 30));
    });

    test('styles interpolate, switching halfway for unset fields', () {
      const a = ToastStyle(elevation: 2);
      const b = ToastStyle(elevation: 4, badgeSize: 30);
      expect(ToastStyle.lerp(a, b, 0.5)!.elevation, 3);
      expect(ToastStyle.lerp(a, b, 0.25)!.badgeSize, isNull);
      expect(ToastStyle.lerp(null, b, 0.75), b);
    });

    test('shadows merge, interpolate and compare by content', () {
      ToastStyle shadow(double blur) =>
          ToastStyle(shadows: [BoxShadow(blurRadius: blur)]);
      expect(shadow(4), shadow(4));
      expect(shadow(4).hashCode, shadow(4).hashCode);
      expect(shadow(4), isNot(shadow(8)));
      expect(ToastStyle.lerp(shadow(4), shadow(8), 0.5), shadow(6));
      expect(shadow(4).merge(const ToastStyle(elevation: 1)).shadows, [
        const BoxShadow(blurRadius: 4),
      ]);
      expect(shadow(4).merge(const ToastStyle(shadows: [])).shadows, isEmpty);
    });
  });
}
