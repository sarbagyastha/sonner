import 'package:material_ui/material_ui.dart';

import '../demos.dart';
import '../widgets/banner.dart';
import '../widgets/demo_card.dart';

/// A page of demos: a banner, large cards and then smaller ones.
class const DemoPage({
  super.key,
  required final Widget banner,
  final List<Demo> featured = const [],
  final String? moreTitle,
  final List<Demo> more = const [],
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      const maxWidth = 1120.0;
      final wide = constraints.maxWidth >= 600;
      final inset = wide ? 24.0 : 16.0;
      final side = constraints.maxWidth > maxWidth + inset * 2
          ? (constraints.maxWidth - maxWidth) / 2
          : inset;
      // Larger text needs wider cards.
      final width =
          (constraints.maxWidth - side * 2) /
          (MediaQuery.textScalerOf(context).scale(16) / 16);
      final bigColumns = ((width + 12) / (158 + 12)).floor().clamp(
        1,
        // Fills whole rows: three for six cards, four for four.
        featured.length % 3 == 0 ? 3 : 4,
      );
      final columns = (width / 320).floor().clamp(1, 3);
      return ListView(
        key: PageStorageKey(banner.key),
        // Leaves room to see what is under the toasts.
        padding: .fromLTRB(side, 8, side, 120),
        children: [
          banner,
          if (featured.isNotEmpty) ...[
            const SizedBox(height: 12),
            CardGrid(
              columns: bigColumns == 3 && featured.length == 4 ? 2 : bigColumns,
              gap: 12,
              children: [for (final demo in featured) BigDemoCard(demo: demo)],
            ),
          ],
          if (moreTitle != null)
            Padding(
              padding: const .fromLTRB(8, 32, 8, 12),
              child: Semantics(
                header: true,
                child: Text(
                  moreTitle!,
                  style: TextTheme.of(context).headlineSmallEmphasized,
                ),
              ),
            )
          else if (more.isNotEmpty)
            const SizedBox(height: 12),
          CardGrid(
            columns: columns,
            gap: columns == 1 ? 3 : 12,
            children: [
              for (final (index, demo) in more.indexed)
                DemoTile(
                  demo: demo,
                  index: index,
                  radius: columns == 1
                      // One connected list, like a stack of toasts.
                      ? .vertical(
                          top: .circular(index == 0 ? 28 : 6),
                          bottom: .circular(index == more.length - 1 ? 28 : 6),
                        )
                      : .circular(28),
                ),
            ],
          ),
        ],
      );
    },
  );
}

/// The first page's banner, whose button shows a different toast every time.
class const WelcomeBanner({super.key}) extends StatefulWidget {
  @override
  State<WelcomeBanner> createState() => _WelcomeBannerState();
}

class _WelcomeBannerState extends State<WelcomeBanner> {
  static final _shapes = [
    (MaterialShapes.softBurst, MaterialShapes.cookie9Sided),
    (MaterialShapes.cookie9Sided, MaterialShapes.flower),
    (MaterialShapes.clover4Leaf, MaterialShapes.sunny),
    (MaterialShapes.puffy, MaterialShapes.softBurst),
  ];
  int _count = 0;

  void _surprise() {
    // Loading is left out, as it is the least surprising.
    kinds[(_count + 1) % (kinds.length - 1)].run(context);
    setState(() => _count++);
  }

  @override
  Widget build(BuildContext context) => PageBanner(
    title: 'Toasts that spring, morph and stack',
    text: 'Tap a card to pop one up. Then hover, swipe or fling it away.',
    shapes: _shapes[_count % _shapes.length],
    leading: Align(
      alignment: AlignmentDirectional.centerStart,
      child: Image.asset(
        'assets/logo.png',
        width: 72,
        height: 72,
        filterQuality: .medium,
        excludeFromSemantics: true,
      ),
    ),
    action: FilledButton.icon(
      style: FilledButton.styleFrom(sizeVariant: .medium),
      onPressed: _surprise,
      icon: const Icon(Icons.auto_awesome_rounded),
      label: const Text('Surprise me'),
    ),
  );
}
