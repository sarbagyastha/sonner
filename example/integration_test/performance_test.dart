import 'dart:ui' show FrameTiming;

import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:sonner/sonner.dart';
import 'package:sonner_example/main.dart';

/// Records frame timings. Run it in profile mode:
///
/// ```sh
/// flutter drive --profile --driver=test_driver/performance_driver.dart \
///   --target=integration_test/performance_test.dart -d macos
/// ```
///
/// Add `--dart-define=first_only=true` to measure only the first toast after
/// launch, which needs several launches to judge.
void main() {
  const firstOnly = bool.fromEnvironment('first_only');
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized()
    ..framePolicy = .fullyLive;

  Future<void> wait(int milliseconds) =>
      Future<void>.delayed(Duration(milliseconds: milliseconds));

  Future<void> clear() async {
    toast.dismissAll();
    await wait(1500);
  }

  final report = <String, dynamic>{};
  binding.reportData = report;

  Future<void> measure(
    Future<void> Function() action, {
    required String name,
  }) async {
    final timings = <FrameTiming>[];
    binding.addTimingsCallback(timings.addAll);
    await action();
    // The engine delivers timings in batches, up to a second late.
    await wait(1100);
    binding.removeTimingsCallback(timings.addAll);
    report[name] = {
      'refresh_rate': binding.platformDispatcher.displays.first.refreshRate,
      'build': [for (final t in timings) t.buildDuration.inMicroseconds],
      'raster': [for (final t in timings) t.rasterDuration.inMicroseconds],
    };
  }

  testWidgets('performance', (tester) async {
    await tester.pumpWidget(const ExampleApp());
    await wait(2000);

    // The very first toasts, when nothing is cached.
    await measure(() async {
      toast.success('First');
      await wait(1200);
    }, name: 'first_toast');
    if (firstOnly) return;
    await clear();

    await measure(() async {
      for (final show in [
        toast.call,
        toast.success,
        toast.info,
        toast.warning,
        toast.error,
      ]) {
        show('Hello', description: 'Some details');
        await wait(700);
      }
    }, name: 'entrance');
    await clear();

    await measure(() async {
      await toast.wait(
        wait(1500),
        loading: 'Loading',
        success: (_) => const ToastMessage('Done'),
      );
      await wait(1000);
    }, name: 'wait');
    await clear();

    for (var i = 0; i < 3; i++) {
      toast.info('Toast $i', persist: true, description: 'Some details');
    }
    await wait(1200);
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    final target = tester.getCenter(find.text('Toast 2'));
    await measure(() async {
      for (var i = 0; i < 4; i++) {
        await mouse.moveTo(target);
        await wait(600);
        await mouse.moveTo(Offset.zero);
        await wait(600);
      }
    }, name: 'expand_collapse');

    await mouse.moveTo(target);
    await wait(800);
    await measure(() async {
      for (var i = 0; i < 3; i++) {
        final finger = await tester.startGesture(
          tester.getCenter(find.text('Toast 1')),
        );
        for (var step = 0; step < 30; step++) {
          await finger.moveBy(const Offset(1, 0));
          await wait(8);
        }
        await wait(100);
        await finger.up();
        await wait(700);
      }
    }, name: 'swipe');
    await mouse.moveTo(Offset.zero);
    await clear();

    await measure(() async {
      for (var i = 0; i < 30; i++) {
        final id = toast.success('Toast $i', description: 'Some details');
        if (i % 5 == 2) await mouse.moveTo(target);
        if (i % 5 == 4) await mouse.moveTo(Offset.zero);
        await wait(80);
        if (i % 3 == 0) toast.dismiss(id);
      }
      await wait(1000);
    }, name: 'burst');
    await mouse.removePointer();
    await clear();
  }, timeout: const Timeout(Duration(minutes: 3)));
}
