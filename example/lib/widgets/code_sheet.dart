import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sonner/sonner.dart';

import '../demos.dart';

/// Opens a sheet with the code behind [demo].
Future<void> showCode(BuildContext context, Demo demo) => showModalBottomSheet(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  useSafeArea: true,
  builder: (sheet) => SingleChildScrollView(
    padding: .fromLTRB(24, 0, 24, 24 + MediaQuery.paddingOf(sheet).bottom),
    child: Column(
      mainAxisSize: .min,
      crossAxisAlignment: .stretch,
      children: [
        Text(demo.label, style: TextTheme.of(sheet).headlineSmallEmphasized),
        const SizedBox(height: 4),
        Text(demo.description),
        const SizedBox(height: 20),
        CodeBlock(demo.code),
        const SizedBox(height: 20),
        FilledButton.icon(
          style: FilledButton.styleFrom(sizeVariant: .medium),
          onPressed: () {
            Navigator.pop(sheet);
            demo.run(context);
          },
          icon: const Icon(Icons.play_arrow_rounded),
          label: const Text('Try it'),
        ),
      ],
    ),
  ),
);

/// Code with a button to copy it.
class const CodeBlock(final String code, {super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final colors = ColorScheme.of(context);
    return Material(
      color: colors.surfaceContainerHighest,
      borderRadius: .circular(24),
      child: Stack(
        children: [
          // Code reads left to right in every language.
          Directionality(
            textDirection: .ltr,
            child: SingleChildScrollView(
              scrollDirection: .horizontal,
              padding: const .fromLTRB(20, 20, 64, 20),
              child: SelectableText(
                code,
                style: const TextStyle(
                  fontFamily: 'monospace',
                  fontFamilyFallback: ['Menlo', 'Consolas', 'Courier'],
                  fontSize: 13,
                  height: 1.6,
                ),
              ),
            ),
          ),
          Positioned(
            top: 8,
            right: 8,
            child: IconButton.filledTonal(
              tooltip: 'Copy',
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: code));
                toast.success('Code copied');
              },
              icon: const Icon(Icons.copy_rounded),
            ),
          ),
        ],
      ),
    );
  }
}
