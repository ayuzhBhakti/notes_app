import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../house/house_providers.dart';
import '../house/house_strings.dart';
import '../providers.dart';
import '../services/analytics.dart';
import '../theme.dart';
import '../widgets/about_bottom_sheet.dart';
import '../widgets/track_view.dart';

/// Settings, reached from the home screen: the language of the house
/// screens, an About sheet (contact us, terms and policies), and a way out.
/// There is no name, email or photo to show: the account is a mobile number.
class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  bool _busy = false;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return TrackView(
      onView: (Analytics analytics) => analytics.profileViewed(),
      child: Scaffold(
        appBar: AppBar(title: const Text('Profile')),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: <Widget>[
            const _Header(),
            const SizedBox(height: 28),
            Padding(
              padding: const EdgeInsets.only(left: 4, bottom: 10),
              child: Text(
                'Account',
                style: theme.textTheme.labelLarge?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            Card(
              child: Column(
                children: <Widget>[
                  const Padding(
                    padding: EdgeInsets.all(16),
                    child: _LanguageRow(),
                  ),
                  const Divider(height: 1),
                  InkWell(
                    onTap: () => showAboutBottomSheet(context),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Semantics(
                        identifier: 'profile_about_button',
                        button: true,
                        container: true,
                        child: const _SettingRow(
                          icon: Icons.info_outline,
                          title: 'About Ghar AI',
                          subtitle: 'Contact us, terms and policies',
                          trailing: Icons.chevron_right,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),
            OutlinedButton.icon(
              onPressed: _busy ? null : () => _confirmSignOut(context),
              icon: const Icon(Icons.logout),
              label: const Text('Log out'),
              style: OutlinedButton.styleFrom(
                foregroundColor: theme.colorScheme.error,
                side: BorderSide(
                  color: theme.colorScheme.error.withValues(alpha: 0.4),
                ),
                minimumSize: const Size.fromHeight(56),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmSignOut(BuildContext context) async {
    final bool confirmed = await showDialog<bool>(
          context: context,
          builder: (BuildContext dialogContext) => AlertDialog(
            title: const Text('Log out?'),
            content: const Text(
              'Your plans and costs are saved with your number and will be '
              'here when you sign back in.',
            ),
            actions: <Widget>[
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () => Navigator.of(dialogContext).pop(true),
                child: const Text('Log out'),
              ),
            ],
          ),
        ) ??
        false;

    if (!confirmed) return;

    setState(() => _busy = true);
    // AppGate swaps in the mobile-number screen, which removes this route; no
    // pop is needed here.
    await ref.read(onboardingControllerProvider.notifier).signOut();
  }
}

/// The language of the house screens: Hindi or English, one tap to change.
class _LanguageRow extends ConsumerWidget {
  const _LanguageRow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final HouseLanguage current = ref.watch(houseLanguageProvider);
    final HouseStrings strings = ref.watch(houseStringsProvider);
    final ThemeData theme = Theme.of(context);
    return Row(
      children: <Widget>[
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: theme.colorScheme.primary.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(Icons.translate, color: theme.colorScheme.primary),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Text(strings.language, style: theme.textTheme.titleSmall),
        ),
        Semantics(
          identifier: 'profile_language',
          child: SegmentedButton<HouseLanguage>(
            showSelectedIcon: false,
            segments: <ButtonSegment<HouseLanguage>>[
              for (final HouseLanguage language in HouseLanguage.values)
                ButtonSegment<HouseLanguage>(
                  value: language,
                  // Each in itself, so it can be found by someone who cannot
                  // read the language the app is in.
                  label: Text(language.ownName),
                ),
            ],
            selected: <HouseLanguage>{current},
            onSelectionChanged: (Set<HouseLanguage> selected) => ref
                .read(houseLanguageProvider.notifier)
                .choose(selected.first),
          ),
        ),
      ],
    );
  }
}

/// One row of the Account card: an icon chip, a title and subtitle, and an
/// optional trailing icon (a chevron for a tappable row).
class _SettingRow extends StatelessWidget {
  const _SettingRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.trailing,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final IconData? trailing;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Row(
      children: <Widget>[
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: theme.colorScheme.primary.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(icon, color: theme.colorScheme.primary),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(title, style: theme.textTheme.titleSmall),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        if (trailing != null)
          Icon(trailing, color: theme.colorScheme.onSurfaceVariant),
      ],
    );
  }
}

/// The violet card at the top, in the launcher icon's colours.
class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 28, 24, 28),
      decoration: BoxDecoration(
        gradient: kBrandGradient,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: <Widget>[
          const Positioned(
            top: -8,
            right: -4,
            child: CircleAvatar(radius: 6, backgroundColor: kBrandAmber),
          ),
          Column(
            children: <Widget>[
              Center(
                child: Container(
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(alpha: 0.9),
                  ),
                  child: CircleAvatar(
                    radius: 42,
                    backgroundColor: theme.colorScheme.primaryContainer,
                    child: Icon(
                      Icons.person,
                      size: 44,
                      color: theme.colorScheme.onPrimaryContainer,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Signed in',
                textAlign: TextAlign.center,
                style: theme.textTheme.titleLarge?.copyWith(
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
