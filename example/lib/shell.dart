import 'package:material_ui/material_ui.dart';
import 'package:sonner/sonner.dart';

import 'demos.dart';
import 'pages/demo_page.dart';
import 'pages/playground_page.dart';
import 'settings.dart';
import 'widgets/banner.dart';

/// A place in the app.
enum Destination(
  final String label,
  final IconData icon,
  final IconData selectedIcon,
) {
  toasts('Toasts', Icons.breakfast_dining_outlined, Icons.breakfast_dining),
  futures(
    'Futures',
    Icons.hourglass_empty_rounded,
    Icons.hourglass_full_rounded,
  ),
  style('Style', Icons.palette_outlined, Icons.palette_rounded),
  playground('Playground', Icons.tune_outlined, Icons.tune_rounded),
}

/// Moves between the pages, with a bar on phones and a rail on wider screens.
class const Shell({super.key, required final Settings settings})
    extends StatefulWidget {
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  Destination _current = .toasts;

  void _go(int index) => setState(() => _current = Destination.values[index]);

  Widget get _page => switch (_current) {
    .toasts => DemoPage(
      key: const ValueKey(Destination.toasts),
      banner: const WelcomeBanner(key: ValueKey('welcome')),
      featured: kinds,
      moreTitle: 'Tricks',
      more: actions,
    ),
    .futures => DemoPage(
      key: const ValueKey(Destination.futures),
      banner: PageBanner(
        key: const ValueKey('futures'),
        title: 'Follow a future',
        text:
            'toast.wait shows a loader, then turns that same toast into the '
            'result.',
        shapes: (MaterialShapes.pentagon, MaterialShapes.cookie9Sided),
      ),
      featured: futures,
    ),
    .style => DemoPage(
      key: const ValueKey(Destination.style),
      banner: PageBanner(
        key: const ValueKey('style'),
        title: 'Make it yours',
        text: 'Change the colors, the shapes, the content, or all of it.',
        shapes: (MaterialShapes.flower, MaterialShapes.sunny),
      ),
      more: styles,
    ),
    .playground => PlaygroundPage(
      key: const ValueKey(Destination.playground),
      settings: widget.settings,
    ),
  };

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.widthOf(context);
    final compact = width < 600;
    final body = AnimatedSwitcher(
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 300),
      switchInCurve: const Interval(0.3, 1, curve: Easing.emphasizedDecelerate),
      switchOutCurve: const Interval(0.7, 1),
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: ScaleTransition(
          scale: Tween(begin: 0.96, end: 1.0).animate(animation),
          child: child,
        ),
      ),
      child: _page,
    );
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 20,
        scrolledUnderElevation: 0,
        title: Text(
          _current == .toasts ? 'Sonner' : _current.label,
          style: TextTheme.of(context).titleLargeEmphasized
              ?.copyWith(fontWeight: .w800),
        ),
        actions: [
          const _DismissButton(),
          _SeedButton(widget.settings),
          _BrightnessButton(widget.settings),
          const SizedBox(width: 8),
        ],
      ),
      body: compact
          ? body
          : Row(
              children: [
                NavigationRail(
                  extended: width >= 1100,
                  labelType: width >= 1100 ? .none : .all,
                  minExtendedWidth: 200,
                  scrollable: true,
                  selectedIndex: _current.index,
                  onDestinationSelected: _go,
                  destinations: [
                    for (final Destination(:label, :icon, :selectedIcon)
                        in Destination.values)
                      NavigationRailDestination(
                        icon: Icon(icon),
                        selectedIcon: Icon(selectedIcon),
                        label: Text(label),
                        padding: const .symmetric(vertical: 4),
                      ),
                  ],
                ),
                Expanded(child: body),
              ],
            ),
      bottomNavigationBar: compact
          ? NavigationBar(
              selectedIndex: _current.index,
              onDestinationSelected: _go,
              destinations: [
                for (final Destination(:label, :icon, :selectedIcon)
                    in Destination.values)
                  NavigationDestination(
                    icon: Icon(icon),
                    selectedIcon: Icon(selectedIcon),
                    label: label,
                  ),
              ],
            )
          : null,
    );
  }
}

/// Counts the toasts showing now, and clears them.
class const _DismissButton() extends StatelessWidget {
  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: toast.listenable,
    builder: (context, toasts, _) => IconButton(
      tooltip: 'Dismiss all toasts',
      onPressed: toasts.isEmpty ? null : toast.dismissAll,
      icon: Badge.count(
        count: toasts.length,
        isLabelVisible: toasts.isNotEmpty,
        child: const Icon(Icons.clear_all_rounded),
      ),
    ),
  );
}

class const _BrightnessButton(final Settings settings) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final dark = Theme.brightnessOf(context) == .dark;
    return IconButton(
      tooltip: dark ? 'Light theme' : 'Dark theme',
      onPressed: () =>
          settings.update(() => settings.themeMode = dark ? .light : .dark),
      icon: Icon(dark ? Icons.light_mode_rounded : Icons.dark_mode_rounded),
    );
  }
}

class const _SeedButton(final Settings settings) extends StatelessWidget {
  static const _seeds = {
    'Violet': Color(0xFF6750A4),
    'Teal': Color(0xFF00796B),
    'Orange': Color(0xFFE65100),
    'Blue': Color(0xFF1565C0),
    'Lime': Color(0xFF827717),
    'Pink': Color(0xFFC2185B),
  };

  @override
  Widget build(BuildContext context) => MenuAnchor(
    menuChildren: [
      for (final MapEntry(key: name, value: color) in _seeds.entries)
        MenuItemButton(
          onPressed: () => settings.update(() => settings.seed = color),
          leadingIcon: Icon(
            settings.seed == color ? Icons.check_circle_rounded : Icons.circle,
            color: color,
          ),
          child: Text(name),
        ),
    ],
    builder: (context, menu, _) => IconButton(
      tooltip: 'App color',
      onPressed: () => menu.isOpen ? menu.close() : menu.open(),
      icon: const Icon(Icons.format_color_fill_rounded),
    ),
  );
}
