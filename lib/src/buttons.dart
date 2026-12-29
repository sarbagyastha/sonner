import 'package:material_ui/material_ui.dart';

import 'models.dart';

/// An action or cancel button that follows the app's button themes.
class const ToastButton({
  super.key,
  required final ToastAction action,
  required final VoidCallback onPressed,

  /// Whether this is the main button.
  required final bool primary,

  /// The toast's look, of which the button styles are used.
  required final ToastStyle style,

  /// Whether to follow the toast's colours instead of the app's.
  required final bool colored,

  /// Whether to change shape while pressed.
  required final bool morph,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final label = Text(action.label, maxLines: 1, overflow: .ellipsis);
    const size = ButtonStyle(sizeVariant: .xSmall);
    if (primary) {
      final theme = FilledButtonTheme.of(context);
      final base = !colored
          ? size
          : FilledButton.styleFrom(
              backgroundColor: style.badgeColor,
              foregroundColor: style.badgeForegroundColor,
            ).merge(size);
      final button = FilledButton(
        onPressed: onPressed,
        style: _join([base, style.actionStyle, action.style]),
        child: label,
      );
      if (!morph || theme.variant != null || theme.style?.shape != null) {
        return button;
      }
      return FilledButtonTheme(
        data: FilledButtonThemeData(
          style: theme.style,
          variant: .material3Expressive,
        ),
        child: button,
      );
    }
    final theme = TextButtonTheme.of(context);
    final base = !colored
        ? size
        : TextButton.styleFrom(foregroundColor: style.foregroundColor)
              .merge(size);
    final button = TextButton(
      onPressed: onPressed,
      style: _join([base, style.cancelStyle, action.style]),
      child: label,
    );
    if (!morph || theme.variant != null || theme.style?.shape != null) {
      return button;
    }
    return TextButtonTheme(
      data: TextButtonThemeData(
        style: theme.style,
        variant: .material3Expressive,
      ),
      child: button,
    );
  }
}

/// The button that closes a toast.
class const ToastCloseButton({
  super.key,
  required final VoidCallback onPressed,
  required final String label,
  required final ToastStyle style,
  required final bool morph,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = IconButtonTheme.of(context);
    final button = IconButton(
      onPressed: onPressed,
      tooltip: label,
      icon: const Icon(Icons.close_rounded),
      style: _join([
        IconButton.styleFrom(foregroundColor: style.descriptionColor)
            .merge(const ButtonStyle(sizeVariant: .xSmall)),
        style.closeStyle,
      ]),
    );
    if (!morph || theme.variant != null || theme.style?.shape != null) {
      return button;
    }
    return IconButtonTheme(
      data: IconButtonThemeData(
        style: theme.style,
        variant: .material3Expressive,
      ),
      child: button,
    );
  }
}

/// Merges styles, with later ones taking precedence.
ButtonStyle _join(List<ButtonStyle?> styles) => styles.nonNulls.fold(
  const ButtonStyle(),
  (result, style) => style.merge(result),
);
