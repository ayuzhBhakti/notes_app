import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/app_localizations.dart';
import '../../models/app_language.dart';
import '../../providers.dart';
import '../../widgets/brand.dart';

/// Choose the app's language, laid out as Kisan Bhai's (owner's decision,
/// 2026-12-16): two picture cards a row, the title in the current language
/// with English under it, Continue pinned at the foot.
///
/// The first screen of a fresh install, rendered by AppGate until a language
/// is chosen ([fromSettings] false); and Settings → Language, pushed as a
/// route that Continue closes ([fromSettings] true).
class LanguageScreen extends ConsumerStatefulWidget {
  const LanguageScreen({super.key, this.fromSettings = false});

  final bool fromSettings;

  @override
  ConsumerState<LanguageScreen> createState() => _LanguageScreenState();
}

class _LanguageScreenState extends ConsumerState<LanguageScreen> {
  late AppLanguage _picked = ref.read(appLanguageProvider);

  void _continue() {
    // Captured first: choosing rebuilds the app in the new language.
    final NavigatorState navigator = Navigator.of(context);
    ref.read(languageSettingProvider.notifier).choose(
          _picked,
          from: widget.fromSettings ? 'settings' : 'onboarding',
        );
    // In the entry flow AppGate moves on by itself (it renders from the
    // choice); from Settings, back to where the user came from.
    if (widget.fromSettings) navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    return Scaffold(
      appBar: widget.fromSettings ? AppBar(title: Text(l.language)) : null,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Expanded(
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  20,
                  widget.fromSettings ? 8 : 28,
                  20,
                  16,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    if (!widget.fromSettings) ...<Widget>[
                      const Align(
                        alignment: Alignment.centerLeft,
                        child: BrandHeader(),
                      ),
                      const SizedBox(height: 20),
                    ],
                    Semantics(
                      header: true,
                      child: Text(
                        l.languageTitle,
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      l.languageSubtitle,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Semantics(label: l.language, child: _grid()),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
              child: Semantics(
                identifier: 'language_continue',
                button: true,
                child: SizedBox(
                  height: 56,
                  child: FilledButton(
                    onPressed: _continue,
                    style: FilledButton.styleFrom(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      textStyle: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: <Widget>[
                        Flexible(
                          child: Text(
                            l.continueLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Icon(Icons.arrow_forward_rounded),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Two cards a row; the list scrolls above the pinned Continue button.
  Widget _grid() => GridView(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          mainAxisExtent: _LanguageCard.height,
        ),
        children: <Widget>[
          for (final AppLanguage language in AppLanguage.values)
            _LanguageCard(
              language: language,
              selected: language == _picked,
              onTap: () => setState(() => _picked = language),
            ),
        ],
      );
}

/// One language: its picture filling the card, a white fade at the top, its
/// own name over its English name, and a round check at the top right; a
/// border in the theme colour when picked. Kisan Bhai's card.
class _LanguageCard extends StatelessWidget {
  const _LanguageCard({
    required this.language,
    required this.selected,
    required this.onTap,
  });

  /// Kisan Bhai's height, so 8 cards scroll little on small phones.
  static const double height = 132;
  static const BorderRadius _radius = BorderRadius.all(Radius.circular(18));

  final AppLanguage language;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    return Semantics(
      identifier: 'language_card_${language.code}',
      container: true,
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      label: '${language.ownName}, ${language.englishName}',
      excludeSemantics: true,
      child: ClipRRect(
        borderRadius: _radius,
        child: Stack(
          fit: StackFit.expand,
          children: <Widget>[
            Image.asset(
              language.cardImage,
              fit: BoxFit.cover,
              excludeFromSemantics: true,
              // A missing picture leaves a plain card, never an error box.
              errorBuilder: (BuildContext _, Object _, StackTrace? _) =>
                  ColoredBox(color: colors.surfaceContainerHighest),
            ),
            // Fixed white, not the theme: the names sit on the photo.
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: <Color>[Color(0xD9FFFFFF), Color(0x00FFFFFF)],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 12, 0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Expanded(child: _Names(language: language)),
                  const SizedBox(width: 8),
                  _Check(selected: selected, color: colors.primary),
                ],
              ),
            ),
            Material(
              type: MaterialType.transparency,
              child: InkWell(
                onTap: onTap,
                customBorder:
                    const RoundedRectangleBorder(borderRadius: _radius),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: _radius,
                    border: selected
                        ? Border.all(color: colors.primary, width: 2.5)
                        : null,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Names extends StatelessWidget {
  const _Names({required this.language});

  final AppLanguage language;

  // Dark on the white fade, whatever the theme: the card is a photo.
  static const Color _ink = Color(0xFF1C1B1F);
  static const Color _inkMuted = Color(0xFF49454F);

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            language.ownName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 18,
              height: 24 / 18,
              fontWeight: FontWeight.w700,
              color: _ink,
            ),
          ),
          Text(
            language.englishName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 13, color: _inkMuted),
          ),
        ],
      );
}

/// An empty ring, or a filled circle with a white check when picked.
class _Check extends StatelessWidget {
  const _Check({required this.selected, required this.color});

  final bool selected;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        width: 24,
        height: 24,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: selected ? color : Colors.transparent,
          border:
              selected ? null : Border.all(color: _Names._ink, width: 2),
        ),
        child: selected
            ? const Icon(Icons.check_rounded, size: 16, color: Colors.white)
            : null,
      );
}
