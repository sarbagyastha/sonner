import 'package:material_ui/material_ui.dart';
import 'package:sonner/sonner.dart';

import 'settings.dart';
import 'shell.dart';
import 'theme.dart';

void main() => runApp(const ExampleApp());

/// Shows the smallest useful setup: one [Toaster] above the whole app.
class const ExampleApp({super.key}) extends StatefulWidget {
  @override
  State<ExampleApp> createState() => _ExampleAppState();
}

class _ExampleAppState extends State<ExampleApp> {
  final _settings = Settings();

  @override
  void dispose() {
    _settings.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _settings,
    builder: (context, _) => MaterialApp(
      title: 'Sonner',
      debugShowCheckedModeBanner: false,
      theme: expressiveTheme(_settings.seed, .light),
      darkTheme: expressiveTheme(_settings.seed, .dark),
      themeMode: _settings.themeMode,
      builder: (context, child) => Directionality(
        textDirection: _settings.rtl ? .rtl : .ltr,
        child: Toaster(
          position: _settings.position,
          maxVisible: _settings.maxVisible,
          spacing: _settings.spacing,
          alwaysExpanded: _settings.alwaysExpanded,
          groupDuplicates: _settings.groupDuplicates,
          motion: _settings.toastMotion,
          toastOptions: _settings.options,
          // Keeps toasts clear of the navigation bar on phones.
          compactMargin: const .fromLTRB(16, 16, 16, navigationBarHeight + 12),
          child: child!,
        ),
      ),
      home: Shell(settings: _settings),
    ),
  );
}
