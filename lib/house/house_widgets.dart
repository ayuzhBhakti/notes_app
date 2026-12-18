import 'package:flutter/material.dart';

/// Choices side by side on a grey track, the chosen one a raised white
/// button (floors, build quality).
class HouseSegmentTrack<T> extends StatelessWidget {
  const HouseSegmentTrack({
    super.key,
    required this.options,
    required this.selected,
    required this.label,
    required this.onSelected,
    this.identifierOf,
  });

  final List<T> options;
  final T selected;
  final String Function(T value) label;
  final ValueChanged<T> onSelected;

  /// A Maestro/test identifier for an option, when it needs one.
  final String? Function(T value)? identifierOf;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: <Widget>[
          for (final (int i, T option) in options.indexed) ...<Widget>[
            if (i > 0) const SizedBox(width: 4),
            Expanded(
              child: Semantics(
                identifier: identifierOf?.call(option),
                button: true,
                selected: option == selected,
                child: Material(
                  color: option == selected
                      ? colors.surfaceContainerLowest
                      : Colors.transparent,
                  elevation: option == selected ? 1 : 0,
                  shadowColor: colors.shadow.withValues(alpha: 0.4),
                  borderRadius: BorderRadius.circular(11),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(11),
                    onTap: () => onSelected(option),
                    child: SizedBox(
                      height: 40,
                      child: Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          // One line, shrunk to fit: a long word (Malayalam
                          // "Standard") must not break in the middle.
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              label(option),
                              maxLines: 1,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: option == selected
                                    ? colors.primary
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
          ],
        ],
      ),
    );
  }
}
