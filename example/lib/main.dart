import 'package:material_ui/material_ui.dart';
import 'package:sonner/sonner.dart';

import 'playground.dart';
import 'settings.dart';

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
      theme: ThemeData(colorScheme: .fromSeed(seedColor: _settings.seed)),
      darkTheme: ThemeData(
        colorScheme: .fromSeed(seedColor: _settings.seed, brightness: .dark),
      ),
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
          child: child!,
        ),
      ),
      home: Playground(settings: _settings),
    ),
  );
}
