import 'package:flutter/material.dart';

import 'house_models.dart';
import 'house_strings.dart';

/// The user's wishes for a plan as choices (owner's decision, 2026-12-17:
/// plans are made by code, so typed wishes are replaced by these). Used on
/// the home form and in the "change choices" sheet.
///
/// "Auto" leaves a choice to the server's default for the plot. Laid out as
/// the redesign's "Your home" card (2026-12-17): a bedroom stepper, pills for
/// parking and the road's side, tiles for the extras, a Vastu switch.
class HouseChoicesEditor extends StatelessWidget {
  const HouseChoicesEditor({
    super.key,
    required this.value,
    required this.onChanged,
    required this.strings,
    required this.upperFloors,
    this.showToilets = true,
  });

  final PlanChoices value;
  final ValueChanged<PlanChoices> onChanged;
  final HouseStrings strings;

  /// Floors above the ground: a balcony is only offered with floors above.
  final int upperFloors;

  /// False on the home form, which keeps toilets under "More options".
  final bool showToilets;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final TextStyle? labelStyle = text.bodyMedium?.copyWith(fontSize: 14);
    Widget label(String words) => Padding(
          padding: const EdgeInsets.only(top: 14, bottom: 8),
          child: Text(words, style: labelStyle),
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Text(strings.l.houseChoiceBedrooms, style: labelStyle),
              ),
              _BedroomStepper(
                value: value.bedrooms,
                auto: strings.l.houseChoiceAuto,
                onChanged: (int? n) => onChanged(value.withValue('bedrooms', n)),
              ),
            ],
          ),
        ),
        if (showToilets) ...<Widget>[
          label(strings.l.houseChoiceToilets),
          HouseToiletChoices(value: value, onChanged: onChanged, strings: strings),
        ],
        label(strings.l.houseChoiceParking),
        _pills<String>(
          key: 'parking',
          current: value.parking,
          options: PlanChoices.parkingOptions,
          name: strings.parkingChoice,
        ),
        label(strings.l.houseChoiceFacing),
        _pills<String>(
          key: 'facing',
          current: value.facing,
          options: PlanChoices.facings,
          name: strings.facingName,
        ),
        label(strings.l.houseChoiceAlso),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            for (final (int i, String flag) in <String>[
              'pooja',
              if (upperFloors > 0) 'balcony',
              'study',
              'shop',
            ].indexed) ...<Widget>[
              if (i > 0) const SizedBox(width: 8),
              Expanded(
                child: _ExtraTile(
                  identifier: 'house_choice_$flag',
                  icon: _flagIcon(flag),
                  label: strings.flagName(flag),
                  selected: value.flag(flag) ?? _flagDefault(flag),
                  onTap: () => onChanged(
                    value.withValue(flag, !(value.flag(flag) ?? _flagDefault(flag))),
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 6),
        Semantics(
          identifier: 'house_choice_vastu',
          child: SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(strings.l.houseChoiceVastu, style: labelStyle),
            value: value.flag('vastu') ?? true,
            onChanged: (bool on) => onChanged(value.withValue('vastu', on)),
          ),
        ),
      ],
    );
  }

  static IconData _flagIcon(String flag) => switch (flag) {
        'pooja' => Icons.temple_hindu_outlined,
        'balcony' => Icons.balcony_outlined,
        'study' => Icons.menu_book_outlined,
        'shop' => Icons.storefront_outlined,
        _ => Icons.add,
      };

  /// What the server picks for a yes/no left alone (`resolveChoices` in
  /// `house_v2_choices.ts`): shown so the tile says what will happen. The
  /// study's default on villa plots is left to the server (shown off here).
  bool _flagDefault(String flag) => switch (flag) {
        'pooja' => true,
        'balcony' => upperFloors > 0,
        _ => false,
      };

  /// "Auto" and each option as pills, one of them selected.
  Widget _pills<T extends Object>({
    required String key,
    required T? current,
    required List<T> options,
    required String Function(T value) name,
  }) {
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: <Widget>[
        HouseChoicePill(
          identifier: 'house_choice_${key}_auto',
          label: strings.l.houseChoiceAuto,
          selected: current == null,
          onTap: () => onChanged(value.withValue(key, null)),
        ),
        for (final T option in options)
          HouseChoicePill(
            identifier: 'house_choice_${key}_$option',
            label: name(option),
            selected: current == option,
            onTap: () => onChanged(value.withValue(key, option)),
          ),
      ],
    );
  }
}

/// Toilets: Auto and the three options, as pills.
class HouseToiletChoices extends StatelessWidget {
  const HouseToiletChoices({
    super.key,
    required this.value,
    required this.onChanged,
    required this.strings,
  });

  final PlanChoices value;
  final ValueChanged<PlanChoices> onChanged;
  final HouseStrings strings;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: <Widget>[
        HouseChoicePill(
          identifier: 'house_choice_toilets_auto',
          label: strings.l.houseChoiceAuto,
          selected: value.toilets == null,
          onTap: () => onChanged(value.withValue('toilets', null)),
        ),
        for (final String option in PlanChoices.toiletOptions)
          HouseChoicePill(
            identifier: 'house_choice_toilets_$option',
            label: strings.toiletChoice(option),
            selected: value.toilets == option,
            onTap: () => onChanged(value.withValue('toilets', option)),
          ),
      ],
    );
  }
}

/// A rounded choice: violet when chosen, white with a thin line otherwise.
class HouseChoicePill extends StatelessWidget {
  const HouseChoicePill({
    super.key,
    required this.identifier,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String identifier;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    return Semantics(
      identifier: identifier,
      button: true,
      selected: selected,
      excludeSemantics: true,
      label: label,
      child: Material(
        color: selected ? colors.primary : colors.surfaceContainerLowest,
        shape: StadiumBorder(
          side: selected
              ? BorderSide.none
              : BorderSide(color: colors.outlineVariant),
        ),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 40, minHeight: 38),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Center(
                widthFactor: 1,
                child: Text(
                  label,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w500,
                    color: selected ? colors.onPrimary : colors.onSurface,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// − n +, with Auto before 1: the server picks for the plot until asked.
class _BedroomStepper extends StatelessWidget {
  const _BedroomStepper({
    required this.value,
    required this.auto,
    required this.onChanged,
  });

  final int? value;
  final String auto;
  final ValueChanged<int?> onChanged;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final int? n = value;
    final bool canLess = n != null;
    final bool canMore = n == null || n < PlanChoices.maxBedrooms;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Semantics(
          identifier: 'house_choice_bedrooms_less',
          child: IconButton.outlined(
            onPressed: canLess
                ? () => onChanged(n == PlanChoices.minBedrooms ? null : n - 1)
                : null,
            icon: const Icon(Icons.remove),
            color: colors.primary,
            style: IconButton.styleFrom(
              side: BorderSide(color: colors.outlineVariant),
              backgroundColor: colors.surfaceContainerLowest,
            ),
          ),
        ),
        SizedBox(
          width: 52,
          child: Semantics(
            identifier: 'house_choice_bedrooms_value',
            liveRegion: true,
            child: Text(
              n == null ? auto : '$n',
              textAlign: TextAlign.center,
              style: theme.textTheme.titleLarge?.copyWith(
                fontSize: n == null ? 15 : 20,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
        Semantics(
          identifier: 'house_choice_bedrooms_more',
          child: IconButton.filled(
            onPressed: canMore
                ? () => onChanged(n == null ? PlanChoices.minBedrooms : n + 1)
                : null,
            icon: const Icon(Icons.add),
          ),
        ),
      ],
    );
  }
}

/// One of the extras (pooja, balcony, study, shop): an icon over its name,
/// filled violet when wanted.
class _ExtraTile extends StatelessWidget {
  const _ExtraTile({
    required this.identifier,
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String identifier;
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final Color ink = selected ? colors.onPrimary : colors.onSurface;
    return Semantics(
      identifier: identifier,
      button: true,
      selected: selected,
      excludeSemantics: true,
      label: label,
      child: Material(
        color: selected ? colors.primary : colors.surfaceContainerLowest,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: selected
              ? BorderSide.none
              : BorderSide(color: colors.outlineVariant),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
            child: Column(
              children: <Widget>[
                Icon(icon, size: 20, color: selected ? ink : colors.primary),
                const SizedBox(height: 4),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: ink,
                    height: 1.2,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
