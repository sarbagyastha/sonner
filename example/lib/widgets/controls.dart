import 'package:material_ui/material_ui.dart';
import 'package:sonner/sonner.dart';

/// A titled card of settings.
class const ControlGroup({
  super.key,
  required final String title,
  required final IconData icon,
  required final List<Widget> children,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final colors = ColorScheme.of(context);
    return Material(
      color: colors.surfaceContainer,
      borderRadius: .circular(28),
      clipBehavior: .antiAlias,
      child: Padding(
        padding: const .symmetric(vertical: 20),
        child: Column(
          crossAxisAlignment: .stretch,
          children: [
            Padding(
              padding: const .symmetric(horizontal: 20),
              child: Row(
                spacing: 12,
                children: [
                  Icon(icon, color: colors.primary),
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        title,
                        style: TextTheme.of(context).titleLargeEmphasized,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            ...children,
          ],
        ),
      ),
    );
  }
}

/// A setting that is on or off.
class const ToggleControl({
  super.key,
  required final String label,
  final String? hint,
  required final bool value,
  required final ValueChanged<bool> onChanged,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => SwitchListTile(
    contentPadding: const .symmetric(horizontal: 20),
    title: Text(label),
    subtitle: hint == null ? null : Text(hint!),
    value: value,
    onChanged: onChanged,
    thumbIcon: const WidgetStateProperty<Icon?>.fromMap({
      WidgetState.selected: Icon(Icons.check_rounded),
    }),
  );
}

/// A setting with a range of values.
class const SliderControl({
  super.key,
  required final String label,
  required final double value,
  required final ValueChanged<double> onChanged,
  required final double max,
  final double min = 0,
  final int? divisions,
  final String unit = '',
}) extends StatelessWidget {
  String _format(double value) => value == value.roundToDouble()
      ? '${value.round()}$unit'
      : '${value.toStringAsFixed(1)}$unit';

  @override
  Widget build(BuildContext context) {
    final text = TextTheme.of(context);
    return Padding(
      padding: const .fromLTRB(20, 8, 20, 4),
      child: Column(
        crossAxisAlignment: .stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text(label, style: text.bodyLarge)),
              Text(
                _format(value),
                style: text.titleMediumEmphasized?.copyWith(
                  color: ColorScheme.of(context).primary,
                ),
              ),
            ],
          ),
          Slider(
            padding: const .symmetric(vertical: 8, horizontal: 4),
            value: value,
            min: min,
            max: max,
            divisions: divisions,
            onChanged: onChanged,
            semanticFormatterCallback: (value) => '$label ${_format(value)}',
          ),
        ],
      ),
    );
  }
}

/// A setting with a few named values. The chosen button changes shape.
class const ChoiceControl<T>({
  super.key,
  final String? label,
  required final T value,
  required final Map<T, String> choices,
  required final ValueChanged<T> onChanged,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const .fromLTRB(20, 8, 20, 8),
    child: Column(
      crossAxisAlignment: .start,
      spacing: 8,
      children: [
        if (label != null) Text(label!, style: TextTheme.of(context).bodyLarge),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final MapEntry(key: choice, value: name) in choices.entries)
              FilledButton(
                isSelected: choice == value,
                onPressed: () => onChanged(choice),
                child: Text(name),
              ),
          ],
        ),
      ],
    ),
  );
}

/// A tiny screen with a spot for each position.
class const PositionControl({
  super.key,
  required final ToastPosition value,
  required final ValueChanged<ToastPosition> onChanged,
}) extends StatelessWidget {
  static const _names = {
    ToastPosition.topStart: 'Top start',
    ToastPosition.topCenter: 'Top center',
    ToastPosition.topEnd: 'Top end',
    ToastPosition.bottomStart: 'Bottom start',
    ToastPosition.bottomCenter: 'Bottom center',
    ToastPosition.bottomEnd: 'Bottom end',
  };

  @override
  Widget build(BuildContext context) {
    final colors = ColorScheme.of(context);
    Widget row(Iterable<ToastPosition> positions) => Row(
      spacing: 6,
      children: [
        for (final position in positions)
          Expanded(
            child: Semantics(
              button: true,
              selected: position == value,
              label: _names[position],
              child: Tooltip(
                message: _names[position],
                excludeFromSemantics: true,
                child: AnimatedContainer(
                  duration: MediaQuery.disableAnimationsOf(context)
                      ? Duration.zero
                      : const Duration(milliseconds: 250),
                  curve: Easing.emphasizedDecelerate,
                  height: 48,
                  clipBehavior: .antiAlias,
                  decoration: BoxDecoration(
                    color: position == value
                        ? colors.primary
                        : colors.surfaceContainerHighest,
                    borderRadius: .circular(position == value ? 24 : 12),
                  ),
                  child: Material(
                    type: .transparency,
                    child: InkWell(
                      onTap: () => onChanged(position),
                      // A tiny toast where the real ones will be.
                      child: Padding(
                        padding: const .all(12),
                        child: Align(
                          alignment: position.alignment,
                          child: SizedBox(
                            width: 28,
                            height: 8,
                            child: DecoratedBox(
                              decoration: ShapeDecoration(
                                shape: const StadiumBorder(),
                                color: position == value
                                    ? colors.onPrimary
                                    : colors.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
    return Padding(
      padding: const .symmetric(horizontal: 20, vertical: 8),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.surface,
          border: Border.all(color: colors.outlineVariant, width: 2),
          borderRadius: .circular(24),
        ),
        child: Padding(
          padding: const .all(10),
          child: Column(
            spacing: 28,
            children: [
              row(ToastPosition.values.where((position) => position.isTop)),
              row(ToastPosition.values.where((position) => !position.isTop)),
            ],
          ),
        ),
      ),
    );
  }
}
