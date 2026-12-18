import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../house/house_models.dart';
import '../house/house_providers.dart';
import '../l10n/app_localizations.dart';
import '../models/app_info.dart';
import '../models/app_language.dart';
import '../models/onboarding.dart';
import '../models/signed_in_phone.dart';
import '../providers.dart';
import '../services/analytics.dart';
import '../widgets/legal_links.dart';
import '../widgets/track_view.dart';
import 'onboarding/language_screen.dart';

/// Settings, reached from the home screen (the "3b · Settings" board of the
/// 2026-12-17 redesign): who is signed in, today's plans and the plots
/// saved, then language, help, email and the policies, and a way out.
/// There is no subscription card and no way to cancel here, by decision:
/// AutoPay is stopped in the user's UPI app.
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
    final AppLocalizations l = AppLocalizations.of(context);
    final ColorScheme colors = theme.colorScheme;

    return TrackView(
      onView: (Analytics analytics) => analytics.profileViewed(),
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            l.houseSettings,
            style: theme.textTheme.titleLarge?.copyWith(
              fontSize: 20,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        body: SafeArea(
          top: false,
          child: Column(
            children: <Widget>[
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                  children: <Widget>[
                    const _AccountCard(),
                    const SizedBox(height: 12),
                    const _StatTiles(),
                    const SizedBox(height: 12),
                    _RowsCard(
                      children: <Widget>[
                        const _LanguageRow(),
                        _SettingRow(
                          identifier: 'profile_help_row',
                          icon: Icons.call_outlined,
                          title: l.profileHelp,
                          onTap: () => _showHelp(context),
                        ),
                        _SettingRow(
                          identifier: 'profile_email_row',
                          icon: Icons.mail_outline,
                          title: l.emailUs,
                          onTap: () => openLegalPage(kSupportEmailUri),
                        ),
                        _SettingRow(
                          identifier: 'profile_policies_row',
                          icon: Icons.description_outlined,
                          title: l.profilePolicies,
                          onTap: () => _showPolicies(context),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: Column(
                  children: <Widget>[
                    Semantics(
                      identifier: 'profile_logout_button',
                      child: OutlinedButton.icon(
                        onPressed:
                            _busy ? null : () => _confirmSignOut(context),
                        icon: const Icon(Icons.logout, size: 18),
                        label: Text(l.logOut),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: colors.error,
                          backgroundColor: colors.surfaceContainerLowest,
                          side: BorderSide(
                            color: colors.error.withValues(alpha: 0.25),
                            width: 1.5,
                          ),
                          minimumSize: const Size.fromHeight(52),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    const _VersionLine(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showHelp(BuildContext context) {
    final AppLocalizations l = AppLocalizations.of(context);
    return _showLinkSheet(context, title: l.profileHelp, rows: <_Link>[
      _Link('help_call_row', Icons.call_outlined, l.callUs,
          kSupportPhoneLabel, kSupportCallUri),
      _Link('help_whatsapp_row', Icons.chat_outlined, l.profileWhatsApp,
          kSupportPhoneLabel, kSupportWhatsAppUri),
    ]);
  }

  Future<void> _showPolicies(BuildContext context) {
    final AppLocalizations l = AppLocalizations.of(context);
    return _showLinkSheet(context, title: l.profilePolicies, rows: <_Link>[
      _Link('policy_terms_row', Icons.gavel_outlined, l.termsOfService, null,
          kTermsUri),
      _Link('policy_privacy_row', Icons.shield_outlined, l.privacyPolicy, null,
          kPrivacyUri),
      _Link('policy_refund_row', Icons.currency_rupee, l.refundPolicy, null,
          kRefundUri),
      _Link('policy_cancellation_row', Icons.event_busy_outlined,
          l.cancellationPolicy, null, kCancellationUri),
    ]);
  }

  Future<void> _confirmSignOut(BuildContext context) async {
    final AppLocalizations l = AppLocalizations.of(context);
    final bool confirmed = await showDialog<bool>(
          context: context,
          builder: (BuildContext dialogContext) => AlertDialog(
            title: Text(l.logOutTitle),
            content: Text(l.logOutBody),
            actions: <Widget>[
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: Text(l.cancel),
              ),
              FilledButton(
                onPressed: () => Navigator.of(dialogContext).pop(true),
                child: Text(l.logOut),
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

/// The number signed in with, half hidden, and a Premium pill for a
/// subscriber (not for the review number, which never paid).
class _AccountCard extends ConsumerWidget {
  const _AccountCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final AppLocalizations l = AppLocalizations.of(context);
    final String? phone = ref.watch(signedInPhoneProvider);
    final bool subscriber = ref.watch(
      onboardingControllerProvider
          .select((OnboardingState s) => s.stage == OnboardingStage.web),
    );
    return _Card(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: <Widget>[
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: colors.primaryContainer,
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.home_outlined, color: colors.primary, size: 26),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  phone == null ? l.signedIn : maskPhone(phone),
                  key: const ValueKey<String>('profile_phone'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.3,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  l.profileSignedInWith,
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontSize: 12.5,
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          if (subscriber) ...<Widget>[
            const SizedBox(width: 8),
            Container(
              height: 28,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: colors.tertiaryContainer,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                l.profilePremium,
                style: theme.textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: colors.onTertiaryContainer,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Plans left today and plots saved, as two tiles.
class _StatTiles extends ConsumerWidget {
  const _StatTiles();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l = AppLocalizations.of(context);
    final ColorScheme colors = Theme.of(context).colorScheme;
    final HouseQuota? quota = ref.watch(houseQuotaProvider).value;
    final List<HouseSession>? plots = ref.watch(houseSessionsProvider).value;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Expanded(
            child: _StatTile(
              identifier: 'profile_plans_left',
              icon: Icons.bolt,
              iconColor: colors.onTertiaryContainer,
              value: quota?.remaining,
              label: l.profilePlansLeftLabel(quota?.remaining ?? 0),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _StatTile(
              identifier: 'profile_plots_saved',
              icon: Icons.grid_view_rounded,
              iconColor: colors.primary,
              value: plots?.length,
              label: l.profilePlotsSavedLabel(plots?.length ?? 0),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.identifier,
    required this.icon,
    required this.iconColor,
    required this.value,
    required this.label,
  });

  final String identifier;
  final IconData icon;
  final Color iconColor;

  /// Null while it is not known (loading, offline): shown as a dash.
  final int? value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Semantics(
      identifier: identifier,
      container: true,
      child: _Card(
        radius: 18,
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Icon(icon, size: 20, color: iconColor),
            const SizedBox(height: 6),
            Text(
              value == null ? '–' : '$value',
              style: theme.textTheme.headlineSmall?.copyWith(
                fontSize: 22,
                fontWeight: FontWeight.w600,
                height: 1.1,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                fontSize: 12,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A white card with the thin line, as everywhere in the redesign.
class _Card extends StatelessWidget {
  const _Card({required this.child, this.padding, this.radius = 22});

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    // A Material, not a coloured box: the rows' ink needs one.
    return Material(
      color: colors.surfaceContainerLowest,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radius),
        side: BorderSide(color: colors.outlineVariant),
      ),
      child: padding == null ? child : Padding(padding: padding!, child: child),
    );
  }
}

/// The rows in one card, a hairline between them.
class _RowsCard extends StatelessWidget {
  const _RowsCard({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final Color line = Theme.of(context).colorScheme.surfaceContainerHighest;
    return _Card(
      child: Column(
        children: <Widget>[
          for (final (int i, Widget row) in children.indexed) ...<Widget>[
            if (i > 0) Divider(height: 1, thickness: 1, color: line),
            row,
          ],
        ],
      ),
    );
  }
}

/// The app's language, shown in itself; tapping it opens the language
/// screen with all eight.
class _LanguageRow extends ConsumerWidget {
  const _LanguageRow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLanguage current = ref.watch(appLanguageProvider);
    final AppLocalizations l = AppLocalizations.of(context);
    return _SettingRow(
      identifier: 'profile_language',
      icon: Icons.translate,
      title: l.language,
      value: current.ownName,
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (BuildContext _) =>
              const LanguageScreen(fromSettings: true),
        ),
      ),
    );
  }
}

/// One row: an icon in a soft square, the title, an optional value in grey,
/// and a chevron.
class _SettingRow extends StatelessWidget {
  const _SettingRow({
    required this.identifier,
    required this.icon,
    required this.title,
    required this.onTap,
    this.value,
  });

  final String identifier;
  final IconData icon;
  final String title;
  final String? value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    return Semantics(
      identifier: identifier,
      button: true,
      container: true,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 60),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              children: <Widget>[
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: colors.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Icon(icon, size: 18, color: colors.primary),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    title,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                if (value != null) ...<Widget>[
                  const SizedBox(width: 8),
                  Text(
                    value!,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontSize: 13,
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
                const SizedBox(width: 4),
                Icon(Icons.chevron_right, size: 20, color: colors.outline),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// "Ghar AI · Version 1.0.10 (11)", once the platform has said.
class _VersionLine extends StatelessWidget {
  const _VersionLine();

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return FutureBuilder<PackageInfo>(
      future: PackageInfo.fromPlatform(),
      builder: (BuildContext context, AsyncSnapshot<PackageInfo> snapshot) {
        final PackageInfo? info = snapshot.data;
        final String version = info == null
            ? ''
            : ' · ${AppLocalizations.of(context).appVersion(info.version, info.buildNumber)}';
        return Text(
          '$kAboutAppName$version',
          style: theme.textTheme.bodySmall?.copyWith(
            fontSize: 11.5,
            color: theme.colorScheme.outline,
          ),
        );
      },
    );
  }
}

/// A row of a help or policies sheet: what it is, and where it goes.
class _Link {
  const _Link(this.identifier, this.icon, this.title, this.subtitle, this.uri);

  final String identifier;
  final IconData icon;
  final String title;
  final String? subtitle;
  final Uri uri;
}

Future<void> _showLinkSheet(
  BuildContext context, {
  required String title,
  required List<_Link> rows,
}) {
  return showModalBottomSheet<void>(
    context: context,
    builder: (BuildContext sheetContext) {
      final ThemeData theme = Theme.of(sheetContext);
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 0, 4, 12),
                child: Text(
                  title,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              _RowsCard(
                children: <Widget>[
                  for (final _Link row in rows)
                    Semantics(
                      identifier: row.identifier,
                      button: true,
                      container: true,
                      child: ListTile(
                        leading: Icon(row.icon,
                            color: theme.colorScheme.primary),
                        title: Text(row.title),
                        subtitle:
                            row.subtitle == null ? null : Text(row.subtitle!),
                        trailing: Icon(Icons.open_in_new,
                            size: 18, color: theme.colorScheme.outline),
                        onTap: () {
                          Navigator.of(sheetContext).pop();
                          openLegalPage(row.uri);
                        },
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      );
    },
  );
}
