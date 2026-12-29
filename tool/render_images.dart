// Renders the logo, banner and screenshots from the package itself.
//
//   flutter test tool/render_images.dart
//
// Images go to doc/images and frames of the animations to build/frames, from
// where tool/render_images.sh turns them into GIFs.

import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sonner/sonner.dart';

const _violet = Color(0xFF6750A4);
const _lilac = Color(0xFFB69DF8);
const _pink = Color(0xFFF2B8C6);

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
  final icons = FontLoader('MaterialIcons')
    ..addFont(read('MaterialIcons-Regular.otf'));
  await icons.load();
  // Roboto has no Arabic, so the right-to-left image borrows a system font.
  final arabic = File('/System/Library/Fonts/SFArabic.ttf');
  if (arabic.existsSync()) {
    final bytes = ByteData.sublistView(arabic.readAsBytesSync());
    await (FontLoader('Arabic')..addFont(Future.value(bytes))).load();
  }
}

Future<void> _save(WidgetTester tester, String path, double ratio) =>
    tester.runAsync(() async {
      final boundary =
          _boundary.currentContext!.findRenderObject()!
              as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: ratio);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      File(path)
        ..createSync(recursive: true)
        ..writeAsBytesSync(data!.buffer.asUint8List());
    });

/// Draws the logo: a stack of shapes with a friendly toast in front.
class const LogoPainter({
  /// Draws in black only, telling the shapes apart by their opacity.
  final bool monochrome = false,
}) extends CustomPainter {
  static const _shapes = [
    (_pink, Rect.fromLTWH(26, 22, 270, 270)),
    (_lilac, Rect.fromLTWH(212, 48, 270, 270)),
  ];
  static final _toast = RRect.fromLTRBR(
    22,
    232,
    490,
    468,
    const Radius.circular(118),
  );

  static List<Path> get _paths => [
    for (final (index, (_, rect)) in _shapes.indexed)
      MaterialShapeBorder(
        shape: [MaterialShapes.softBurst, MaterialShapes.cookie9Sided][index],
      ).getOuterPath(rect),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 512);
    if (monochrome) canvas.saveLayer(null, Paint());
    Paint fill(Color color, double opacity) => monochrome
        ? (Paint()
            ..color = Colors.black.withValues(alpha: opacity)
            ..blendMode = .src)
        : (Paint()..color = color);
    for (final (index, path) in _paths.indexed) {
      canvas.drawPath(path, fill(_shapes[index].$1, [0.4, 0.65][index]));
    }
    canvas.drawRRect(_toast, fill(_violet, 1));
    final face = fill(Colors.white, 0);
    canvas
      ..drawCircle(const Offset(186, 322), 19, face)
      ..drawCircle(const Offset(326, 322), 19, face)
      ..drawPath(
        Path()
          ..moveTo(204, 372)
          ..quadraticBezierTo(256, 424, 308, 372),
        face
          ..style = .stroke
          ..strokeWidth = 22
          ..strokeCap = .round,
      );
    if (monochrome) canvas.restore();
  }

  @override
  bool shouldRepaint(LogoPainter oldDelegate) =>
      oldDelegate.monochrome != monochrome;

  static String _hex(Color color) =>
      '#${(color.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';

  /// The same drawing as an SVG document.
  static String get svg {
    final shapes = StringBuffer();
    for (final (index, path) in _paths.indexed) {
      final metric = path.computeMetrics().first;
      const count = 360;
      final points = [
        for (var i = 0; i < count; i++)
          metric.getTangentForOffset(metric.length * i / count)!.position,
      ];
      final data = points
          .map((p) => '${p.dx.toStringAsFixed(1)} ${p.dy.toStringAsFixed(1)}')
          .join('L');
      shapes.writeln(
        '  <path fill="${_hex(_shapes[index].$1)}" d="M${data}Z"/>',
      );
    }
    return '''
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 512 512" role="img" aria-label="Sonner logo">
$shapes  <rect x="22" y="232" width="468" height="236" rx="118" fill="${_hex(_violet)}"/>
  <circle cx="186" cy="322" r="19" fill="#fff"/>
  <circle cx="326" cy="322" r="19" fill="#fff"/>
  <path d="M204 372Q256 424 308 372" fill="none" stroke="#fff" stroke-width="22" stroke-linecap="round"/>
</svg>
''';
  }
}

/// Large quiet shapes behind the toasts.
class const _Backdrop({required final Widget? child}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final colors = ColorScheme.of(context);
    Widget shape(RoundedPolygon polygon, Color color, double size) => SizedBox(
      width: size,
      height: size,
      child: DecoratedBox(
        decoration: ShapeDecoration(
          color: color,
          shape: MaterialShapeBorder(shape: polygon),
        ),
      ),
    );
    final size = math.max(220.0, MediaQuery.heightOf(context) * 0.9);
    return Material(
      color: colors.surfaceContainerLowest,
      child: Stack(
        fit: .expand,
        children: [
          Positioned(
            right: -size * 0.25,
            top: -size * 0.3,
            child: shape(
              MaterialShapes.cookie12Sided,
              colors.primaryContainer.withValues(alpha: 0.55),
              size,
            ),
          ),
          Positioned(
            left: -size * 0.3,
            bottom: -size * 0.35,
            child: shape(
              MaterialShapes.softBurst,
              colors.tertiaryContainer.withValues(alpha: 0.5),
              size,
            ),
          ),
          ?child,
        ],
      ),
    );
  }
}

Future<void> _stage(
  WidgetTester tester, {
  Size size = const Size(480, 360),
  Color seed = _violet,
  Brightness brightness = .light,
  TextDirection direction = .ltr,
  Widget? child,
  int maxVisible = 3,
  bool alwaysExpanded = false,
  ToastPosition position = .bottomCenter,
  EdgeInsets margin = const .all(32),
  ToastOptions? options,
}) async {
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = size;
  addTearDown(tester.view.reset);
  ToastController.instance.reset();
  await tester.pumpWidget(
    RepaintBoundary(
      key: _boundary,
      child: MaterialApp(
        key: UniqueKey(),
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorScheme: .fromSeed(seedColor: seed, brightness: brightness),
          fontFamilyFallback: const ['Arabic'],
        ),
        builder: (context, app) => Directionality(
          textDirection: direction,
          child: Toaster(
            position: position,
            compactBreakpoint: 0,
            width: 400,
            margin: margin,
            maxVisible: maxVisible,
            alwaysExpanded: alwaysExpanded,
            toastOptions: options,
            child: app!,
          ),
        ),
        home: _Backdrop(child: child),
      ),
    ),
  );
}

Future<void> _settle(WidgetTester tester, [int milliseconds = 1600]) async {
  for (var time = 0; time < milliseconds; time += 16) {
    await tester.pump(const Duration(milliseconds: 16));
  }
}

/// Records frames at 50 per second.
class _Film(final WidgetTester tester, final String name) {
  int _frame = 0;

  /// Records for [milliseconds], calling [each] before every frame.
  Future<void> roll(int milliseconds, [Future<void> Function()? each]) async {
    for (var time = 0; time < milliseconds; time += 20) {
      await each?.call();
      await tester.pump(const Duration(milliseconds: 20));
      final number = '${_frame++}'.padLeft(4, '0');
      await _save(tester, 'build/frames/$name/$number.png', 1.5);
    }
  }
}

void _undo() {}

void _render(String description, Future<void> Function(WidgetTester) body) =>
    testWidgets(description, (tester) async {
      debugDisableShadows = false;
      try {
        await body(tester);
      } finally {
        toast.dismissAll();
        await _settle(tester, 2000);
        debugDisableShadows = true;
      }
    });

void main() {
  setUpAll(_loadFonts);

  _render('logo', (tester) async {
    File('doc/images/logo.svg')
      ..createSync(recursive: true)
      ..writeAsStringSync(LogoPainter.svg);
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size.square(512);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      RepaintBoundary(
        key: _boundary,
        child: const CustomPaint(size: .square(512), painter: LogoPainter()),
      ),
    );
    await _save(tester, 'doc/images/logo.png', 1);
  });

  _render('banner', (tester) async {
    await _stage(
      tester,
      size: const Size(1200, 440),
      position: .bottomEnd,
      alwaysExpanded: true,
      margin: const .fromLTRB(0, 0, 72, 120),
      child: Padding(
        padding: const .only(left: 64, right: 520),
        child: Column(
          mainAxisAlignment: .center,
          crossAxisAlignment: .start,
          children: [
            const Row(
              spacing: 20,
              children: [
                CustomPaint(size: .square(112), painter: LogoPainter()),
                Text(
                  'Sonner',
                  style: TextStyle(
                    fontFamily: 'Roboto',
                    fontSize: 92,
                    height: 1,
                    letterSpacing: -3,
                    fontWeight: .w900,
                    color: Color(0xFF21005D),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 28),
            Text(
              'Toasts that spring, morph and stack.\n'
              'Material 3 Expressive, for Flutter.',
              style: TextStyle(
                fontFamily: 'Roboto',
                fontSize: 27,
                height: 1.4,
                fontWeight: .w500,
                color: const Color(0xFF21005D).withValues(alpha: 0.8),
              ),
            ),
          ],
        ),
      ),
    );
    toast.warning('Storage almost full', description: '95% of space is used');
    toast.info('Version 2.0 is out', description: 'Restart to update');
    toast.success(
      'Changes saved',
      description: 'Everything is synced',
      action: const ToastAction(label: 'Undo', onPressed: _undo),
    );
    await _settle(tester);
    await _save(tester, 'doc/images/banner.png', 2);
  });

  void kinds() {
    toast('Event created');
    toast.success(
      'Changes saved',
      description: 'Everything is synced',
      action: const ToastAction(label: 'Undo', onPressed: _undo),
    );
    toast.info('Version 2.0 is out', description: 'Restart to update');
    toast.warning('Storage almost full', description: '95% of space is used');
    toast.error('Message not sent', description: 'Check your connection');
    toast.loading('Connecting…');
  }

  for (final brightness in Brightness.values) {
    _render('kinds ${brightness.name}', (tester) async {
      await _stage(
        tester,
        size: const Size(560, 498),
        brightness: brightness,
        maxVisible: 6,
        alwaysExpanded: true,
        margin: const .all(48),
      );
      kinds();
      await _settle(tester);
      await _save(tester, 'doc/images/kinds_${brightness.name}.png', 2);
    });
  }

  _render('styles', (tester) async {
    await _stage(
      tester,
      size: const Size(560, 498),
      seed: const Color(0xFF00796B),
      maxVisible: 6,
      alwaysExpanded: true,
      margin: const .all(48),
    );
    toast.success('Rich colors', options: const ToastOptions(richColors: true));
    toast('Inverted', options: const ToastOptions(invert: true));
    toast(
      'One seed color',
      color: Colors.pink,
      icon: const Icon(Icons.local_offer_rounded),
    );
    toast(
      'A gradient',
      description: 'Or any other decoration',
      icon: const Icon(Icons.star_rounded),
      style: ToastStyle(
        foregroundColor: Colors.white,
        badgeColor: Colors.amber,
        badgeForegroundColor: Colors.black,
        badgeShapes: [MaterialShapes.circle, MaterialShapes.sunny],
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF4527A0), Color(0xFFAD1457)],
          ),
        ),
      ),
    );
    toast(
      'Your own shapes',
      icon: const Icon(Icons.favorite_rounded),
      style: ToastStyle(
        badgeShapes: [MaterialShapes.circle, MaterialShapes.heart],
        badgeColor: Colors.red.shade700,
      ),
    );
    toast(
      'Any content',
      icon: const Icon(Icons.music_note_rounded),
      content: const LinearProgressIndicator(value: 0.4),
    );
    await _settle(tester);
    await _save(tester, 'doc/images/styles.png', 2);
  });

  _render('right to left', (tester) async {
    await _stage(
      tester,
      size: const Size(560, 300),
      seed: const Color(0xFF1565C0),
      direction: .rtl,
      alwaysExpanded: true,
      margin: const .all(48),
    );
    toast.info('الإصدار 2.0 متاح', description: 'أعد التشغيل للتحديث');
    toast.error('لم تُرسل الرسالة');
    toast.success(
      'تم حفظ التغييرات',
      action: const ToastAction(label: 'تراجع', onPressed: _undo),
    );
    await _settle(tester);
    await _save(tester, 'doc/images/rtl.png', 2);
  });

  _render('demo', (tester) async {
    await _stage(tester);
    final film = _Film(tester, 'demo');
    // Starts on a full stack, so the still first frame shows the package.
    for (final title in ['Event created', 'Version 2.0 is out']) {
      toast.info(title, description: 'Some details', persist: true);
    }
    toast.success('Changes saved', description: 'Synced', persist: true);
    await _settle(tester);
    await film.roll(500);
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: .zero);
    await mouse.moveTo(tester.getCenter(find.text('Changes saved')));
    await film.roll(1300);
    // Swipe the middle toast away.
    final finger = await tester.startGesture(
      tester.getCenter(find.text('Version 2.0 is out')),
    );
    var step = 0;
    await film.roll(600, () async {
      step++;
      await finger.moveBy(Offset(2.6 * math.sin(math.pi * step / 60) + 0.6, 0));
    });
    await finger.moveBy(const Offset(30, 0));
    await finger.up();
    await film.roll(900);
    await mouse.moveTo(.zero);
    await film.roll(600);
    toast.error('Message not sent', description: 'Check your connection');
    await film.roll(1300);
    toast.dismissAll();
    await film.roll(700);
    await mouse.removePointer();
  });

  _render('wait', (tester) async {
    await _stage(tester, size: const Size(480, 124));
    final film = _Film(tester, 'wait');
    final id = toast.loading('Uploading photo…');
    await _settle(tester, 1200);
    await film.roll(1500);
    toast.success(
      'Photo uploaded',
      id: id,
      description: 'holiday.jpg',
      persist: true,
    );
    await film.roll(1700);
    toast.dismissAll();
    await film.roll(500);
  });
}
