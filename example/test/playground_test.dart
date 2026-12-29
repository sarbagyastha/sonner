import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sonner/sonner.dart';
import 'package:sonner_example/demos.dart';
import 'package:sonner_example/main.dart';

void main() {
  for (final width in [360.0, 1200.0]) {
    testWidgets('every demo runs at a width of $width', (tester) async {
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = Size(width, 900);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(const ExampleApp());
      for (final demo in [...kinds, ...recipes]) {
        demo.run();
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        expect(tester.takeException(), isNull, reason: demo.label);
        await tester.pump(const Duration(seconds: 5));
        toast.dismissAll();
        await tester.pump();
        await tester.pump(const Duration(seconds: 5));
        expect(tester.takeException(), isNull, reason: demo.label);
      }
      toast.dismissAll();
      await tester.pumpAndSettle();
    });
  }
}
