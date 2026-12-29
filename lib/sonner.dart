/// Toast notifications for Flutter with Material 3 Expressive shape morphing
/// and spring motion.
///
/// Wrap your app in a [Toaster], then call [toast] from anywhere:
///
/// ```dart
/// MaterialApp(
///   builder: (context, child) => Toaster(child: child!),
///   home: const HomePage(),
/// );
///
/// toast.success('Saved', description: 'All changes synced');
/// ```
library;

export 'src/models.dart' hide ToastDataInternals;
export 'src/motion.dart' hide SpringAnimationController, SpringCurve;
export 'src/theme.dart' show ToasterThemeData;
export 'src/toast.dart';
export 'src/toast_controller.dart';
export 'src/toaster.dart';
