import 'package:material_ui/material_ui.dart';
import 'package:sonner/sonner.dart';

/// Extra content for a toast: a pretend music player.
class const Player({super.key}) extends StatefulWidget {
  @override
  State<Player> createState() => _PlayerState();
}

class _PlayerState extends State<Player> {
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

/// A whole toast of its own, with a field to reply in.
class const ReplyCard({super.key, required final ToastHandle handle})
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
