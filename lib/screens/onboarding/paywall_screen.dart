import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:video_player/video_player.dart';

import '../../l10n/app_localizations.dart';
import '../../models/my_plan.dart';
import '../../models/remote_config.dart';
import '../../providers.dart';
import '../../services/payment_gateway.dart';
import '../../utils/errors.dart';
import '../../widgets/brand.dart';
import '../../widgets/legal_links.dart';

/// Third screen of the deep-link flow: the trial offer, paid by UPI AutoPay.
///
/// Kept as simple as a one-offer page (owner's decision, 2026-12-17). The
/// scrolling part: the name, a large picture (or video), the title
/// ("Unlock Ghar AI"), the trial price. Pinned at the foot: a "Paying with"
/// row naming the UPI app (its own icon; tap to change it in a sheet), one
/// full-width "Pay Now ₹3" button, the AutoPay line under it and the legal
/// links. Pay Now pays straight away with the app in the row: the one
/// picked last, else the first installed. With no UPI app it opens the sheet,
/// which says what to install. Every word, price, picture and the accent colour can come from the
/// backend (the `paywall_*` rows of `app_config`); a part with nothing to
/// show is left out, and a blank text falls back to the app's own.
class PaywallScreen extends ConsumerStatefulWidget {
  const PaywallScreen({super.key});

  @override
  ConsumerState<PaywallScreen> createState() => _PaywallScreenState();
}

class _PaywallScreenState extends ConsumerState<PaywallScreen> {
  /// The app last chosen in the sheet: the one Pay Now pays with.
  UpiApp? _picked;

  /// The app the current payment goes through, for the processing screen.
  UpiApp? _paying;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    ref
        .read(analyticsProvider)
        .paywallViewed(language: ref.read(appLanguageProvider).code);
    ref.read(purchaseControllerProvider.notifier).checkSavedAttempt();
    // Coming back from the UPI app is the moment the server may know more
    // than the device: Android can restart the app while the UPI app is in
    // front, and the answer to the payment is then lost on the way back.
    _lifecycle = AppLifecycleListener(
      onResume: () {
        if (!ref.read(purchaseControllerProvider).isLoading) {
          ref.read(onboardingControllerProvider.notifier).refresh();
        }
      },
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  /// The app picked last, if still installed. A pick made earlier can go
  /// stale if that app is uninstalled meanwhile.
  UpiApp? _lastPick(List<UpiApp> apps) => apps
      .where((UpiApp a) => a.packageName == _picked?.packageName)
      .firstOrNull;

  /// The app shown in the "Paying with" row and paid with: the one picked
  /// last, else the first installed; null with none installed.
  UpiApp? _selected(List<UpiApp> apps) => _lastPick(apps) ?? apps.firstOrNull;

  /// The sheet of UPI apps; with none, it says what to install. Null when
  /// it is closed without a choice.
  Future<UpiApp?> _pickUpiApp(List<UpiApp> apps) async {
    final UpiApp? last = _lastPick(apps);
    final UpiApp? selected = _selected(apps);
    final RemoteConfig config = ref.read(remoteConfigProvider);
    final UpiApp? chosen = await showModalBottomSheet<UpiApp>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (BuildContext context) => _UpiSheet(
        apps: <UpiApp>[
          ?selected,
          ...apps.where((UpiApp a) => a != selected),
        ],
        current: selected,
        title: config.upiSheetTitle,
        subtitle: config.upiSelectText,
      ),
    );
    if (chosen != null && mounted) {
      if (chosen.packageName != last?.packageName) {
        ref.read(analyticsProvider).upiAppSelected(chosen.name);
      }
      setState(() => _picked = chosen);
    }
    return chosen;
  }

  /// Pays straight away with the app in the "Paying with" row. With no UPI
  /// app installed, the sheet says what to install and nothing is paid.
  Future<void> _payNow(List<UpiApp> apps) async {
    final UpiApp? app = _selected(apps);
    if (app == null) {
      await _pickUpiApp(apps);
      return;
    }
    if (!mounted) return;
    setState(() => _paying = app);
    await ref.read(purchaseControllerProvider.notifier).subscribe(app);
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final RemoteConfig config = ref.watch(remoteConfigProvider);
    final PaymentGateway gateway = ref.watch(paymentGatewayProvider);
    final AsyncValue<void> purchase = ref.watch(purchaseControllerProvider);
    final bool busy = purchase.isLoading;
    final List<UpiApp> apps =
        ref.watch(upiAppsProvider).value ?? const <UpiApp>[];
    final _Accent accent = _Accent.of(config.accentColor, colors);
    final CheckoutStage stage = ref.watch(checkoutStageProvider);

    return PopScope(
      // Back on the processing screen stops waiting (CashAlert's
      // leaveProcessing); the paywall itself leads only forward.
      canPop: stage == CheckoutStage.idle,
      onPopInvokedWithResult: (bool didPop, Object? _) {
        if (!didPop) ref.read(purchaseControllerProvider.notifier).leave();
      },
      child: Stack(
        children: <Widget>[
          _paywall(context, config, gateway, purchase, busy, apps, accent),
          if (stage != CheckoutStage.idle)
            Positioned.fill(child: _Processing(stage: stage, app: _paying)),
        ],
      ),
    );
  }

  Widget _paywall(
    BuildContext context,
    RemoteConfig config,
    PaymentGateway gateway,
    AsyncValue<void> purchase,
    bool busy,
    List<UpiApp> apps,
    _Accent accent,
  ) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    // Null while the server is asked which plan this user gets (capped at
    // a few seconds, then today's monthly display). No price, sentence or
    // usable pay button is shown before that, so a weekly user never reads
    // the monthly price first.
    final PaywallPlan? plan = ref.watch(paywallPlanProvider);
    return Scaffold(
      // White, as the 6D design (2026-12-17): the offer on a clean page.
      backgroundColor: colors.surfaceContainerLowest,
      body: SafeArea(
        child: Column(
          children: <Widget>[
            Expanded(
              // Fills the screen when it fits, with the offer (title and
              // price) centred in the room left between the picture and the
              // pay button (owner, 2026-12-17); scrolls when it does not
              // (small phones, large text).
              child: CustomScrollView(
                slivers: <Widget>[
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(24, 16, 24, 12),
                    sliver: SliverFillRemaining(
                      hasScrollBody: false,
                      child: Column(
                        children: <Widget>[
                        // No "Log out" here, by decision: the paywall leads only
                        // forward. No brand header either (6D): the picture
                        // and "Unlock Ghar AI" say whose app it is.
                        const SizedBox(height: 8),
                        if (config.previewVideoUrl != null) ...<Widget>[
                          _PreviewVideo(
                            // A new URL from the backend starts a new player.
                            key: ValueKey<String>(config.previewVideoUrl!),
                            url: config.previewVideoUrl!,
                            fallbackImageUrl: config.previewImageUrl,
                            aspectRatio: config.videoAspectRatio,
                            paused: busy,
                          ),
                          const SizedBox(height: 24),
                        ] else if (config.previewImageUrl != null) ...<Widget>[
                          _Preview(
                            url: config.previewImageUrl!,
                            aspectRatio: config.videoAspectRatio,
                          ),
                          const SizedBox(height: 18),
                        ],
                          const Spacer(),
                          Column(
                            key: const ValueKey<String>('paywall_offer'),
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                            _Heading(config: config, accent: accent),
                            if (config.paywallSubtitle.isNotEmpty) ...<Widget>[
                              const SizedBox(height: 10),
                              Text(
                                config.paywallSubtitle,
                                textAlign: TextAlign.center,
                                style: theme.textTheme.bodyLarge?.copyWith(
                                  color: colors.onSurfaceVariant,
                                ),
                              ),
                            ],
                            const SizedBox(height: 12),
                            if (plan == null)
                              const _PlanLoading()
                            else
                              _Price(config: config, plan: plan, accent: accent),
                            if (gateway.isSimulated) ...<Widget>[
                              const SizedBox(height: 8),
                              const _TestModeNotice(),
                            ],
                            const SizedBox(height: 20),
                            const _Perks(),
                            if (config.ratingValue.isNotEmpty) ...<Widget>[
                              const SizedBox(height: 12),
                              _Rating(
                                value: config.ratingValue,
                                caption: config.ratingCaption,
                              ),
                            ],
                            if (config.socialProofs.isNotEmpty) ...<Widget>[
                              const SizedBox(height: 20),
                              _SocialProof(
                                lines: config.socialProofs,
                                icon: config.socialProofIcon,
                                color: accent.color,
                              ),
                            ],
                            ],
                          ),
                          const Spacer(),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            // Outside the scrolling part, so that it is never out of sight;
            // capped, so that huge text cannot push the pay button away.
            if (purchase.hasError)
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.sizeOf(context).height * 0.25,
                ),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(24, 8, 24, 0),
                  child: _PurchaseError(error: purchase.error!),
                ),
              ),
            _PayFoot(
              config: config,
              plan: plan,
              app: _selected(apps),
              onPickApp: busy ? null : () => _pickUpiApp(apps),
              onPay: busy || plan == null ? null : () => _payNow(apps),
            ),
          ],
        ),
      ),
    );
  }
}

/// The foot of the screen, always in sight: the "Paying with" row, the one
/// pay button, the line that says what is taken every month (or week), and
/// the legal links.
class _PayFoot extends StatelessWidget {
  const _PayFoot({
    required this.config,
    required this.plan,
    required this.app,
    required this.onPickApp,
    required this.onPay,
  });

  /// The most of the screen's height the AutoPay line and the links take.
  static const double _maxShare = 0.25;

  final RemoteConfig config;

  /// Null while the plan is asked for: no AutoPay line, no price on the
  /// button.
  final PaywallPlan? plan;

  /// The UPI app Pay Now pays with; null when none is installed.
  final UpiApp? app;

  /// Opens the sheet of UPI apps. Null while a payment runs.
  final VoidCallback? onPickApp;

  /// Null while a payment runs or the plan is asked for.
  final VoidCallback? onPay;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final PaywallPlan? plan = this.plan;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 4),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          _PayingWith(
            app: app,
            selectText: config.upiSelectText,
            onTap: onPickApp,
          ),
          const SizedBox(height: 10),
          Semantics(
            identifier: 'paywall_try_now_button',
            child: SizedBox(
              height: 58,
              child: FilledButton(
                onPressed: onPay,
                // Ink black, a pill (6D): the one thing to press.
                style: FilledButton.styleFrom(
                  backgroundColor: colors.onSurface,
                  foregroundColor: colors.surfaceContainerLowest,
                  shape: const StadiumBorder(),
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  textStyle: theme.textTheme.titleMedium?.copyWith(
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                // The processing screen covers this while busy. Long words
                // (Telugu, Tamil, Malayalam) shrink to fit rather than being
                // cut with "…": this is the button a user pays with.
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(config.ctaTextFor(plan), maxLines: 1),
                ),
              ),
            ),
          ),
          // Capped and scrollable like the error above: on a small phone
          // with huge text the button must stay in sight.
          ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(context).height * _maxShare,
            ),
            child: SingleChildScrollView(
              child: Column(
                children: <Widget>[
                  if (plan != null) ...<Widget>[
                    const SizedBox(height: 8),
                    // Always shown with the price: the line that says money
                    // will be taken every month (or week), by UPI AutoPay.
                    // The backend may word it; blank falls back to the app's
                    // own, so it can never disappear.
                    Text(
                      config.autoPayStatementFor(plan),
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontSize: 11.5,
                        height: 1.45,
                        color: const Color(0xFF4D4858),
                      ),
                    ),
                  ],
                  const LegalLinkRow(
                    termsIdentifier: 'paywall_terms_link',
                    privacyIdentifier: 'paywall_privacy_link',
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// "[icon] Paying with PhonePe ›", over the pay button (AutoPay Alert's
/// PayingWithBar, as a row): the UPI app Pay Now pays with. Tapping it opens
/// the sheet to change it. With no UPI app, the rupee mark and "Select UPI
/// App".
class _PayingWith extends StatelessWidget {
  const _PayingWith({
    required this.app,
    required this.selectText,
    required this.onTap,
  });

  /// The icon's size in the framed row (6D).
  static const double _iconSize = 32;

  /// The row's words grow with the phone's text size up to this, so that at
  /// the largest sizes it does not push the offer off a small screen (at 2x
  /// it was 80 dp tall on a 320 x 568 phone).
  static const double _maxTextScale = 1.5;

  final UpiApp? app;

  /// `paywall_upi_select_text`, shown when no UPI app is installed.
  final String selectText;

  /// Null while a payment runs.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final UpiApp? app = this.app;
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: _maxTextScale,
      child: Semantics(
        identifier: 'paywall_upi_selector',
        button: true,
        // A framed row the width of the button under it (6D).
        child: Material(
          color: colors.surfaceContainerLowest,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: colors.outlineVariant),
          ),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(16),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 54),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                child: Row(
                  children: <Widget>[
                    _UpiAppIcon(app: app, size: _iconSize),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text.rich(
                        TextSpan(
                          children: <InlineSpan>[
                            if (app != null)
                              TextSpan(
                                text: '${AppLocalizations.of(context).payingWith} ',
                              ),
                            TextSpan(
                              text: app?.name ?? selectText,
                              style: const TextStyle(fontWeight: FontWeight.w700),
                            ),
                          ],
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontSize: 14,
                          color: colors.onSurface,
                        ),
                      ),
                    ),
                    Icon(
                      Icons.chevron_right_rounded,
                      size: 20,
                      color: colors.onSurfaceVariant,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// What the subscription gives, as three small tiles (6D): the plan, the 3D
/// model, the cost and PDF. The app's own words, never claims from outside.
class _Perks extends StatelessWidget {
  const _Perks();

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = AppLocalizations.of(context);
    final List<(IconData, String)> perks = <(IconData, String)>[
      (Icons.grid_view_rounded, l.paywallPerkPlan),
      (Icons.view_in_ar_outlined, l.paywallPerk3d),
      (Icons.description_outlined, l.paywallPerkPack),
    ];
    // Equal heights, whichever text is longest.
    return IntrinsicHeight(
      child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        for (final (int i, (IconData, String) perk) in perks.indexed) ...<Widget>[
          if (i > 0) const SizedBox(width: 10),
          Expanded(child: _PerkTile(icon: perk.$1, text: perk.$2)),
        ],
      ],
      ),
    );
  }
}

class _PerkTile extends StatelessWidget {
  const _PerkTile({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 14),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: <Widget>[
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: colors.surfaceContainerLowest,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, size: 22, color: colors.primary),
          ),
          const SizedBox(height: 8),
          Text(
            text,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              height: 1.35,
              color: colors.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}

/// A UPI app's own icon (PNG bytes from Android), a letter badge when there
/// is none or it cannot be drawn, and a rupee mark when there is no app.
class _UpiAppIcon extends StatelessWidget {
  const _UpiAppIcon({required this.app, required this.size});

  final UpiApp? app;
  final double size;

  @override
  Widget build(BuildContext context) {
    final Uint8List? icon = app?.icon;
    if (icon == null) return _badge(context);
    return ClipRRect(
      borderRadius: BorderRadius.circular(size * 0.22),
      child: Image.memory(
        icon,
        width: size,
        height: size,
        gaplessPlayback: true,
        excludeFromSemantics: true,
        errorBuilder: (BuildContext context, Object error, StackTrace? _) =>
            _badge(context),
      ),
    );
  }

  Widget _badge(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final UpiApp? app = this.app;
    return Container(
      key: const ValueKey<String>('upi_app_badge'),
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: colors.primaryContainer,
        shape: BoxShape.circle,
      ),
      child: app == null || app.name.isEmpty
          ? Icon(
              Icons.currency_rupee_rounded,
              size: size * 0.55,
              color: colors.onPrimaryContainer,
            )
          : Text(
              app.name.characters.first.toUpperCase(),
              // The badge is a fixed size: the letter keeps to it at any
              // text size.
              textScaler: TextScaler.noScaling,
              style: TextStyle(
                color: colors.onPrimaryContainer,
                fontWeight: FontWeight.w700,
                fontSize: size * 0.42,
              ),
            ),
    );
  }
}

/// Only for the simulated gateway, where no money moves.
class _TestModeNotice extends StatelessWidget {
  const _TestModeNotice();

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: <Widget>[
        Icon(Icons.science_outlined, size: 18, color: colors.tertiary),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            AppLocalizations.of(context).paywallTestMode,
            style: theme.textTheme.bodySmall?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
        ),
      ],
    );
  }
}

/// "Unlock Ghar AI" by default; the backend's "1-Day [FREE] Trial" when it
/// sends its own parts. With no badge there is no pill: the price stands
/// right under the title.
class _Heading extends StatelessWidget {
  const _Heading({required this.config, required this.accent});

  final RemoteConfig config;
  final _Accent accent;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final TextStyle? style = theme.textTheme.headlineSmall?.copyWith(
      fontSize: 26,
      fontWeight: FontWeight.w600,
    );

    return Semantics(
      header: true,
      child: Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 8,
        runSpacing: 6,
        children: <Widget>[
          if (config.paywallTitlePrefix.isNotEmpty)
            Text(config.paywallTitlePrefix, style: style),
          if (config.paywallTitleBadge.isNotEmpty)
            DecoratedBox(
              decoration: BoxDecoration(
                color: accent.color,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                child: Text(
                  config.paywallTitleBadge,
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: accent.onColor,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          if (config.paywallTitleSuffix.isNotEmpty)
            Text(config.paywallTitleSuffix, style: style),
        ],
      ),
    );
  }
}

class _Rating extends StatelessWidget {
  const _Rating({required this.value, required this.caption});

  final String value;
  final String caption;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final double stars = (double.tryParse(value) ?? 0).clamp(0, 5).toDouble();
    const Color gold = Color(0xFFF5A623);

    return Semantics(
      label: AppLocalizations.of(context).ratingLabel(value, caption),
      excludeSemantics: true,
      child: Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 6,
        children: <Widget>[
          Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              for (int i = 0; i < 5; i++)
                Icon(
                  stars >= i + 0.75
                      ? Icons.star_rounded
                      : stars >= i + 0.25
                          ? Icons.star_half_rounded
                          : Icons.star_outline_rounded,
                  size: 18,
                  color: gold,
                ),
            ],
          ),
          Text(
            value,
            style: theme.textTheme.bodyLarge?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          if (caption.isNotEmpty)
            Text(
              caption,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
        ],
      ),
    );
  }
}

/// The backend's picture, in the same card as the video.
class _Preview extends StatelessWidget {
  const _Preview({required this.url, required this.aspectRatio});

  final String url;
  final double aspectRatio;

  @override
  Widget build(BuildContext context) {
    return _PreviewCard(
      aspectRatio: aspectRatio,
      child: Image.network(
        url,
        fit: BoxFit.cover,
        excludeFromSemantics: true,
        // The tinted box stays: a broken picture must not move the price
        // around.
        errorBuilder: (BuildContext _, Object _, StackTrace? _) =>
            const SizedBox.shrink(),
      ),
    );
  }
}

/// The rounded, tinted, centred box the picture or the video is drawn in.
class _PreviewCard extends StatelessWidget {
  const _PreviewCard({required this.aspectRatio, required this.child});

  /// Of the screen's width, and the most of its height: the title and the
  /// price must stay in sight above the pay button.
  static const double _widthFraction = 0.62;
  static const double _maxHeightFraction = 0.40;

  final double aspectRatio;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final Size screen = MediaQuery.sizeOf(context);
    return Center(
      child: SizedBox.fromSize(
        size: previewCardSize(
          maxWidth: screen.width * _widthFraction,
          maxHeight: screen.height * _maxHeightFraction,
          ratio: aspectRatio,
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.18),
                blurRadius: 28,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: ColoredBox(
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

/// The backend's video in the preview card: starts by itself, with sound,
/// loops, and pauses or plays on a tap, as CashAlert's does. It is paused
/// while a payment runs, and the plugin pauses it while the app is in the
/// background.
///
/// The card has the shape the backend set from the first frame and never
/// changes size: it used to start 16:9 and grow when the video reported its
/// own shape, pushing the price down. The video is fitted inside, whole.
/// The picture shows in the card while the video loads, and instead of it if
/// it cannot be played; with no picture a failed video leaves no card.
class _PreviewVideo extends StatefulWidget {
  const _PreviewVideo({
    super.key,
    required this.url,
    required this.fallbackImageUrl,
    required this.aspectRatio,
    required this.paused,
  });

  final String url;
  final String? fallbackImageUrl;

  /// Width over height, from the backend.
  final double aspectRatio;

  /// True while a payment runs.
  final bool paused;

  @override
  State<_PreviewVideo> createState() => _PreviewVideoState();
}

class _PreviewVideoState extends State<_PreviewVideo> {
  late final VideoPlayerController _controller =
      VideoPlayerController.networkUrl(Uri.parse(widget.url));
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onPlayerChanged);
    _start();
  }

  Future<void> _start() async {
    try {
      await _controller.initialize();
      await _controller.setLooping(true);
      if (!widget.paused) await _controller.play();
    } catch (_) {
      // A bad URL, a format the phone cannot play, or no network. The paywall
      // works without the video, so this is not reported to the user.
      if (mounted) setState(() => _failed = true);
    }
  }

  void _onPlayerChanged() {
    if (_controller.value.hasError && !_failed) {
      setState(() => _failed = true);
    }
  }

  @override
  void didUpdateWidget(_PreviewVideo oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_controller.value.isInitialized || widget.paused == oldWidget.paused) {
      return;
    }
    // The UPI app comes to the front during a payment; the video waits.
    widget.paused ? _controller.pause() : _controller.play();
  }

  @override
  void dispose() {
    _controller.removeListener(_onPlayerChanged);
    _controller.dispose();
    super.dispose();
  }

  void _toggle() {
    if (!_controller.value.isInitialized) return;
    _controller.value.isPlaying ? _controller.pause() : _controller.play();
  }

  Widget _picture(String url) => Image.network(
        url,
        fit: BoxFit.cover,
        excludeFromSemantics: true,
        errorBuilder: (BuildContext _, Object _, StackTrace? _) =>
            const SizedBox.shrink(),
      );

  @override
  Widget build(BuildContext context) {
    final String? image = widget.fallbackImageUrl;
    if (_failed && image == null) return const SizedBox.shrink();
    final ColorScheme colors = Theme.of(context).colorScheme;
    return _PreviewCard(
      aspectRatio: widget.aspectRatio,
      child: _failed ? _picture(image!) : _player(colors, image),
    );
  }

  Widget _player(ColorScheme colors, String? poster) {
    return Semantics(
      identifier: 'paywall_video',
      label: AppLocalizations.of(context).previewVideoLabel,
      button: true,
      child: GestureDetector(
        onTap: _toggle,
        child: ValueListenableBuilder<VideoPlayerValue>(
          valueListenable: _controller,
          builder: (BuildContext context, VideoPlayerValue value, _) => Stack(
            fit: StackFit.expand,
            children: <Widget>[
              if (!value.isInitialized && poster != null) _picture(poster),
              if (value.isInitialized)
                FittedBox(
                  child: SizedBox.fromSize(
                    // The video's own size, scaled down whole into the card.
                    size: value.size.isEmpty ? const Size(1, 1) : value.size,
                    child: VideoPlayer(_controller),
                  ),
                ),
              if (!value.isInitialized || value.isBuffering)
                Center(
                  child: SizedBox.square(
                    dimension: 32,
                    child: CircularProgressIndicator(
                      strokeWidth: 3,
                      color: colors.primary,
                    ),
                  ),
                )
              else if (!value.isPlaying)
                Center(
                  child: DecoratedBox(
                    decoration: const BoxDecoration(
                      color: Color(0x99000000),
                      shape: BoxShape.circle,
                    ),
                    child: const Padding(
                      padding: EdgeInsets.all(10),
                      child: Icon(
                        Icons.play_arrow_rounded,
                        size: 32,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Where the price stands while the plan is asked for.
class _PlanLoading extends StatelessWidget {
  const _PlanLoading();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 28),
      child: SizedBox.square(
        dimension: 28,
        child: CircularProgressIndicator(strokeWidth: 3),
      ),
    );
  }
}

/// The recurring price struck through beside the trial price, large.
class _Price extends StatelessWidget {
  const _Price({
    required this.config,
    required this.plan,
    required this.accent,
  });

  final RemoteConfig config;
  final PaywallPlan plan;
  final _Accent accent;

  /// The amount's size in logical pixels: the largest text on the screen.
  static const double _amountSize = 92;
  static const String _rupee = '₹';

  /// "₹3" → "3": the sign is drawn on its own, smaller.
  static String _amountOf(String label) =>
      label.startsWith(_rupee) ? label.substring(_rupee.length) : label;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final AppLocalizations l = AppLocalizations.of(context);
    return Semantics(
      label: switch (plan.period) {
        PlanPeriod.month =>
          l.priceLabelMonth(plan.trialPriceLabel, plan.recurringPriceLabel),
        PlanPeriod.week =>
          l.priceLabelWeek(plan.trialPriceLabel, plan.recurringPriceLabel),
      },
      excludeSemantics: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
      Row(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: <Widget>[
          if (config.showStrikePrice) ...<Widget>[
            Text(
              plan.recurringPriceLabel,
              style: theme.textTheme.titleLarge?.copyWith(
                color: colors.onSurfaceVariant,
                decoration: TextDecoration.lineThrough,
                decorationColor: colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(width: 14),
          ],
          Flexible(
            // The price is the hero of the screen: a large amount with a
            // smaller rupee sign raised beside it, as price tags are set.
            // Shrinks to fit for a longer amount (₹49.50) or large text.
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Padding(
                    padding: const EdgeInsets.only(top: _amountSize * 0.16),
                    child: Text(
                      _rupee,
                      style: TextStyle(
                        color: accent.color,
                        fontSize: _amountSize * 0.33,
                        fontWeight: FontWeight.w700,
                        height: 1,
                      ),
                    ),
                  ),
                  const SizedBox(width: 2),
                  Text(
                    _amountOf(plan.trialPriceLabel),
                    key: const ValueKey<String>('paywall_price_amount'),
                    style: TextStyle(
                      color: accent.color,
                      fontSize: _amountSize,
                      fontWeight: FontWeight.w800,
                      height: 1,
                      letterSpacing: -3,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      // A marigold underline: the price tag's mark (6D).
      const SizedBox(height: 6),
      Container(
        width: 90,
        height: 8,
        decoration: BoxDecoration(
          color: const Color(0xFFF2B455),
          borderRadius: BorderRadius.circular(4),
        ),
      ),
        ],
      ),
    );
  }
}

/// One line at a time from the backend's list, changing every few seconds.
class _SocialProof extends StatefulWidget {
  const _SocialProof({
    required this.lines,
    required this.icon,
    required this.color,
  });

  final List<String> lines;

  /// From the backend; blank shows a sparkle.
  final String icon;
  final Color color;

  @override
  State<_SocialProof> createState() => _SocialProofState();
}

class _SocialProofState extends State<_SocialProof> {
  Timer? _timer;
  int _index = 0;

  @override
  void initState() {
    super.initState();
    if (widget.lines.length > 1) {
      _timer = Timer.periodic(
        const Duration(seconds: 3),
        (Timer _) => setState(() => _index += 1),
      );
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    // Modulo here, not in the timer: the list can shrink when the settings
    // are refreshed.
    final String line = widget.lines[_index % widget.lines.length];
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: <Widget>[
            _ConfigIcon(
              value: widget.icon,
              fallback: Icons.auto_awesome,
              size: 18,
              color: widget.color,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                layoutBuilder: (Widget? current, List<Widget> previous) =>
                    Stack(
                  alignment: Alignment.centerLeft,
                  children: <Widget>[...previous, ?current],
                ),
                child: Text(
                  line,
                  key: ValueKey<String>(line),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PurchaseError extends StatelessWidget {
  const _PurchaseError({required this.error});

  final Object error;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final AppFailure failure =
        describeError(error, AppLocalizations.of(context));
    return Semantics(
      liveRegion: true,
      child: Text(
        failure.hint == null
            ? failure.message
            : '${failure.message} ${failure.hint}',
        textAlign: TextAlign.center,
        style: theme.textTheme.bodyMedium?.copyWith(
          color: theme.colorScheme.error,
        ),
      ),
    );
  }
}

/// Over the whole paywall while a payment is prepared, the UPI app opens, or
/// the mandate is confirmed (CashAlert's view_payment_processing.xml). Every
/// wait behind it is capped at a few seconds; Back leaves it.
class _Processing extends StatelessWidget {
  const _Processing({required this.stage, required this.app});

  final CheckoutStage stage;
  final UpiApp? app;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final AppLocalizations l = AppLocalizations.of(context);
    final String title = switch (stage) {
      CheckoutStage.openingApp =>
        app == null ? l.payOpeningUpi : l.payOpeningApp(app!.name),
      CheckoutStage.confirming => l.payConfirming,
      _ => l.payPreparing,
    };
    return Material(
      color: theme.scaffoldBackgroundColor,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              SizedBox.square(
                dimension: 104,
                child: Stack(
                  alignment: Alignment.center,
                  children: <Widget>[
                    SizedBox.expand(
                      child: CircularProgressIndicator(
                        strokeWidth: 4,
                        color: colors.primary,
                      ),
                    ),
                    // While the UPI app opens, its own icon, when Android
                    // gave one; else the brand.
                    if (stage == CheckoutStage.openingApp &&
                        app?.icon != null)
                      _UpiAppIcon(app: app, size: 56)
                    else
                      const BrandLogo(size: 56),
                  ],
                ),
              ),
              const SizedBox(height: 28),
              Semantics(
                liveRegion: true,
                child: Text(
                  title,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                l.payKeepOpen,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The UPI apps on the phone, each with its own icon, opened from the
/// "Paying with" row (or by Pay Now when there is none, to say what to
/// install). The app Pay Now would use is first and ticked.
class _UpiSheet extends StatelessWidget {
  const _UpiSheet({
    required this.apps,
    required this.current,
    required this.title,
    required this.subtitle,
  });

  final List<UpiApp> apps;
  final UpiApp? current;
  final String title;

  /// `paywall_upi_select_text`, over the list of apps.
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 0, 8, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Text(
                title,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            if (apps.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: Text(
                  subtitle,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              )
            else
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: Text(
                  AppLocalizations.of(context).noUpiApp,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            for (final UpiApp app in apps)
              Semantics(
                identifier: 'upi_app_${app.packageName}',
                child: ListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  leading: _UpiAppIcon(app: app, size: 44),
                  title: Text(app.name),
                  trailing: app.packageName == current?.packageName
                      ? Icon(Icons.check, color: theme.colorScheme.primary)
                      : null,
                  onTap: () => Navigator.of(context).pop(app),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// The names the backend can use for an icon, besides an https image.
///
/// A fixed list on purpose: release builds keep only the icons the code
/// names, so an icon chosen by number on the server would draw as a blank
/// box. Add to this list to offer another.
const Map<String, IconData> kPaywallIcons = <String, IconData>{
  'check': Icons.check_rounded,
  'check_circle': Icons.check_circle_rounded,
  'verified': Icons.verified_rounded,
  'lock': Icons.lock_rounded,
  'shield': Icons.shield_rounded,
  'security': Icons.security_rounded,
  'star': Icons.star_rounded,
  'sparkle': Icons.auto_awesome,
  'bolt': Icons.bolt_rounded,
  'rocket': Icons.rocket_launch_rounded,
  'bell': Icons.notifications_rounded,
  'rupee': Icons.currency_rupee_rounded,
  'wallet': Icons.account_balance_wallet_rounded,
  'card': Icons.credit_card_rounded,
  'gift': Icons.card_giftcard_rounded,
  'offer': Icons.local_offer_rounded,
  'crown': Icons.workspace_premium_rounded,
  'diamond': Icons.diamond_rounded,
  'heart': Icons.favorite_rounded,
  'thumb_up': Icons.thumb_up_rounded,
  'people': Icons.groups_rounded,
  'support': Icons.support_agent_rounded,
  'clock': Icons.schedule_rounded,
  'calendar': Icons.calendar_month_rounded,
  'cancel': Icons.cancel_rounded,
  'phone': Icons.smartphone_rounded,
  'cloud': Icons.cloud_done_rounded,
  'ad_free': Icons.block_rounded,
  'home': Icons.home_rounded,
  'floor_plan': Icons.architecture_rounded,
  'calculator': Icons.calculate_rounded,
  'share': Icons.share_rounded,
};

/// An icon chosen by the backend: an https image, a name from
/// [kPaywallIcons], or [fallback] for blank, unknown or a broken image.
class _ConfigIcon extends StatelessWidget {
  const _ConfigIcon({
    required this.value,
    required this.fallback,
    required this.size,
    required this.color,
  });

  final String value;
  final IconData fallback;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final Uri? uri = Uri.tryParse(value);
    if (uri != null && uri.isScheme('https') && uri.host.isNotEmpty) {
      return Image.network(
        value,
        width: size,
        height: size,
        fit: BoxFit.contain,
        excludeFromSemantics: true,
        // Decoded at the size drawn: the backend may send a large file.
        cacheWidth: (size * MediaQuery.devicePixelRatioOf(context)).round(),
        errorBuilder: (BuildContext _, Object _, StackTrace? _) =>
            Icon(fallback, size: size, color: color),
      );
    }
    return Icon(
      kPaywallIcons[value.toLowerCase()] ?? fallback,
      size: size,
      color: color,
    );
  }
}

/// The preview card's size: [maxWidth] at the backend's [ratio], or narrower
/// when that would be taller than [maxHeight]. It depends on the settings
/// alone, never on the video, so it is the same before and after the video
/// loads.
@visibleForTesting
Size previewCardSize({
  required double maxWidth,
  required double maxHeight,
  required double ratio,
}) {
  double width = maxWidth;
  double height = width / ratio;
  if (height > maxHeight) {
    height = maxHeight;
    width = height * ratio;
  }
  return Size(width, height);
}

/// The colours the backend's accent decides, or the theme's when it sends
/// none, which keeps the screen exactly as it is without the setting.
@immutable
class _Accent {
  const _Accent({required this.color, required this.onColor});

  factory _Accent.of(Color? backend, ColorScheme colors) {
    if (backend == null) {
      return _Accent(color: colors.primary, onColor: colors.onPrimary);
    }
    // Text on the pill must stay readable whatever colour is sent.
    final Color on =
        ThemeData.estimateBrightnessForColor(backend) == Brightness.dark
            ? Colors.white
            : Colors.black;
    return _Accent(color: backend, onColor: on);
  }

  final Color color;
  final Color onColor;
}
