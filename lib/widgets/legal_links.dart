import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../l10n/app_localizations.dart';

const String _websiteBase = 'https://subtle-sopapillas-a755d8.netlify.app';

/// The live legal pages, shared by the sign-in screen and the About sheet.
final Uri kTermsUri = Uri.parse('$_websiteBase/terms-of-service.html');
final Uri kPrivacyUri = Uri.parse('$_websiteBase/privacy-policy.html');
final Uri kRefundUri = Uri.parse('$_websiteBase/refund-policy.html');
final Uri kCancellationUri = Uri.parse('$_websiteBase/cancellation-policy.html');

/// No app can handle it (offline, no browser): the screen just stays as it is,
/// and nothing else happens.
Future<void> openLegalPage(Uri uri) async {
  try {
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  } catch (_) {
    // Nothing to recover: there is no app for it.
  }
}

/// The colour and underline a tappable legal name is drawn with, as in video
/// editors' sign-in screens: the brand colour, medium weight, underlined.
TextStyle legalLinkStyle(ThemeData theme, {TextStyle? base}) {
  return (base ?? const TextStyle()).copyWith(
    color: theme.colorScheme.primary,
    fontWeight: FontWeight.w600,
    decoration: TextDecoration.underline,
    decorationColor: theme.colorScheme.primary,
  );
}

/// "By continuing, you agree to our Terms of Service and Privacy Policy."
/// with the two names tappable, under the sign-in button. In five parts
/// (lead, terms, and, privacy, tail) so a language can put the verb last.
class LegalConsentText extends StatefulWidget {
  const LegalConsentText({super.key});

  @override
  State<LegalConsentText> createState() => _LegalConsentTextState();
}

class _LegalConsentTextState extends State<LegalConsentText> {
  late final TapGestureRecognizer _terms = TapGestureRecognizer()
    ..onTap = () => openLegalPage(kTermsUri);
  late final TapGestureRecognizer _privacy = TapGestureRecognizer()
    ..onTap = () => openLegalPage(kPrivacyUri);

  @override
  void dispose() {
    _terms.dispose();
    _privacy.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final TextStyle? plain = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
      height: 1.5,
    );
    final TextStyle link = legalLinkStyle(theme, base: plain);
    final AppLocalizations l = AppLocalizations.of(context);
    return Semantics(
      container: true,
      identifier: 'legal_consent_text',
      child: Text.rich(
        TextSpan(
          style: plain,
          children: <InlineSpan>[
            TextSpan(text: l.legalConsentLead),
            TextSpan(
              text: l.termsOfService,
              style: link,
              recognizer: _terms,
            ),
            TextSpan(text: l.legalAnd),
            TextSpan(
              text: l.privacyPolicy,
              style: link,
              recognizer: _privacy,
            ),
            TextSpan(text: l.legalConsentTail),
          ],
        ),
        textAlign: TextAlign.center,
      ),
    );
  }
}

/// "Terms of Service · Privacy Policy" as two underlined text links, for the
/// foot of a sheet or the paywall.
class LegalLinkRow extends StatelessWidget {
  const LegalLinkRow({
    super.key,
    this.termsIdentifier = 'about_terms_row',
    this.privacyIdentifier = 'about_privacy_row',
  });

  final String termsIdentifier;
  final String privacyIdentifier;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final TextStyle? plain = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final AppLocalizations l = AppLocalizations.of(context);
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: <Widget>[
        _LegalLink(
          identifier: termsIdentifier,
          title: l.termsOfService,
          uri: kTermsUri,
          style: legalLinkStyle(theme, base: plain),
        ),
        Text('  •  ', style: plain),
        _LegalLink(
          identifier: privacyIdentifier,
          title: l.privacyPolicy,
          uri: kPrivacyUri,
          style: legalLinkStyle(theme, base: plain),
        ),
      ],
    );
  }
}

class _LegalLink extends StatelessWidget {
  const _LegalLink({
    required this.identifier,
    required this.title,
    required this.uri,
    required this.style,
  });

  final String identifier;
  final String title;
  final Uri uri;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      identifier: identifier,
      link: true,
      container: true,
      child: InkWell(
        onTap: () => openLegalPage(uri),
        borderRadius: BorderRadius.circular(6),
        // A taller target than the text itself.
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 2),
          child: Text(title, style: style),
        ),
      ),
    );
  }
}
