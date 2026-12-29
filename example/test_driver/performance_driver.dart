import 'dart:convert';
import 'dart:io';

import 'package:integration_test/integration_test_driver.dart';

/// Prints a summary and writes every timing to `build/performance.json`.
Future<void> main() => integrationDriver(
  responseDataCallback: (data) async {
    File('build/performance.json').writeAsStringSync(jsonEncode(data));
    String ms(num microseconds) => (microseconds / 1000).toStringAsFixed(2);
    for (final MapEntry(key: name, value: timings as Map<String, dynamic>)
        in data!.entries) {
      for (final part in ['build', 'raster']) {
        final times = (timings[part] as List).cast<int>()..sort();
        if (times.isEmpty) continue;
        final average = times.reduce((a, b) => a + b) / times.length;
        final late = times.where((time) => time > 8333).length;
        stdout.writeln(
          '${name.padRight(16)} ${part.padRight(7)}'
          'average ${ms(average)}  '
          'p99 ${ms(times[(times.length * 0.99).ceil() - 1])}  '
          'worst ${ms(times.last)}  '
          'over 8.33 ms: $late of ${times.length}  '
          '(${timings['refresh_rate']} Hz)',
        );
      }
    }
  },
);
