import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:sonner/sonner.dart';

import 'widgets/toast_widgets.dart';

/// Something to try, and the code behind it.
class const Demo({
  required final String label,
  required final String description,
  required final IconData icon,

  /// The shape behind [icon].
  required final RoundedPolygon shape,

  /// A short version of [run] to copy.
  required final String code,
  required final ValueChanged<BuildContext> run,

  /// Colors the demo's card. Defaults to the app's own colors.
  final Color? color,
});

/// An app's own kind of toast, which reads like a built-in one.
extension AppToasts on Toast {
  /// Shows a promotion.
  Object promo(String title) => this(
    title,
    options: const ToastOptions(
      color: Colors.pink,
      icon: Icon(Icons.local_offer_rounded),
    ),
  );
}

void _undone() => toast('Undone', icon: const Icon(Icons.undo_rounded));

Future<String> _upload({bool fails = false}) async {
  await Future<void>.delayed(const Duration(milliseconds: 2500));
  if (fails) throw TimeoutException('The server took too long');
  return 'holiday.jpg';
}

void _wait({bool fails = false}) => toast.wait(
  _upload(fails: fails),
  loading: 'Uploading photo…',
  success: (name) => ToastMessage('Photo uploaded', description: name),
  error: (error, _) => ToastMessage(
    'Upload failed',
    description: 'The server took too long',
    action: ToastAction(label: 'Retry', onPressed: _wait),
  ),
);

Future<void> _progress() async {
  final progress = ValueNotifier(0.0);
  Future<void> download() async {
    while (progress.value < 1) {
      await Future<void>.delayed(const Duration(milliseconds: 120));
      progress.value = (progress.value + 0.04).clamp(0, 1);
    }
  }

  await toast.wait(
    download(),
    loading: 'Downloading update…',
    progress: progress,
    success: (_) => const ToastMessage('Ready to install'),
  );
}

void _cancellable() {
  final canceled = Completer<String>();
  toast.wait(
    Future.any([_upload(), canceled.future]),
    loading: 'Uploading photo…',
    cancel: ToastAction(
      label: 'Cancel',
      onPressed: () {
        canceled.complete('');
        toast('Upload canceled');
      },
    ),
    success: (name) => ToastMessage('Photo uploaded', description: name),
  );
}

String _because(ToastClosedReason reason) => switch (reason) {
  .timeout => 'Its time ran out',
  .swipe => 'You swiped it away',
  .tap => 'You tapped it',
  .closeButton => 'You pressed the close button',
  .action => 'You pressed the action',
  .cancel => 'You pressed cancel',
  .dismiss => 'The app dismissed it',
};

/// The six kinds of toast.
final List<Demo> kinds = [
  Demo(
    label: 'Default',
    description: 'Just so you know',
    icon: Icons.notifications_rounded,
    shape: MaterialShapes.circle,
    code: "toast('Event created');",
    run: (_) => toast('Event created'),
  ),
  Demo(
    label: 'Success',
    description: 'It worked',
    icon: Icons.check_rounded,
    shape: MaterialShapes.cookie9Sided,
    color: Colors.green,
    code: '''
toast.success(
  'Changes saved',
  description: 'Everything is synced',
  action: ToastAction(label: 'Undo', onPressed: undo),
);''',
    run: (_) => toast.success(
      'Changes saved',
      description: 'Everything is synced',
      action: const ToastAction(label: 'Undo', onPressed: _undone),
    ),
  ),
  Demo(
    label: 'Info',
    description: 'Good to know',
    icon: Icons.info_outline_rounded,
    shape: MaterialShapes.clover4Leaf,
    color: Colors.blue,
    code: '''
toast.info(
  'Version 2.0 is out',
  description: 'Restart to update',
);''',
    run: (_) =>
        toast.info('Version 2.0 is out', description: 'Restart to update'),
  ),
  Demo(
    label: 'Warning',
    description: 'Watch out',
    icon: Icons.priority_high_rounded,
    shape: MaterialShapes.triangle,
    color: Colors.orange,
    code: '''
toast.warning(
  'Storage almost full',
  description: '95% of your space is used',
);''',
    run: (_) => toast.warning(
      'Storage almost full',
      description: '95% of your space is used',
    ),
  ),
  Demo(
    label: 'Error',
    description: 'Something broke',
    icon: Icons.close_rounded,
    shape: MaterialShapes.softBurst,
    color: Colors.red,
    code: '''
toast.error(
  'Message not sent',
  description: 'Check your connection',
  action: ToastAction(label: 'Retry', onPressed: send),
);''',
    run: (_) => toast.error(
      'Message not sent',
      description: 'Check your connection',
      action: ToastAction(
        label: 'Retry',
        onPressed: () => toast.success('Message sent'),
      ),
    ),
  ),
  Demo(
    label: 'Loading',
    description: 'Hang tight',
    icon: Icons.hourglass_top_rounded,
    shape: MaterialShapes.pentagon,
    color: Colors.purple,
    code: '''
final id = toast.loading('Connecting…');

// Later:
toast.dismiss(id);''',
    run: (_) {
      final id = toast.loading('Connecting…');
      Timer(const Duration(seconds: 3), () => toast.dismiss(id));
    },
  ),
];

/// What toasts can do.
final List<Demo> actions = [
  Demo(
    label: 'Action and cancel',
    description: 'Ask, then wait for an answer',
    icon: Icons.touch_app_rounded,
    shape: MaterialShapes.cookie4Sided,
    code: '''
toast(
  'Delete 3 photos?',
  persist: true,
  action: ToastAction(label: 'Delete', onPressed: delete),
  cancel: ToastAction(label: 'Keep', onPressed: () {}),
);''',
    run: (_) => toast(
      'Delete 3 photos?',
      icon: const Icon(Icons.delete_rounded),
      persist: true,
      action: ToastAction(
        label: 'Delete',
        onPressed: () => toast.success('Photos deleted'),
      ),
      cancel: ToastAction(label: 'Keep', onPressed: () {}),
    ),
  ),
  Demo(
    label: 'Tap to open',
    description: 'The whole toast is a button',
    icon: Icons.ads_click_rounded,
    shape: MaterialShapes.sunny,
    code: '''
toast(
  'New message',
  description: 'Ana: Dinner at 7?',
  onTap: openChat,
);''',
    run: (_) => toast(
      'New message',
      description: 'Ana: Dinner at 7?',
      icon: const Icon(Icons.chat_bubble_rounded),
      onTap: () => toast.info('Chat opened'),
    ),
  ),
  Demo(
    label: 'Update in place',
    description: 'One toast, new news',
    icon: Icons.autorenew_rounded,
    shape: MaterialShapes.cookie12Sided,
    code: '''
final id = toast.loading('Connecting…');

// Later, on the same toast:
toast.success('Connected', id: id);''',
    run: (_) {
      final id = toast.loading('Connecting…');
      Timer(
        const Duration(seconds: 2),
        () => toast.success('Connected', id: id),
      );
    },
  ),
  Demo(
    label: 'Count repeats',
    description: 'Tap a few times',
    icon: Icons.exposure_plus_1_rounded,
    shape: MaterialShapes.gem,
    code: '''
toast.success(
  'Added to cart',
  options: const ToastOptions(groupDuplicates: true),
);''',
    run: (_) => toast.success(
      'Added to cart',
      icon: const Icon(Icons.shopping_cart_rounded),
      options: const ToastOptions(groupDuplicates: true),
    ),
  ),
  Demo(
    label: 'Five at once',
    description: 'Hover or tap the stack to spread it',
    icon: Icons.layers_rounded,
    shape: MaterialShapes.puffy,
    code: '''
toast('Backup started');
toast.info('3 files changed');
toast.warning('One file skipped');
toast.error('Photo is too large');
toast.success('Backup finished');''',
    run: (_) {
      toast('Backup started');
      toast.info('3 files changed');
      toast.warning('One file skipped');
      toast.error('Photo is too large');
      toast.success('Backup finished');
    },
  ),
  Demo(
    label: 'Over a dialog',
    description: 'Toasts stay on top',
    icon: Icons.web_asset_rounded,
    shape: MaterialShapes.arch,
    code: '''
// Works because the Toaster is above the navigator:
MaterialApp(
  builder: (context, child) => Toaster(child: child!),
);''',
    run: (context) => showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.web_asset_rounded),
        title: const Text('A dialog'),
        content: const Text('Toasts appear above it, and stay tappable.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
          FilledButton(
            onPressed: () => toast.success('Still on top'),
            child: const Text('Show a toast'),
          ),
        ],
      ),
    ),
  ),
  Demo(
    label: 'Why it closed',
    description: 'Swipe it, close it or wait',
    icon: Icons.question_mark_rounded,
    shape: MaterialShapes.clover8Leaf,
    code: '''
toast(
  'Close me',
  showCloseIcon: true,
  onClosed: (reason) => debugPrint(reason.name),
);''',
    run: (_) => toast(
      'Close me any way you like',
      showCloseIcon: true,
      onClosed: (reason) => toast.info('Closed', description: _because(reason)),
    ),
  ),
  Demo(
    label: 'Dismiss all',
    description: 'Clear the table',
    icon: Icons.clear_all_rounded,
    shape: MaterialShapes.slanted,
    code: 'toast.dismissAll();',
    run: (_) => toast.dismissAll(),
  ),
];

/// Toasts that follow a [Future].
final List<Demo> futures = [
  Demo(
    label: 'It works out',
    description: 'A loader that morphs into a success',
    icon: Icons.cloud_upload_rounded,
    shape: MaterialShapes.cookie9Sided,
    color: Colors.green,
    code: '''
final name = await toast.wait(
  upload(),
  loading: 'Uploading photo…',
  success: (name) => ToastMessage(
    'Photo uploaded',
    description: name,
  ),
);''',
    run: (_) => _wait(),
  ),
  Demo(
    label: 'It fails',
    description: 'An error, with a way to retry',
    icon: Icons.cloud_off_rounded,
    shape: MaterialShapes.softBurst,
    color: Colors.red,
    code: '''
toast.wait(
  upload(),
  loading: 'Uploading photo…',
  success: (name) => ToastMessage('Photo uploaded'),
  error: (error, stackTrace) => ToastMessage(
    'Upload failed',
    action: ToastAction(label: 'Retry', onPressed: retry),
  ),
);''',
    run: (_) => _wait(fails: true),
  ),
  Demo(
    label: 'With progress',
    description: 'A loader that fills up',
    icon: Icons.download_rounded,
    shape: MaterialShapes.clover4Leaf,
    color: Colors.blue,
    code: '''
final progress = ValueNotifier(0.0);

toast.wait(
  download(onProgress: (value) => progress.value = value),
  loading: 'Downloading update…',
  progress: progress,
  success: (_) => const ToastMessage('Ready to install'),
);''',
    run: (_) => _progress(),
  ),
  Demo(
    label: 'Changed your mind',
    description: 'A cancel button while it loads',
    icon: Icons.cancel_rounded,
    shape: MaterialShapes.pentagon,
    color: Colors.orange,
    code: '''
toast.wait(
  request.send(),
  loading: 'Uploading photo…',
  cancel: ToastAction(
    label: 'Cancel',
    onPressed: request.abort,
  ),
  success: (_) => const ToastMessage('Photo uploaded'),
);''',
    run: (_) => _cancellable(),
  ),
];

/// Colors, shapes and content.
final List<Demo> styles = [
  Demo(
    label: 'Rich colors',
    description: 'The whole surface joins in',
    icon: Icons.palette_rounded,
    shape: MaterialShapes.cookie9Sided,
    code: '''
toast.success(
  'Changes saved',
  options: const ToastOptions(richColors: true),
);''',
    run: (_) => toast.success(
      'Changes saved',
      options: const ToastOptions(richColors: true),
    ),
  ),
  Demo(
    label: 'Inverted',
    description: 'Like a classic snackbar',
    icon: Icons.contrast_rounded,
    shape: MaterialShapes.semiCircle,
    code: '''
toast(
  'Link copied',
  options: const ToastOptions(invert: true),
);''',
    run: (_) => toast(
      'Link copied',
      icon: const Icon(Icons.link_rounded),
      options: const ToastOptions(invert: true),
    ),
  ),
  Demo(
    label: 'One color',
    description: 'Everything derives from it',
    icon: Icons.water_drop_rounded,
    shape: MaterialShapes.flower,
    code: "toast('New message', color: Colors.teal);",
    run: (_) => toast(
      'New message',
      description: 'Surface, text and badge from one color',
      icon: const Icon(Icons.chat_bubble_rounded),
      color: Colors.teal,
    ),
  ),
  Demo(
    label: 'Gradient',
    description: 'Or any other decoration',
    icon: Icons.gradient_rounded,
    shape: MaterialShapes.sunny,
    code: '''
toast(
  'Level up!',
  style: const ToastStyle(
    foregroundColor: Colors.white,
    badgeColor: Colors.amber,
    decoration: BoxDecoration(
      gradient: LinearGradient(
        colors: [Color(0xFF4527A0), Color(0xFFAD1457)],
      ),
    ),
  ),
);''',
    run: (_) => toast(
      'Level up!',
      description: 'You reached level 12',
      icon: const Icon(Icons.star_rounded),
      style: ToastStyle(
        foregroundColor: Colors.white,
        badgeColor: Colors.amber,
        badgeForegroundColor: Colors.black,
        badgeShapes: [MaterialShapes.circle, MaterialShapes.sunny],
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF4527A0), Color(0xFFAD1457)],
          ),
        ),
      ),
    ),
  ),
  Demo(
    label: 'Custom shapes',
    description: 'Circle, flower, heart',
    icon: Icons.favorite_rounded,
    shape: MaterialShapes.heart,
    code: '''
toast(
  'Ana liked your photo',
  icon: const Icon(Icons.favorite_rounded),
  style: ToastStyle(
    badgeShapes: [
      MaterialShapes.circle,
      MaterialShapes.flower,
      MaterialShapes.heart,
    ],
  ),
);''',
    run: (_) => toast(
      'Ana liked your photo',
      icon: const Icon(Icons.favorite_rounded),
      style: ToastStyle(
        badgeShapes: [
          MaterialShapes.circle,
          MaterialShapes.flower,
          MaterialShapes.heart,
        ],
        badgeColor: Colors.red.shade700,
        badgeForegroundColor: Colors.white,
      ),
    ),
  ),
  Demo(
    label: 'Extra content',
    description: 'A tiny music player',
    icon: Icons.music_note_rounded,
    shape: MaterialShapes.cookie6Sided,
    code: '''
toast(
  'Now playing',
  description: 'Midnight Drive',
  content: const LinearProgressIndicator(value: 0.4),
);''',
    run: (_) => toast(
      'Now playing',
      description: 'Midnight Drive',
      icon: const Icon(Icons.music_note_rounded),
      duration: const Duration(seconds: 8),
      content: const Player(),
    ),
  ),
  Demo(
    label: 'Any widget',
    description: 'Reply without leaving',
    icon: Icons.widgets_rounded,
    shape: MaterialShapes.puffyDiamond,
    code: '''
toast.custom(
  (context, handle) => ReplyCard(handle: handle),
  options: const ToastOptions(persist: true),
);''',
    run: (_) => toast.custom(
      (context, handle) => ReplyCard(handle: handle),
      options: const ToastOptions(persist: true),
    ),
  ),
  Demo(
    label: 'Your own kind',
    description: 'Add toast.promo() to your app',
    icon: Icons.local_offer_rounded,
    shape: MaterialShapes.clamShell,
    code: '''
extension AppToasts on Toast {
  Object promo(String title) => this(
    title,
    options: const ToastOptions(
      color: Colors.pink,
      icon: Icon(Icons.local_offer),
    ),
  );
}

toast.promo('50% off today');''',
    run: (_) => toast.promo('50% off today'),
  ),
];
