import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:sonner/sonner.dart';

/// Something to try in the playground.
class const Demo(
  final String label,
  final IconData icon,
  final VoidCallback run,
);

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

/// The six kinds of toast.
final List<Demo> kinds = [
  Demo('Default', Icons.notifications_rounded, () => toast('Event created')),
  Demo(
    'Success',
    Icons.check_rounded,
    () => toast.success(
      'Changes saved',
      description: 'Everything is synced',
      action: const ToastAction(label: 'Undo', onPressed: _undone),
    ),
  ),
  Demo(
    'Info',
    Icons.info_outline_rounded,
    () => toast.info('Version 2.0 is out', description: 'Restart to update'),
  ),
  Demo(
    'Warning',
    Icons.priority_high_rounded,
    () => toast.warning(
      'Storage almost full',
      description: '95% of your space is used',
    ),
  ),
  Demo(
    'Error',
    Icons.close_rounded,
    () => toast.error(
      'Message not sent',
      description: 'Check your connection',
      action: ToastAction(
        label: 'Retry',
        onPressed: () => toast.success('Message sent'),
      ),
    ),
  ),
  Demo('Loading', Icons.hourglass_top_rounded, () {
    final id = toast.loading('Connecting…');
    Timer(const Duration(seconds: 3), () => toast.dismiss(id));
  }),
];

/// Futures, custom content and styling.
final List<Demo> recipes = [
  Demo('Wait, then succeed', Icons.cloud_upload_rounded, _wait),
  Demo('Wait, then fail', Icons.cloud_off_rounded, () => _wait(fails: true)),
  Demo('Cancel an upload', Icons.cancel_rounded, _cancellable),
  Demo(
    'Tap to open',
    Icons.ads_click_rounded,
    () => toast(
      'New message',
      description: 'Ana: Dinner at 7?',
      icon: const Icon(Icons.chat_bubble_rounded),
      onTap: () => toast.info('Chat opened'),
    ),
  ),
  Demo('With progress', Icons.download_rounded, _progress),
  Demo(
    'Action and cancel',
    Icons.touch_app_rounded,
    () => toast(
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
    'Repeat to count',
    Icons.exposure_plus_1_rounded,
    () => toast.success(
      'Added to cart',
      icon: const Icon(Icons.shopping_cart_rounded),
      options: const ToastOptions(groupDuplicates: true),
    ),
  ),
  Demo('Your own kind', Icons.local_offer_rounded, () {
    toast.promo('50% off today');
  }),
  Demo(
    'Custom shapes',
    Icons.favorite_rounded,
    () => toast(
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
    'Gradient',
    Icons.gradient_rounded,
    () => toast(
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
    'Extra content',
    Icons.music_note_rounded,
    () => toast(
      'Now playing',
      description: 'Midnight Drive',
      icon: const Icon(Icons.music_note_rounded),
      duration: const Duration(seconds: 8),
      content: const _Player(),
    ),
  ),
  Demo(
    'Any widget',
    Icons.widgets_rounded,
    () => toast.custom(
      (context, handle) => _ReplyCard(handle: handle),
      options: const ToastOptions(persist: true),
    ),
  ),
  Demo('Five at once', Icons.layers_rounded, () {
    toast('Backup started');
    toast.info('3 files changed');
    toast.warning('One file skipped');
    toast.error('Photo is too large');
    toast.success('Backup finished');
  }),
  Demo('Dismiss all', Icons.clear_all_rounded, toast.dismissAll),
];

class const _Player() extends StatefulWidget {
  @override
  State<_Player> createState() => _PlayerState();
}

class _PlayerState extends State<_Player> {
  bool _playing = true;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      IconButton.filledTonal(
        tooltip: _playing ? 'Pause' : 'Play',
        onPressed: () => setState(() => _playing = !_playing),
        icon: Icon(_playing ? Icons.pause_rounded : Icons.play_arrow_rounded),
      ),
      const SizedBox(width: 12),
      const Expanded(child: LinearProgressIndicator(value: 0.4)),
      const SizedBox(width: 12),
      const Text('1:24'),
    ],
  );
}

class const _ReplyCard({required final ToastHandle handle})
    extends StatelessWidget {
  void _send(String text) {
    handle.dismiss();
    toast.success('Reply sent', description: text.isEmpty ? null : text);
  }

  @override
  Widget build(BuildContext context) {
    final colors = ColorScheme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      color: colors.tertiaryContainer,
      shape: RoundedRectangleBorder(borderRadius: .circular(28)),
      child: Padding(
        padding: const .all(16),
        child: Column(
          mainAxisSize: .min,
          crossAxisAlignment: .stretch,
          spacing: 12,
          children: [
            Row(
              spacing: 12,
              children: [
                CircleAvatar(
                  backgroundColor: colors.tertiary,
                  foregroundColor: colors.onTertiary,
                  child: const Text('A'),
                ),
                Expanded(
                  child: Text(
                    'Ana: Dinner at 7?',
                    style: TextStyle(color: colors.onTertiaryContainer),
                  ),
                ),
                IconButton(
                  tooltip: 'Close',
                  onPressed: handle.dismiss,
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            TextField(
              onSubmitted: _send,
              decoration: const InputDecoration(
                hintText: 'Reply',
                isDense: true,
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
