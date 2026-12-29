import 'dart:convert';
import 'dart:ui' show Color;

import '../l10n/app_localizations.dart';
import 'my_plan.dart';

/// One page of the carousel on the mobile-number screen.
class LoginSlide {
  const LoginSlide({required this.imageUrl, this.title = ''});

  final String imageUrl;

  /// Shown above the images while this slide is showing. May be blank.
  final String title;
}

/// What the backend decides about the deep-link interface: its name, logo and
/// colour, the paywall's words and prices, and the web page subscribers see.
///
/// Built from the public rows of the `app_config` table. Every field has a
/// default, so a missing row, a blank value or no network at all still gives
/// a complete screen.
class RemoteConfig {
  const RemoteConfig({
    this.appName = 'Ghar AI',
    this.logoUrl,
    this.seedColor = const Color(0xFF4A2BC2),
    this.paywallTitlePrefix = 'Unlock {app}',
    this.paywallTitleBadge = '',
    this.paywallTitleSuffix = '',
    this.ratingValue = '',
    this.ratingCaption = '',
    this.previewImageUrl,
    this.previewVideoUrl,
    this.videoAspectRatio = 1,
    this.paywallSubtitle = '',
    this.features = const <String>[
      'House floor plan',
      'Cost estimate',
      'Save and share',
      'Cancel anytime',
    ],
    this.featureIcons = const <String>[
      'floor_plan',
      'calculator',
      'share',
      'cancel',
    ],
    this.showStrikePrice = false,
    this.accentColor,
    this.autoPayText = '',
    this.autoPayTextMonth = '',
    this.autoPayTextWeek = '',
    this.defaultAutoPayTextMonth = defaultAutoPayText,
    this.defaultAutoPayTextWeek = defaultAutoPayTextWeekly,
    this.socialProofs = const <String>[],
    this.socialProofIcon = '',
    this.ctaText = 'Pay Now {trial}',
    this.upiSelectText = 'Select UPI App',
    this.upiSheetTitle = 'Pay with UPI AutoPay',
    this.loginSlides = const <LoginSlide>[],
    this.webUrl,
    this.loginOtpRequired = true,
    this.gatewayCheckout = false,
    this.planId = '',
    this.planName = 'Evos Premium Monthly',
    this.trialAmount = 3,
    this.recurringAmount = 299,
  });

  final String appName;

  /// Null shows the first letter of [appName] on a tile instead.
  final String? logoUrl;

  /// The interface's whole colour scheme is generated from this one colour.
  final Color seedColor;

  /// The paywall heading is three parts: text, a filled pill, text.
  /// A blank [paywallTitleBadge] shows no pill. By default the heading is
  /// the app's "Unlock {app}" alone; `{app}` is filled with [appName] by
  /// [RemoteConfig.fromRows]. The backend's prefix and suffix replace it
  /// only when at least one of them has text.
  final String paywallTitlePrefix;
  final String paywallTitleBadge;
  final String paywallTitleSuffix;

  /// Both blank by default, which hides the rating row. They are only ever
  /// what the backend sends: the app never invents a rating.
  final String ratingValue;
  final String ratingCaption;

  final String? previewImageUrl;

  /// Plays, looping, in the preview card, as on the CashAlert paywall. Wins
  /// over [previewImageUrl], which is shown instead if the video cannot play.
  final String? previewVideoUrl;

  /// Width over height of the preview video. The card is drawn at this shape
  /// from the first frame, because the video only reports its own shape once
  /// it has downloaded enough to play, and the card growing then pushed the
  /// price down. A video of another shape is fitted inside, never resized.
  final double videoAspectRatio;

  /// A line under the heading. Blank hides it.
  final String paywallSubtitle;

  /// Read but no longer shown (2026-12-17: the paywall is one picture, one
  /// price and one button). Kept so the rows still parse.
  final List<String> features;

  /// One per feature, paired by position: an https image, or a name from the
  /// paywall's icon list. Blank, unknown or missing shows a tick.
  final List<String> featureIcons;

  /// The monthly price struck through beside the trial price. Off unless the
  /// backend sends `true` (owner's decision, 2026-10-31).
  final bool showStrikePrice;

  /// The pill, the large price and the icons. Null uses the theme colour.
  final Color? accentColor;

  /// The line under the pay button that says money is taken every month,
  /// and by UPI AutoPay. `{trial}` and
  /// `{recurring}` are replaced with the two prices, so the words cannot
  /// drift from what is charged. Blank uses [defaultAutoPayTextMonth].
  /// Today's (legacy) plan, and an on-demand monthly one with no
  /// [autoPayTextMonth] of its own.
  final String autoPayText;

  /// `paywall_autopay_text_month[_<lang>]`: an on-demand monthly plan's
  /// sentence. Blank uses [autoPayText].
  final String autoPayTextMonth;

  /// `paywall_autopay_text_week[_<lang>]`: a weekly plan's sentence. Blank
  /// uses [defaultAutoPayTextWeek], never a monthly sentence.
  final String autoPayTextWeek;

  /// The app's own sentences in the chosen language (lib/l10n), used when
  /// the backend sends none. They always name both prices.
  final String defaultAutoPayTextMonth;
  final String defaultAutoPayTextWeek;

  /// Lines rotated under the price. Empty hides the strip.
  final List<String> socialProofs;

  /// Same forms as [featureIcons]. Blank shows a sparkle.
  final String socialProofIcon;

  /// The pay button: a template where `{trial}` (and `{recurring}`) are
  /// filled with the plan's prices by [ctaTextFor]. Then the UPI app
  /// sheet's subtitle and title.
  final String ctaText;
  final String upiSelectText;
  final String upiSheetTitle;

  /// The carousel above the mobile-number form, as on the CashAlert login
  /// screen. Empty hides it.
  final List<LoginSlide> loginSlides;

  /// The page a subscriber lands on, from the `webview_url` row. https only.
  /// Null shows a "come back soon" screen in its place.
  final String? webUrl;

  /// The `login_otp_required` row. False only when the row is the word
  /// `false`: the number screen then says "Continue" and signs in with the
  /// number alone. Anything else, a missing row or no network keeps the SMS
  /// code. The server decides either way: it answers `otp_required` and the
  /// app sends a code after all.
  final bool loginOtpRequired;

  /// The `gateway_checkout_enabled` row. True only when the row is the word
  /// `true`: Pay Now then lets the server pick the gateway (Cashfree or
  /// PhonePe). Anything else, a missing row or no network keeps the Cashfree
  /// checkout as it always was.
  final bool gatewayCheckout;

  /// The Cashfree plan. Blank when the server describes the plan inline.
  /// The server reads its own copy when charging; this one is for analytics.
  final String planId;
  final String planName;

  /// Rupees. [trialAmount] is authorised today and covers the first 24 hours;
  /// [recurringAmount] is then debited every month.
  final double trialAmount;
  final double recurringAmount;

  static const String currencyCode = 'INR';

  /// The id reported to analytics for the plan.
  String get analyticsPlanId => planId.isEmpty ? 'monthly' : planId;

  String get trialPriceLabel => formatRupees(trialAmount);
  String get recurringPriceLabel => formatRupees(recurringAmount);

  /// English, used whenever the backend sends no [autoPayText] and no
  /// translation was given, so the paywall always says that money is taken
  /// every month. The same words as `autoPayMonth` in lib/l10n/app_en.arb.
  /// The trial price stands large above it and on the button.
  static const String defaultAutoPayText =
      'then {recurring}/month by UPI AutoPay · Cancel anytime';

  /// The weekly one, as `autoPayWeek` in lib/l10n/app_en.arb.
  static const String defaultAutoPayTextWeekly =
      'then {recurring}/week by UPI AutoPay · Cancel anytime';

  /// The pay button's words for [plan]. While the plan is still asked for
  /// (null) a price in them is not known yet, so a template that names one
  /// gives nothing: the button waits blank rather than show a wrong price.
  String ctaTextFor(PaywallPlan? plan) {
    if (plan == null) {
      return ctaText.contains('{trial}') || ctaText.contains('{recurring}')
          ? ''
          : ctaText;
    }
    return _fill(ctaText, plan.trialPriceLabel, plan.recurringPriceLabel);
  }

  /// Today's plan, from today's rows: monthly, at [recurringAmount].
  String get autoPayStatement =>
      _fill(autoPayText.isEmpty ? defaultAutoPayTextMonth : autoPayText,
          trialPriceLabel, recurringPriceLabel);

  /// The sentence for [plan], the one plan the paywall shows. A legacy plan
  /// reads exactly as [autoPayStatement]; an on-demand one uses its
  /// period's sentence and the server's prices.
  String autoPayStatementFor(PaywallPlan plan) {
    if (!plan.onDemand) {
      return _fill(autoPayText.isEmpty ? defaultAutoPayTextMonth : autoPayText,
          plan.trialPriceLabel, plan.recurringPriceLabel);
    }
    final String template = switch (plan.period) {
      PlanPeriod.week =>
        autoPayTextWeek.isEmpty ? defaultAutoPayTextWeek : autoPayTextWeek,
      PlanPeriod.month => autoPayTextMonth.isNotEmpty
          ? autoPayTextMonth
          : (autoPayText.isEmpty ? defaultAutoPayTextMonth : autoPayText),
    };
    return _fill(template, plan.trialPriceLabel, plan.recurringPriceLabel);
  }

  static String _fill(String template, String trial, String recurring) =>
      template.replaceAll('{trial}', trial).replaceAll('{recurring}', recurring);

  /// The app's own words for every part the backend may word, in the
  /// language of [l]. The base [RemoteConfig.fromRows] falls back to.
  factory RemoteConfig.localized(AppLocalizations l) => RemoteConfig(
        // Filled with the app's name by fromRows, which knows it.
        paywallTitlePrefix: l.paywallUnlock('{app}'),
        paywallTitleSuffix: '',
        features: <String>[
          l.paywallFeaturePlan,
          l.paywallFeatureCost,
          l.paywallFeatureShare,
          l.paywallFeatureCancel,
        ],
        ctaText: l.paywallPayNow('{trial}'),
        upiSelectText: l.paywallUpiSelect,
        upiSheetTitle: l.paywallUpiSheetTitle,
        // The placeholders are handed back as themselves, so the result is a
        // template like the backend's rows.
        defaultAutoPayTextMonth: l.autoPayMonth('{recurring}'),
        defaultAutoPayTextWeek: l.autoPayWeek('{recurring}'),
      );

  /// Keys whose `<key>_<lang>` row, when not blank, is read in place of the
  /// plain row for a user in that language: every paywall row and the login
  /// slides' titles. Blank or missing falls back to the plain row, then to
  /// the app's own words. Not the name or the prices: one app, one price.
  static bool isPerLanguageKey(String key) =>
      key.startsWith('paywall_') || key == 'login_slide_titles';

  /// [rows] with each `<key>_<language>` row that has text laid over its
  /// `<key>`. `paywall_autopay_text_week_ta` lands on
  /// `paywall_autopay_text_week`, never on `paywall_autopay_text`.
  static Map<String, String> localizeRows(
    Map<String, String> rows,
    String? language,
  ) {
    if (language == null || language.isEmpty) return rows;
    final String suffix = '_$language';
    final Map<String, String> out = Map<String, String>.of(rows);
    for (final MapEntry<String, String> entry in rows.entries) {
      if (!entry.key.endsWith(suffix)) continue;
      final String key =
          entry.key.substring(0, entry.key.length - suffix.length);
      if (isPerLanguageKey(key) && entry.value.trim().isNotEmpty) {
        out[key] = entry.value;
      }
    }
    return out;
  }

  /// The icon for feature [index]: blank when the backend has none for it.
  String featureIcon(int index) =>
      index < featureIcons.length ? featureIcons[index] : '';

  /// ₹3, ₹299, ₹2.50. No thousands separator: these are small amounts.
  static String formatRupees(double amount) => amount == amount.roundToDouble()
      ? '₹${amount.toStringAsFixed(0)}'
      : '₹${amount.toStringAsFixed(2)}';

  /// From `key -> value` rows. Unknown keys are ignored and bad values fall
  /// back to the default, so a typo in the table can never break a screen.
  ///
  /// [language] (`AppLanguage.code`) picks the per-language rows (see
  /// [localizeRows]); [defaults] are the app's own words in that language
  /// ([RemoteConfig.localized]), English when not given.
  factory RemoteConfig.fromRows(
    Map<String, String> allRows, {
    String? language,
    RemoteConfig defaults = const RemoteConfig(),
  }) {
    final RemoteConfig d = defaults;
    final Map<String, String> rows = localizeRows(allRows, language);
    String text(String key, String fallback) {
      final String value = rows[key]?.trim() ?? '';
      return value.isEmpty ? fallback : value;
    }

    // Unlike [text], blank is a real answer here: it hides that part.
    String optional(String key, String fallback) =>
        rows.containsKey(key) ? rows[key]!.trim() : fallback;

    bool isHttps(String text) {
      final Uri? uri = Uri.tryParse(text);
      return uri != null && uri.isScheme('https') && uri.host.isNotEmpty;
    }

    String? url(String key) {
      final Uri? uri = Uri.tryParse(rows[key]?.trim() ?? '');
      // https only: Android blocks cleartext, and the image is the brand.
      return uri != null && uri.isScheme('https') && uri.host.isNotEmpty
          ? uri.toString()
          : null;
    }

    List<String> list(String key, List<String> fallback) {
      if (!rows.containsKey(key)) return fallback;
      return <String>[
        for (final String part in rows[key]!.split('|'))
          if (part.trim().isNotEmpty) part.trim(),
      ];
    }

    double amount(String key, double fallback) {
      final double? value = double.tryParse(rows[key]?.trim() ?? '');
      return value != null && value > 0 && value.isFinite ? value : fallback;
    }

    // `9:16`, `9/16` or `0.5625`. Kept between 1:4 and 4:1, so a typo can
    // neither squash the card flat nor make it fill the screen.
    double ratio(String key, double fallback) {
      final String value = rows[key]?.trim() ?? '';
      final List<String> parts = value.split(RegExp(r'[:/]'));
      double? result;
      if (parts.length == 2) {
        final double? w = double.tryParse(parts[0].trim());
        final double? h = double.tryParse(parts[1].trim());
        if (w != null && h != null && h > 0) result = w / h;
      } else {
        result = double.tryParse(value);
      }
      return result != null && result >= 0.25 && result <= 4
          ? result
          : fallback;
    }

    bool flag(String key, bool fallback) =>
        switch (rows[key]?.trim().toLowerCase()) {
          'true' || 'yes' || '1' => true,
          'false' || 'no' || '0' => false,
          _ => fallback,
        };

    // Kept blank where a part is blank, so a missing icon does not move the
    // later ones onto the wrong feature.
    List<String> paired(String key) => <String>[
          for (final String part in (rows[key] ?? '').split('|')) part.trim(),
        ];

    // Images and titles are two lists paired by position, so a bad image is
    // dropped only after pairing: dropping it first would hand every later
    // image the wrong title.
    List<LoginSlide> slides() {
      final List<String> images = (rows['login_slide_images'] ?? '').split('|');
      final List<String> titles = (rows['login_slide_titles'] ?? '').split('|');
      return <LoginSlide>[
        for (int i = 0; i < images.length; i++)
          if (isHttps(images[i].trim()))
            LoginSlide(
              imageUrl: images[i].trim(),
              title: i < titles.length ? titles[i].trim() : '',
            ),
      ];
    }

    final String appName = text('app_name', d.appName);
    // The backend's heading replaces the app's whole "Unlock {app}" as soon
    // as either part has text; both blank (or missing) keeps the app's.
    final bool backendTitle = text('paywall_title_prefix', '').isNotEmpty ||
        text('paywall_title_suffix', '').isNotEmpty;
    String title(String key, String fallback) =>
        (backendTitle ? text(key, '') : fallback).replaceAll('{app}', appName);
    return RemoteConfig(
      appName: appName,
      logoUrl: url('app_logo_url'),
      seedColor: parseColor(rows['theme_color']) ?? d.seedColor,
      paywallTitlePrefix: title('paywall_title_prefix', d.paywallTitlePrefix),
      paywallTitleBadge: optional('paywall_title_badge', d.paywallTitleBadge),
      paywallTitleSuffix: title('paywall_title_suffix', d.paywallTitleSuffix),
      ratingValue: optional('paywall_rating_value', d.ratingValue),
      ratingCaption: optional('paywall_rating_caption', d.ratingCaption),
      previewImageUrl: url('paywall_preview_image_url'),
      previewVideoUrl: url('paywall_video_url'),
      videoAspectRatio: ratio('paywall_video_aspect_ratio', d.videoAspectRatio),
      paywallSubtitle: optional('paywall_subtitle', d.paywallSubtitle),
      features: list('paywall_features', d.features).take(4).toList(),
      // The app's own icons belong to the app's own features only.
      featureIcons: rows.containsKey('paywall_features') ||
              (rows['paywall_feature_icons']?.trim() ?? '').isNotEmpty
          ? paired('paywall_feature_icons')
          : d.featureIcons,
      showStrikePrice: flag('paywall_show_strike_price', d.showStrikePrice),
      accentColor: parseColor(rows['paywall_accent_color']),
      autoPayText: optional('paywall_autopay_text', d.autoPayText),
      autoPayTextMonth: optional('paywall_autopay_text_month', ''),
      autoPayTextWeek: optional('paywall_autopay_text_week', ''),
      defaultAutoPayTextMonth: d.defaultAutoPayTextMonth,
      defaultAutoPayTextWeek: d.defaultAutoPayTextWeek,
      socialProofs: list('paywall_social_proofs', d.socialProofs),
      socialProofIcon: optional('paywall_social_proof_icon', d.socialProofIcon),
      ctaText: text('paywall_cta_text', d.ctaText),
      upiSelectText: text('paywall_upi_select_text', d.upiSelectText),
      upiSheetTitle: text('paywall_upi_sheet_title', d.upiSheetTitle),
      loginSlides: slides(),
      webUrl: url('webview_url'),
      loginOtpRequired:
          rows['login_otp_required']?.trim().toLowerCase() != 'false',
      gatewayCheckout:
          rows['gateway_checkout_enabled']?.trim().toLowerCase() == 'true',
      planId: optional('cashfree_plan_id', d.planId),
      planName: text('plan_name', '$appName Premium Monthly'),
      trialAmount: amount('cashfree_trial_amount', d.trialAmount),
      recurringAmount: amount('cashfree_recurring_amount', d.recurringAmount),
    );
  }

  /// `#RRGGBB` or `RRGGBB`. Null for anything else.
  static Color? parseColor(String? source) {
    final String hex = (source ?? '').trim().replaceFirst('#', '');
    if (!RegExp(r'^[0-9a-fA-F]{6}$').hasMatch(hex)) return null;
    return Color(0xFF000000 | int.parse(hex, radix: 16));
  }
}

/// The rows as fetched, kept on the device so the next start is already
/// branded before the network answers, and still is with no network.
String encodeConfigRows(Map<String, String> rows) => jsonEncode(rows);

/// Null for nothing saved or anything unreadable.
Map<String, String>? decodeConfigRows(String? source) {
  if (source == null) return null;
  try {
    final Map<String, dynamic> json = jsonDecode(source) as Map<String, dynamic>;
    return <String, String>{
      for (final MapEntry<String, dynamic> entry in json.entries)
        if (entry.value is String) entry.key: entry.value as String,
    };
  } catch (_) {
    return null;
  }
}
