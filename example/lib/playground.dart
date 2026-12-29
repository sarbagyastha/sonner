import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sonner/sonner.dart';

import 'demos.dart';
import 'settings.dart';

/// Every kind of toast, and controls for how they look and move.
class const Playground({super.key, required final Settings settings})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final demos = [
      const _Header(),
      _Section(
        title: 'Kinds',
        child: _Buttons(demos: kinds, filled: true),
      ),
      _Section(
        title: 'Recipes',
        child: _Buttons(demos: recipes),
      ),
    ];
    final controls = [
      _Section(title: 'Toaster', child: _ToasterControls(settings)),
      _Section(title: 'Motion', child: _MotionControls(settings)),
      _Section(title: 'App', child: _AppControls(settings)),
      _Section(title: 'Code', child: _Code(settings.code)),
    ];
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: LayoutBuilder(
          builder: (context, constraints) {
            Widget column(List<Widget> children) => ListView(
              // Leaves room to see what is under the toasts.
              padding: const .fromLTRB(24, 24, 24, 160),
              children: children,
            );
            if (constraints.maxWidth < 840) {
              return column([...demos, ...controls]);
            }
            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1120),
                child: Row(
                  children: [
                    Expanded(child: column(demos)),
                    Expanded(child: column(controls)),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class const _Header() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final text = TextTheme.of(context);
    return Column(
      crossAxisAlignment: .start,
      children: [
        Text('Sonner', style: text.displayMedium?.copyWith(fontWeight: .w800)),
        const SizedBox(height: 8),
        Text(
          'Toasts that spring, morph and stack. Press a button, then hover '
          'or swipe.',
          style: text.bodyLarge?.copyWith(
            color: ColorScheme.of(context).onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class const _Section({required final String title, required final Widget child})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const .only(top: 32),
    child: Column(
      crossAxisAlignment: .stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            title,
            style: TextTheme.of(context).titleLarge
                ?.copyWith(fontWeight: .w700),
          ),
        ),
        const SizedBox(height: 12),
        child,
      ],
    ),
  );
}

class const _Buttons({
  required final List<Demo> demos,
  final bool filled = false,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    runSpacing: 8,
    children: [
      for (final Demo(:label, :icon, :run) in demos)
        filled
            ? FilledButton.icon(
                onPressed: run,
                icon: Icon(icon),
                label: Text(label),
              )
            : FilledButton.tonalIcon(
                onPressed: run,
                icon: Icon(icon),
                label: Text(label),
              ),
    ],
  );
}

class const _ToasterControls(final Settings settings) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Column(
    children: [
      _Menu<ToastPosition>(
        label: 'Position',
        value: settings.position,
        values: ToastPosition.values,
        onChanged: (value) => settings.update(() => settings.position = value),
      ),
      _Slider(
        label: 'Visible',
        value: settings.maxVisible.toDouble(),
        min: 1,
        max: 6,
        divisions: 5,
        onChanged: (value) =>
            settings.update(() => settings.maxVisible = value.round()),
      ),
      _Slider(
        label: 'Spacing',
        value: settings.spacing,
        max: 24,
        divisions: 24,
        onChanged: (value) => settings.update(() => settings.spacing = value),
      ),
      _Slider(
        label: 'Radius',
        value: settings.radius,
        max: 40,
        divisions: 40,
        onChanged: (value) => settings.update(() => settings.radius = value),
      ),
      _Slider(
        label: 'Seconds',
        value: settings.seconds,
        min: 1,
        max: 10,
        divisions: 18,
        onChanged: (value) => settings.update(() => settings.seconds = value),
      ),
      _Chips({
        'Always expanded': (
          settings.alwaysExpanded,
          (value) => settings.update(() => settings.alwaysExpanded = value),
        ),
        'Count repeats': (
          settings.groupDuplicates,
          (value) => settings.update(() => settings.groupDuplicates = value),
        ),
        'Rich colors': (
          settings.richColors,
          (value) => settings.update(() => settings.richColors = value),
        ),
        'Invert': (
          settings.invert,
          (value) => settings.update(() => settings.invert = value),
        ),
        'Close icon': (
          settings.showCloseIcon,
          (value) => settings.update(() => settings.showCloseIcon = value),
        ),
        'Countdown': (
          settings.showCountdown,
          (value) => settings.update(() => settings.showCountdown = value),
        ),
        'Haptics': (
          settings.haptics,
          (value) => settings.update(() => settings.haptics = value),
        ),
      }),
    ],
  );
}

class const _MotionControls(final Settings settings) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: .stretch,
    children: [
      SegmentedButton<MotionPreset>(
        segments: const [
          ButtonSegment(value: .expressive, label: Text('Expressive')),
          ButtonSegment(value: .standard, label: Text('Standard')),
          ButtonSegment(value: .none, label: Text('None')),
        ],
        selected: {settings.motion},
        onSelectionChanged: (value) =>
            settings.update(() => settings.motion = value.first),
      ),
      const SizedBox(height: 8),
      _Menu<ToastEntrance>(
        label: 'Entrance',
        value: settings.entrance,
        values: ToastEntrance.values,
        onChanged: (value) => settings.update(() => settings.entrance = value),
      ),
      _Slider(
        label: 'Bounce',
        value: settings.overshoot,
        max: 2,
        divisions: 20,
        onChanged: (value) => settings.update(() => settings.overshoot = value),
      ),
      _Chips({
        'Slow motion': (
          settings.slowMotion,
          (value) => settings.update(() => settings.slowMotion = value),
        ),
      }),
    ],
  );
}

class const _AppControls(final Settings settings) extends StatelessWidget {
  static const _seeds = {
    'Violet': Color(0xFF6750A4),
    'Teal': Color(0xFF00796B),
    'Orange': Color(0xFFE65100),
    'Blue': Color(0xFF1565C0),
    'Lime': Color(0xFF827717),
  };

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: .start,
    spacing: 12,
    children: [
      Wrap(
        spacing: 8,
        children: [
          for (final MapEntry(key: name, value: color) in _seeds.entries)
            IconButton(
              tooltip: name,
              isSelected: settings.seed == color,
              onPressed: () => settings.update(() => settings.seed = color),
              icon: Icon(Icons.circle, color: color, size: 32),
              selectedIcon: Icon(Icons.check_circle, color: color, size: 32),
            ),
        ],
      ),
      SegmentedButton<ThemeMode>(
        segments: const [
          ButtonSegment(value: .system, label: Text('System')),
          ButtonSegment(value: .light, label: Text('Light')),
          ButtonSegment(value: .dark, label: Text('Dark')),
        ],
        selected: {settings.themeMode},
        onSelectionChanged: (value) =>
            settings.update(() => settings.themeMode = value.first),
      ),
      _Chips({
        'Right to left': (
          settings.rtl,
          (value) => settings.update(() => settings.rtl = value),
        ),
      }),
    ],
  );
}

class const _Chips(final Map<String, (bool, ValueChanged<bool>)> chips)
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Align(
    alignment: AlignmentDirectional.centerStart,
    child: Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final MapEntry(key: label, value: (selected, onSelected))
            in chips.entries)
          FilterChip(
            label: Text(label),
            selected: selected,
            onSelected: onSelected,
          ),
      ],
    ),
  );
}

class const _Slider({
  required final String label,
  required final double value,
  required final ValueChanged<double> onChanged,
  required final double max,
  final double min = 0,
  final int? divisions,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Row(
    children: [
      SizedBox(width: 72, child: Text(label)),
      Expanded(
        child: Slider(
          value: value,
          min: min,
          max: max,
          divisions: divisions,
          onChanged: onChanged,
          semanticFormatterCallback: (value) => '$label $value',
        ),
      ),
      SizedBox(
        width: 32,
        child: Text(
          value == value.roundToDouble()
              ? '${value.round()}'
              : value.toStringAsFixed(1),
          textAlign: .end,
        ),
      ),
    ],
  );
}

class const _Menu<T extends Enum>({
  required final String label,
  required final T? value,
  required final List<T> values,
  required final ValueChanged<T?> onChanged,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Row(
    children: [
      SizedBox(width: 72, child: Text(label)),
      const SizedBox(width: 16),
      DropdownButton<T?>(
        value: value,
        onChanged: onChanged,
        items: [
          const DropdownMenuItem(child: Text('Default')),
          for (final value in values)
            DropdownMenuItem(value: value, child: Text(value.name)),
        ],
      ),
    ],
  );
}

class const _Code(final String code) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final colors = ColorScheme.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest,
        borderRadius: .circular(20),
      ),
      child: Stack(
        children: [
          Padding(
            padding: const .fromLTRB(20, 20, 56, 20),
            child: Directionality(
              textDirection: .ltr,
              child: SelectableText(
                code,
                style: const TextStyle(fontFamily: 'monospace', height: 1.5),
              ),
            ),
          ),
          PositionedDirectional(
            top: 8,
            end: 8,
            child: IconButton(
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
