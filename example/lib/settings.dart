import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sonner/sonner.dart';

/// The motion presets offered in the playground.
enum MotionPreset(final ToastMotion motion) {
  expressive(.expressive),
  standard(.standard),
  none(.none),
}

/// Everything that can be changed while the app runs.
class Settings extends ChangeNotifier {
  Color seed = const Color(0xFF6750A4);
  ThemeMode themeMode = .system;
  bool rtl = false;
  ToastPosition? position;
  int maxVisible = 3;
  double spacing = 6;
  double radius = 28;
  double seconds = 4;
  double overshoot = 1;
  MotionPreset motion = .expressive;
  ToastEntrance? entrance;
  bool alwaysExpanded = false;
  bool groupDuplicates = false;
  bool richColors = false;
  bool invert = false;
  bool showCloseIcon = false;
  bool showCountdown = false;
  bool haptics = false;

  /// Applies [change] and rebuilds the app.
  void update(VoidCallback change) {
    change();
    notifyListeners();
  }

  /// Goes back to how everything was at the start.
  void reset() => update(() {
    seed = const Color(0xFF6750A4);
    themeMode = .system;
    rtl = false;
    position = null;
    maxVisible = 3;
    spacing = 6;
    radius = 28;
    seconds = 4;
    overshoot = 1;
    motion = .expressive;
    entrance = null;
    alwaysExpanded = false;
    groupDuplicates = false;
    richColors = false;
    invert = false;
    showCloseIcon = false;
    showCountdown = false;
    haptics = false;
    slowMotion = false;
  });

  bool get slowMotion => timeDilation != 1;
  set slowMotion(bool value) => timeDilation = value ? 5 : 1;

  ToastMotion get toastMotion =>
      motion.motion.copyWith(entrance: entrance, overshoot: overshoot);

  ToastOptions get options => ToastOptions(
    duration: Duration(milliseconds: (seconds * 1000).round()),
    richColors: richColors,
    invert: invert,
    showCloseIcon: showCloseIcon,
    showCountdown: showCountdown,
    haptics: haptics,
    style: ToastStyle(radius: .circular(radius)),
  );

  /// The code that sets up a `Toaster` like the current one.
  String get code {
    final motionCode = [
      if (entrance != null) 'entrance: .${entrance!.name}',
      if (overshoot != 1) 'overshoot: ${overshoot.toStringAsFixed(1)}',
    ];
    final optionsCode = [
      if (seconds != 4)
        'duration: Duration(milliseconds: ${(seconds * 1000).round()})',
      if (richColors) 'richColors: true',
      if (invert) 'invert: true',
      if (showCloseIcon) 'showCloseIcon: true',
      if (showCountdown) 'showCountdown: true',
      if (haptics) 'haptics: true',
      if (radius != 28)
        'style: ToastStyle(radius: .circular(${radius.round()}))',
    ];
    return [
      'Toaster(',
      if (position != null) '  position: .${position!.name},',
      if (maxVisible != 3) '  maxVisible: $maxVisible,',
      if (spacing != 6) '  spacing: ${spacing.round()},',
      if (alwaysExpanded) '  alwaysExpanded: true,',
      if (groupDuplicates) '  groupDuplicates: true,',
      if (motionCode.isNotEmpty)
        '  motion: ToastMotion.${motion.name}.copyWith('
            '${motionCode.join(', ')}),'
      else if (motion != .expressive)
        '  motion: .${motion.name},',
      if (optionsCode.isNotEmpty) ...[
        '  toastOptions: ToastOptions(',
        for (final line in optionsCode) '    $line,',
        '  ),',
      ],
      '  child: child!,',
      ')',
    ].join('\n');
  }
}
