/// Toast notifications for Flutter with Material 3 Expressive shape morphing
/// and spring motion.
///
/// Call [toast] from anywhere:
///
/// ```dart
/// toast.success('Saved', description: 'All changes synced');
/// ```
library;

export 'src/models.dart' hide ToastDataInternals;
export 'src/motion.dart' hide SpringAnimationController, SpringCurve;
export 'src/toast.dart';
export 'src/toast_controller.dart';
