import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import 'legal_links.dart';

const String _appName = 'Ghar AI';

/// Made by tool/app_icon/make_icons.sh from the same artwork as the launcher icon.
const String _logoAsset = 'assets/brand/ghar_ai_logo.png';
const double _logoSize = 48;

const String _supportPhoneLabel = '+91 74835 33385';
const String _supportPhoneDial = '+917483533385';
const String _supportEmail = 'contact@spacewiretech.com';

class _AboutRow {
  const _AboutRow({
    required this.identifier,
    required this.icon,
    required this.title,
    required this.uri,
    this.subtitle,
  });

  final String identifier;
  final IconData icon;
  final String title;
  final String? subtitle;
  final Uri uri;
}

final List<_AboutRow> _aboutRows = <_AboutRow>[
  _AboutRow(
    identifier: 'about_call_row',
    icon: Icons.call_outlined,
    title: 'Call us',
    subtitle: _supportPhoneLabel,
    uri: Uri(scheme: 'tel', path: _supportPhoneDial),
  ),
  _AboutRow(
    identifier: 'about_email_row',
    icon: Icons.email_outlined,
    title: 'Email us',
    subtitle: _supportEmail,
    uri: Uri(scheme: 'mailto', path: _supportEmail),
  ),
  _AboutRow(
    identifier: 'about_refund_row',
    icon: Icons.currency_rupee,
    title: 'Refund Policy',
    uri: kRefundUri,
  ),
  _AboutRow(
    identifier: 'about_cancellation_row',
    icon: Icons.cancel_outlined,
    title: 'Cancellation Policy',
    uri: kCancellationUri,
  ),
];

/// App version, who makes Evos, how to reach us, and the legal pages — the
/// same shape as CashAlert's About bottom sheet.
Future<void> showAboutBottomSheet(BuildContext context) {
  final ThemeData theme = Theme.of(context);
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: theme.colorScheme.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (BuildContext context) => const _AboutSheet(),
  );
}

class _AboutSheet extends StatelessWidget {
  const _AboutSheet();

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: theme.colorScheme.outlineVariant,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    'About $_appName',
                    style: theme.textTheme.headlineSmall,
                  ),
                ),
                Semantics(
                  identifier: 'about_close_button',
                  button: true,
                  child: IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close),
                    tooltip: 'Close',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _AppCard(theme: theme),
            const SizedBox(height: 8),
            for (final _AboutRow row in _aboutRows) _AboutRowTile(row: row),
            const SizedBox(height: 8),
            const LegalLinkRow(),
          ],
        ),
      ),
    );
  }
}

class _AppCard extends StatelessWidget {
  const _AppCard({required this.theme});

  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.colorScheme.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: <Widget>[
          ClipRRect(
            borderRadius: BorderRadius.circular(_logoSize * 0.24),
            child: Image.asset(
              _logoAsset,
              width: _logoSize,
              height: _logoSize,
              semanticLabel: '$_appName logo',
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  _appName,
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: 2),
                FutureBuilder<PackageInfo>(
                  future: PackageInfo.fromPlatform(),
                  builder: (
                    BuildContext context,
                    AsyncSnapshot<PackageInfo> snapshot,
                  ) {
                    final PackageInfo? info = snapshot.data;
                    if (info == null) return const SizedBox.shrink();
                    return Text(
                      'Version ${info.version} (${info.buildNumber})',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    );
                  },
                ),
                const SizedBox(height: 2),
                Text(
                  'Spacewire',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AboutRowTile extends StatelessWidget {
  const _AboutRowTile({required this.row});

  final _AboutRow row;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Semantics(
      identifier: row.identifier,
      button: true,
      container: true,
      child: InkWell(
        onTap: () => _open(row.uri),
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(
            children: <Widget>[
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(row.icon, color: theme.colorScheme.primary),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(row.title, style: theme.textTheme.titleSmall),
                    if (row.subtitle != null) ...<Widget>[
                      const SizedBox(height: 2),
                      Text(
                        row.subtitle!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.primary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // No app can handle it (no dialer, no mail client, offline): the sheet just
  // stays open.
  Future<void> _open(Uri uri) async {
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      // Nothing to recover: there is no app for it.
    }
  }
}
