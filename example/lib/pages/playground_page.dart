import 'package:material_ui/material_ui.dart';
import 'package:sonner/sonner.dart';

import '../demos.dart';
import '../settings.dart';
import '../widgets/code_sheet.dart';
import '../widgets/controls.dart';

/// Live controls for the app's `Toaster`, and the code that sets it up.
class const PlaygroundPage({super.key, required final Settings settings})
    extends StatefulWidget {
  @override
  State<PlaygroundPage> createState() => _PlaygroundPageState();
}

class _PlaygroundPageState extends State<PlaygroundPage> {
  int _next = 0;

  Settings get _settings => widget.settings;

  void _show() => kinds[_next++ % (kinds.length - 1)].run(context);

  void _set(VoidCallback change) => _settings.update(change);

  List<Widget> get _controls => [
    ControlGroup(
      title: 'Placement',
      icon: Icons.picture_in_picture_alt_rounded,
      children: [
        PositionControl(
          value:
              _settings.position ??
              // What a Toaster uses when it isn't told.
              (MediaQuery.widthOf(context) < 600 ? .bottomCenter : .bottomEnd),
          onChanged: (value) {
            _set(() => _settings.position = value);
            _show();
          },
        ),
        SliderControl(
          label: 'Visible at once',
          value: _settings.maxVisible.toDouble(),
          min: 1,
          max: 6,
          divisions: 5,
          onChanged: (value) =>
              _set(() => _settings.maxVisible = value.round()),
        ),
        SliderControl(
          label: 'Spacing',
          value: _settings.spacing,
          max: 24,
          divisions: 24,
          onChanged: (value) => _set(() => _settings.spacing = value),
        ),
        ToggleControl(
          label: 'Always expanded',
          hint: 'Keeps the stack spread out',
          value: _settings.alwaysExpanded,
          onChanged: (value) => _set(() => _settings.alwaysExpanded = value),
        ),
      ],
    ),
    ControlGroup(
      title: 'Behavior',
      icon: Icons.timer_rounded,
      children: [
        SliderControl(
          label: 'Duration',
          value: _settings.seconds,
          min: 1,
          max: 10,
          divisions: 18,
          unit: ' s',
          onChanged: (value) => _set(() => _settings.seconds = value),
        ),
        ToggleControl(
          label: 'Countdown',
          hint: 'Draws the time left around the badge',
          value: _settings.showCountdown,
          onChanged: (value) => _set(() => _settings.showCountdown = value),
        ),
        ToggleControl(
          label: 'Close button',
          value: _settings.showCloseIcon,
          onChanged: (value) => _set(() => _settings.showCloseIcon = value),
        ),
        ToggleControl(
          label: 'Count repeats',
          value: _settings.groupDuplicates,
          onChanged: (value) => _set(() => _settings.groupDuplicates = value),
        ),
        ToggleControl(
          label: 'Haptics',
          value: _settings.haptics,
          onChanged: (value) => _set(() => _settings.haptics = value),
        ),
      ],
    ),
    ControlGroup(
      title: 'Look',
      icon: Icons.palette_rounded,
      children: [
        SliderControl(
          label: 'Corner radius',
          value: _settings.radius,
          max: 40,
          divisions: 40,
          onChanged: (value) => _set(() => _settings.radius = value),
        ),
        ToggleControl(
          label: 'Rich colors',
          hint: 'Colors the whole surface by kind',
          value: _settings.richColors,
          onChanged: (value) => _set(() => _settings.richColors = value),
        ),
        ToggleControl(
          label: 'Inverted',
          hint: 'Dark on light, light on dark',
          value: _settings.invert,
          onChanged: (value) => _set(() => _settings.invert = value),
        ),
      ],
    ),
    ControlGroup(
      title: 'Motion',
      icon: Icons.animation_rounded,
      children: [
        ChoiceControl<MotionPreset>(
          value: _settings.motion,
          choices: const {
            .expressive: 'Expressive',
            .standard: 'Standard',
            .none: 'None',
          },
          onChanged: (value) => _set(() => _settings.motion = value),
        ),
        ChoiceControl<ToastEntrance?>(
          label: 'Entrance',
          value: _settings.entrance,
          choices: const {
            null: 'Default',
            ToastEntrance.seed: 'Seed',
            ToastEntrance.slide: 'Slide',
            ToastEntrance.scale: 'Scale',
            ToastEntrance.fade: 'Fade',
          },
          onChanged: (value) => _set(() => _settings.entrance = value),
        ),
        SliderControl(
          label: 'Bounce',
          value: _settings.overshoot,
          max: 2,
          divisions: 20,
          onChanged: (value) => _set(() => _settings.overshoot = value),
        ),
        ToggleControl(
          label: 'Slow motion',
          hint: 'Five times slower, to see every spring',
          value: _settings.slowMotion,
          onChanged: (value) => _set(() => _settings.slowMotion = value),
        ),
      ],
    ),
    ControlGroup(
      title: 'App',
      icon: Icons.phone_android_rounded,
      children: [
        ChoiceControl<ThemeMode>(
          label: 'Theme',
          value: _settings.themeMode,
          choices: const {.system: 'System', .light: 'Light', .dark: 'Dark'},
          onChanged: (value) => _set(() => _settings.themeMode = value),
        ),
        ToggleControl(
          label: 'Right to left',
          value: _settings.rtl,
          onChanged: (value) => _set(() => _settings.rtl = value),
        ),
      ],
    ),
  ];

  Widget get _bar => Padding(
    padding: const .symmetric(horizontal: 16, vertical: 8),
    child: Row(
      spacing: 8,
      children: [
        Expanded(
          child: FilledButton.icon(
            style: FilledButton.styleFrom(sizeVariant: .medium),
            onPressed: _show,
            icon: const Icon(Icons.play_arrow_rounded),
            label: const Text('Show a toast', textAlign: .center),
          ),
        ),
        IconButton.filledTonal(
          tooltip: 'Reset everything',
          style: IconButton.styleFrom(sizeVariant: .medium),
          onPressed: _settings.reset,
          icon: const Icon(Icons.restart_alt_rounded),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final code = [
        Padding(
          padding: const .fromLTRB(8, 8, 8, 12),
          child: Text(
            'Your Toaster',
            style: TextTheme.of(context).headlineSmallEmphasized,
          ),
        ),
        CodeBlock(_settings.code),
      ];
      Widget list(String name, List<Widget> children) => ListView.separated(
        key: PageStorageKey(name),
        // Leaves room to see what is under the toasts.
        padding: const .fromLTRB(16, 8, 16, 120),
        itemCount: children.length,
        itemBuilder: (context, index) => children[index],
        separatorBuilder: (context, index) => const SizedBox(height: 12),
      );
      if (constraints.maxWidth < 760) {
        final controls = Expanded(
          child: list('controls', [
            ..._controls,
            Column(crossAxisAlignment: .stretch, children: code),
          ]),
        );
        // Stays at the edge that toasts don't cover.
        final toastsOnTop = _settings.position?.isTop ?? false;
        return Column(
          children: toastsOnTop ? [controls, _bar] : [_bar, controls],
        );
      }
      return Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1120),
          child: Row(
            children: [
              Expanded(child: list('controls', _controls)),
              Expanded(
                child: Column(
                  children: [
                    _bar,
                    Expanded(
                      child: list('code', [
                        Column(crossAxisAlignment: .stretch, children: code),
                      ]),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}
