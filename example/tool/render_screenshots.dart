// Renders the README's picture of this app.
//
//   flutter test tool/render_screenshots.dart
//
// Set SCREENSHOTS to a directory to also get a picture of every page.

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sonner/sonner.dart';
import 'package:sonner_example/main.dart';
import 'package:sonner_example/shell.dart';

final _boundary = GlobalKey();

Future<void> _loadFonts() async {
  final root = File(Platform.resolvedExecutable).parent.path.split('/cache/');
  final directory = '${root.first}/cache/artifacts/material_fonts';
  Future<ByteData> read(String name) async =>
      ByteData.sublistView(File('$directory/$name').readAsBytesSync());
  final roboto = FontLoader('Roboto');
  for (final weight in ['Regular', 'Medium', 'Bold', 'Black']) {
    roboto.addFont(read('Roboto-$weight.ttf'));
  }
  await roboto.load();
  await (FontLoader(
    'MaterialIcons',
  )..addFont(read('MaterialIcons-Regular.otf'))).load();
  final mono = File('/System/Library/Fonts/Menlo.ttc');
  if (mono.existsSync()) {
    final bytes = ByteData.sublistView(mono.readAsBytesSync());
    await (FontLoader('monospace')..addFont(Future.value(bytes))).load();
  }
}

Future<ui.Image> _capture(WidgetTester tester) async => (await tester.runAsync(
  () => (_boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary)
      .toImage(pixelRatio: 2),
))!;

Future<void> _write(WidgetTester tester, ui.Image image, String path) =>
    tester.runAsync(() async {
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      File(path)
        ..createSync(recursive: true)
        ..writeAsBytesSync(data!.buffer.asUint8List());
    });

Future<void> _settle(WidgetTester tester) async {
  for (var time = 0; time < 1600; time += 16) {
    await tester.pump(const Duration(milliseconds: 16));
  }
}

Future<void> _start(WidgetTester tester, Size size, {bool dark = false}) async {
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = size;
  tester.platformDispatcher.platformBrightnessTestValue = dark ? .dark : .light;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);
  await tester.pumpWidget(
    RepaintBoundary(
      key: _boundary,
      child: ExampleApp(key: UniqueKey()),
    ),
  );
  await tester.runAsync(
    () => precacheImage(
      const AssetImage('assets/logo.png'),
      tester.element(find.byType(Shell)),
    ),
  );
  await _settle(tester);
}

Future<void> _open(WidgetTester tester, Destination page) async {
  await tester.tap(find.byIcon(page.icon).first);
  await _settle(tester);
}

void _toasts() {
  toast.info('Version 2.0 is out', description: 'Restart to update');
  toast.success(
    'Changes saved',
    description: 'Everything is synced',
    action: ToastAction(label: 'Undo', onPressed: () {}),
  );
}

void _render(String description, Future<void> Function(WidgetTester) body) =>
    testWidgets(description, (tester) async {
      debugDisableShadows = false;
      try {
        await body(tester);
      } finally {
        toast.dismissAll();
        await _settle(tester);
        ToastController.instance.reset();
        debugDisableShadows = true;
      }
    });

void main() {
  setUpAll(_loadFonts);

  _render('readme', (tester) async {
    const phone = Size(390, 800);
    const gap = 40.0;
    final images = <ui.Image>[];
    for (final (index, page) in [
      Destination.toasts,
      Destination.style,
      Destination.playground,
    ].indexed) {
      await _start(tester, phone, dark: index == 1);
      if (page != .toasts) await _open(tester, page);
      if (index == 0) _toasts();
      await _settle(tester);
      images.add(await _capture(tester));
      toast.dismissAll();
      await _settle(tester);
    }
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder)..scale(2);
    for (final (index, image) in images.indexed) {
      final screen = RRect.fromRectAndRadius(
        Offset(gap + index * (phone.width + gap), gap) & phone,
        const Radius.circular(44),
      );
      canvas
        ..drawRRect(screen.inflate(6), Paint()..color = const Color(0xFF1D1B20))
        ..save()
        ..clipRRect(screen)
        ..drawImageRect(
          image,
          Offset.zero & (phone * 2),
          screen.outerRect,
          Paint()..filterQuality = .high,
        )
        ..restore();
    }
    final width = (phone.width + gap) * images.length + gap;
    final sheet = recorder.endRecording().toImageSync(
      (width * 2).round(),
      ((phone.height + gap * 2) * 2).round(),
    );
    await _write(tester, sheet, '../doc/images/example.png');
  });

  final directory = Platform.environment['SCREENSHOTS'];
  if (directory == null) return;
  for (final (name, size) in [
    ('phone', const Size(390, 1500)),
    ('small', const Size(360, 720)),
    ('tablet', const Size(760, 1000)),
    ('desktop', const Size(1360, 860)),
  ]) {
    for (final page in Destination.values) {
      _render('$name ${page.name}', (tester) async {
        await _start(tester, size, dark: name == 'tablet');
        if (page != .toasts) await _open(tester, page);
        if (name != 'phone') _toasts();
        await _settle(tester);
        final image = await _capture(tester);
        await _write(tester, image, '$directory/${name}_${page.name}.png');
      });
    }
  }
}
