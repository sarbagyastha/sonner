// Renders the example app's icons for every platform from the logo.
//
//   flutter test tool/render_icons.dart

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'render_images.dart' show LogoPainter;

const _background = Color(0xFFEFE7FF);

/// Draws the logo in the middle of [size], [scale] times as large.
void _logo(
  Canvas canvas,
  double size,
  double scale, {
  bool monochrome = false,
}) {
  final side = size * scale;
  canvas
    ..save()
    // The drawing sits a little high in its own square.
    ..translate((size - side) / 2, (size - side) / 2 + side * 0.02);
  LogoPainter(monochrome: monochrome).paint(canvas, Size.square(side));
  canvas.restore();
}

void _fullBleed(Canvas canvas, double size, double scale) {
  canvas.drawRect(
    Offset.zero & Size.square(size),
    Paint()..color = _background,
  );
  _logo(canvas, size, scale);
}

/// A rounded tile that takes up [tile] of the icon's width.
void _tile(Canvas canvas, double size, double tile, {bool shadow = false}) {
  final side = size * tile;
  final inset = (size - side) / 2;
  final shape = RSuperellipse.fromRectAndRadius(
    Rect.fromLTWH(inset, inset, side, side),
    Radius.circular(side * 0.225),
  );
  if (shadow) {
    canvas.drawRSuperellipse(
      shape.shift(Offset(0, size * 0.01)),
      Paint()
        ..color = const Color(0x4D000000)
        ..maskFilter = MaskFilter.blur(.normal, size * 0.01),
    );
  }
  canvas.drawRSuperellipse(shape, Paint()..color = _background);
  _logo(canvas, size, tile * 0.76);
}

/// Encodes 8-bit RGB, as app stores refuse icons with an alpha channel.
Uint8List _opaquePng(ByteData rgba, int size) {
  final rows = BytesBuilder();
  for (var y = 0; y < size; y++) {
    rows.addByte(0);
    for (var x = 0; x < size; x++) {
      final offset = (y * size + x) * 4;
      for (var channel = 0; channel < 3; channel++) {
        rows.addByte(rgba.getUint8(offset + channel));
      }
    }
  }
  final png = BytesBuilder()..add(const [137, 80, 78, 71, 13, 10, 26, 10]);
  void chunk(String type, List<int> data) {
    final body = [...ascii.encode(type), ...data];
    png
      ..add(_uint32(data.length))
      ..add(body)
      ..add(_uint32(_crc32(body)));
  }

  chunk('IHDR', [..._uint32(size), ..._uint32(size), 8, 2, 0, 0, 0]);
  chunk('IDAT', zlib.encode(rows.takeBytes()));
  chunk('IEND', const []);
  return png.takeBytes();
}

List<int> _uint32(int value) =>
    (ByteData(4)..setUint32(0, value)).buffer.asUint8List();

int _crc32(List<int> bytes) {
  var crc = 0xFFFFFFFF;
  for (final byte in bytes) {
    crc ^= byte;
    for (var bit = 0; bit < 8; bit++) {
      crc = crc.isOdd ? (crc >> 1) ^ 0xEDB88320 : crc >> 1;
    }
  }
  return crc ^ 0xFFFFFFFF;
}

/// Packs PNGs, by size, into a Windows icon.
Uint8List _ico(Map<int, Uint8List> images) {
  final header = ByteData(6 + 16 * images.length)
    ..setUint16(2, 1, .little)
    ..setUint16(4, images.length, .little);
  var entry = 6;
  var offset = header.lengthInBytes;
  for (final MapEntry(key: size, value: png) in images.entries) {
    header
      ..setUint8(entry, size % 256)
      ..setUint8(entry + 1, size % 256)
      ..setUint16(entry + 4, 1, .little)
      ..setUint16(entry + 6, 32, .little)
      ..setUint32(entry + 8, png.length, .little)
      ..setUint32(entry + 12, offset, .little);
    entry += 16;
    offset += png.length;
  }
  return Uint8List.fromList([
    ...header.buffer.asUint8List(),
    for (final png in images.values) ...png,
  ]);
}

Future<Uint8List> _render(
  int size,
  void Function(Canvas canvas, double size) paint, {
  bool opaque = false,
}) async {
  final recorder = ui.PictureRecorder();
  paint(Canvas(recorder), size.toDouble());
  final image = await recorder.endRecording().toImage(size, size);
  final data = await image.toByteData(format: opaque ? .rawRgba : .png);
  image.dispose();
  return opaque ? _opaquePng(data!, size) : data!.buffer.asUint8List();
}

void _write(String path, List<int> bytes) => File('example/$path')
  ..createSync(recursive: true)
  ..writeAsBytesSync(bytes);

void main() {
  Future<void> render(String description, Future<void> Function() body) async =>
      testWidgets(description, (tester) => tester.runAsync(body));

  render('android', () async {
    const res = 'android/app/src/main/res';
    for (final (name, density) in [
      ('mdpi', 1.0),
      ('hdpi', 1.5),
      ('xhdpi', 2.0),
      ('xxhdpi', 3.0),
      ('xxxhdpi', 4.0),
    ]) {
      _write(
        '$res/mipmap-$name/ic_launcher.png',
        await _render(
          (48 * density).round(),
          (canvas, size) => _tile(canvas, size, 0.92),
        ),
      );
      // Launchers may crop all but the middle 66 of 108 units.
      for (final (layer, monochrome) in [
        ('foreground', false),
        ('monochrome', true),
      ]) {
        _write(
          '$res/mipmap-$name/ic_launcher_$layer.png',
          await _render(
            (108 * density).round(),
            (canvas, size) =>
                _logo(canvas, size, 62 / 108, monochrome: monochrome),
          ),
        );
      }
    }
    final color = _background.toARGB32().toRadixString(16).toUpperCase();
    _write(
      '$res/values/ic_launcher_background.xml',
      '''
<?xml version="1.0" encoding="utf-8"?>
<resources>
    <color name="ic_launcher_background">#$color</color>
</resources>
'''
          .codeUnits,
    );
    _write(
      '$res/mipmap-anydpi-v26/ic_launcher.xml',
      '''
<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@color/ic_launcher_background"/>
    <foreground android:drawable="@mipmap/ic_launcher_foreground"/>
    <monochrome android:drawable="@mipmap/ic_launcher_monochrome"/>
</adaptive-icon>
'''
          .codeUnits,
    );
  });

  render('ios', () async {
    const set = 'ios/Runner/Assets.xcassets/AppIcon.appiconset';
    final contents = jsonDecode(
      File('example/$set/Contents.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    for (final image
        in (contents['images'] as List).cast<Map<String, dynamic>>()) {
      final points = double.parse((image['size'] as String).split('x').first);
      final scale = int.parse((image['scale'] as String).split('x').first);
      _write(
        '$set/${image['filename']}',
        await _render(
          (points * scale).round(),
          (canvas, size) => _fullBleed(canvas, size, 0.72),
          opaque: true,
        ),
      );
    }
  });

  render('macos', () async {
    for (final size in [16, 32, 64, 128, 256, 512, 1024]) {
      _write(
        'macos/Runner/Assets.xcassets/AppIcon.appiconset/app_icon_$size.png',
        await _render(
          size,
          (canvas, size) => _tile(canvas, size, 824 / 1024, shadow: true),
        ),
      );
    }
  });

  render('web', () async {
    _write(
      'web/favicon.png',
      await _render(64, (canvas, size) => _logo(canvas, size, 1)),
    );
    for (final size in [192, 512]) {
      _write(
        'web/icons/Icon-$size.png',
        await _render(size, (canvas, size) => _tile(canvas, size, 1)),
      );
      // Browsers may crop all but a circle 80% as wide.
      _write(
        'web/icons/Icon-maskable-$size.png',
        await _render(size, (canvas, size) => _fullBleed(canvas, size, 0.68)),
      );
    }
  });

  render('windows', () async {
    _write(
      'windows/runner/resources/app_icon.ico',
      _ico({
        for (final size in [16, 24, 32, 48, 64, 128, 256])
          size: await _render(
            size,
            (canvas, size) => _tile(canvas, size, 0.96),
          ),
      }),
    );
  });

  render('in-app logo, also the icon on linux', () async {
    _write(
      'assets/logo.png',
      await _render(512, (canvas, size) => _logo(canvas, size, 1)),
    );
  });
}
