import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:video_player/video_player.dart';

import '../../models/remote_config.dart';
import '../../providers.dart';
import '../../services/payment_gateway.dart';
import '../../utils/errors.dart';
import '../../widgets/brand.dart';
import '../../widgets/legal_links.dart';

/// Third screen of the deep-link flow: the trial offer, paid by UPI AutoPay.
///
/// One column, in this order: the name, a large square picture (or video), the
/// title, the trial price, what will be charged every month, the feature
/// badges and the legal links. Pinned at the foot: the UPI app on the left and
/// "Try Now" on the right. Every word, price, icon,
/// picture and the accent colour can come from the backend (the
/// `paywall_*` rows of `app_config`); a part with nothing to show is left out,
/// and a blank text falls back to the app's own.
class PaywallScreen extends ConsumerStatefulWidget {
  const PaywallScreen({super.key});

  @override
  ConsumerState<PaywallScreen> createState() => _PaywallScreenState();
}

class _PaywallScreenState extends ConsumerState<PaywallScreen> {
  /// Null until the user picks; the first installed app is used until then.
  UpiApp? _picked;

  /// The app the current payment goes through, for the processing screen.
  UpiApp? _paying;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    ref.read(analyticsProvider).paywallViewed();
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

  Future<UpiApp?> _pickUpiApp(List<UpiApp> apps, UpiApp? current) async {
    final UpiApp? chosen = await showModalBottomSheet<UpiApp>(
      context: context,
      showDragHandle: true,
      builder: (BuildContext context) => _UpiSheet(
        apps: apps,
        current: current,
        title: ref.read(remoteConfigProvider).upiSheetTitle,
      ),
    );
    if (chosen != null && mounted) {
      if (chosen.packageName != current?.packageName) {
        ref.read(analyticsProvider).upiAppSelected(chosen.name);
      }
      setState(() => _picked = chosen);
    }
    return chosen;
  }

  Future<void> _tryNow(List<UpiApp> apps, UpiApp? selected) async {
    // Nothing to pay with yet: the sheet says what to install.
    final UpiApp? app = selected ?? await _pickUpiApp(apps, null);
    if (app == null || !mounted) return;
    setState(() => _paying = app);
    await ref.read(purchaseControllerProvider.notifier).subscribe(app);
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final RemoteConfig config = ref.watch(remoteConfigProvider);
    final PaymentGateway gateway = ref.watch(paymentGatewayProvider);
    final AsyncValue<void> purchase = ref.watch(purchaseControllerProvider);
    final bool busy = purchase.isLoading;
    final List<UpiApp> apps =
        ref.watch(upiAppsProvider).value ?? const <UpiApp>[];
    // A pick made earlier can go stale if that app is uninstalled meanwhile.
    final UpiApp? selected = apps
            .where((UpiApp a) => a.packageName == _picked?.packageName)
            .firstOrNull ??
        apps.firstOrNull;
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
          _paywall(context, config, gateway, purchase, busy, apps, selected,
              accent),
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
    UpiApp? selected,
    _Accent accent,
  ) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: <Widget>[
            // No "Log out" here, by decision: the paywall leads only forward.
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 16, 20, 0),
              child: Center(child: BrandHeader()),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 20, 24, 4),
                child: Column(
                  children: <Widget>[
                    if (config.previewVideoUrl != null) ...<Widget>[
                      _PreviewVideo(
                        // A new URL from the backend starts a new player.
                        key: ValueKey<String>(config.previewVideoUrl!),
                        url: config.previewVideoUrl!,
                        fallbackImageUrl: config.previewImageUrl,
                        aspectRatio: config.videoAspectRatio,
                        paused: busy,
                      ),
                      const SizedBox(height: 20),
                    ] else if (config.previewImageUrl != null) ...<Widget>[
                      _Preview(
                        url: config.previewImageUrl!,
                        aspectRatio: config.videoAspectRatio,
                      ),
                      const SizedBox(height: 20),
                    ],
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
                    const SizedBox(height: 4),
                    _Price(config: config, accent: accent),
                    const SizedBox(height: 4),
                    // Always shown: the sentence that says money will be taken
                    // every month. The backend may word it; blank falls back
                    // to the app's own, so it can never disappear.
                    Text(
                      config.autoPayStatement,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    if (gateway.isSimulated) ...<Widget>[
                      const SizedBox(height: 8),
                      const _TestModeNotice(),
                    ],
                    if (config.ratingValue.isNotEmpty) ...<Widget>[
                      const SizedBox(height: 12),
                      _Rating(
                        value: config.ratingValue,
                        caption: config.ratingCaption,
                      ),
                    ],
                    if (config.features.isNotEmpty) ...<Widget>[
                      const SizedBox(height: 20),
                      _Features(config: config, accent: accent),
                    ],
                    if (config.socialProofs.isNotEmpty) ...<Widget>[
                      const SizedBox(height: 20),
                      _SocialProof(
                        lines: config.socialProofs,
                        icon: config.socialProofIcon,
                        color: accent.color,
                      ),
                    ],
                    const SizedBox(height: 4),
                    const LegalLinkRow(
                      termsIdentifier: 'paywall_terms_link',
                      privacyIdentifier: 'paywall_privacy_link',
                    ),
                  ],
                ),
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
                  padding: const EdgeInsets.fromLTRB(24, 8, 24, 8),
                  child: _PurchaseError(error: purchase.error!),
                ),
              ),
            _PayBar(
              config: config,
              upiAppName: selected?.name,
              onPickUpiApp: busy ? null : () => _pickUpiApp(apps, selected),
              onPay: busy ? null : () => _tryNow(apps, selected),
            ),
          ],
        ),
      ),
    );
  }
}

/// The foot of the screen, always in sight: the UPI app on the left, the pay
/// button on the right.
class _PayBar extends StatelessWidget {
  const _PayBar({
    required this.config,
    required this.upiAppName,
    required this.onPickUpiApp,
    required this.onPay,
  });

  final RemoteConfig config;

  /// Null when no UPI app is installed.
  final String? upiAppName;

  /// Null while a payment runs.
  final VoidCallback? onPickUpiApp;
  final VoidCallback? onPay;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final TextStyle? bold = theme.textTheme.titleMedium?.copyWith(
      fontWeight: FontWeight.w700,
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: colors.outlineVariant)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 20, 10),
        child: Row(
          children: <Widget>[
            Expanded(
              child: Semantics(
                identifier: 'paywall_upi_selector',
                button: true,
                child: TextButton(
                  onPressed: onPickUpiApp,
                  style: TextButton.styleFrom(
                    foregroundColor: colors.onSurface,
                    alignment: Alignment.centerLeft,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 12,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Flexible(
                        child: Text(
                          upiAppName ?? config.upiSelectText,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: bold,
                        ),
                      ),
                      const Icon(Icons.keyboard_arrow_down),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Semantics(
              identifier: 'paywall_try_now_button',
              child: ConstrainedBox(
                // Huge text or a long button text is cut, not overflowed.
                constraints: const BoxConstraints.tightFor(height: 52).copyWith(
                  maxWidth: MediaQuery.sizeOf(context).width * 0.5,
                ),
                child: FilledButton(
                  onPressed: onPay,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(132, 52),
                    padding: const EdgeInsets.symmetric(horizontal: 28),
                    textStyle: bold,
                  ),
                  // The processing screen covers this while busy.
                  child: Text(
                    config.ctaText,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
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
            'Test mode: no payment is taken.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
        ),
      ],
    );
  }
}

/// "1-Day Trial", or "1-Day [FREE] Trial" when the backend sends a badge. With
/// none there is no pill: the price stands right under the title.
class _Heading extends StatelessWidget {
  const _Heading({required this.config, required this.accent});

  final RemoteConfig config;
  final _Accent accent;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final TextStyle? style = theme.textTheme.headlineSmall?.copyWith(
      fontWeight: FontWeight.w700,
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
      label: 'Rated $value out of 5. $caption',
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
  static const double _widthFraction = 0.82;
  static const double _maxHeightFraction = 0.37;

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
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: ColoredBox(
            color: Theme.of(context).colorScheme.surfaceContainerHighest,
            child: child,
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
      label: 'Preview video',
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

class _Features extends StatelessWidget {
  const _Features({required this.config, required this.accent});

  final RemoteConfig config;
  final _Accent accent;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final List<String> features = config.features;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        for (int i = 0; i < features.length; i++)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Column(
                children: <Widget>[
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: accent.container,
                      shape: BoxShape.circle,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(10),
                      child: _ConfigIcon(
                        value: config.featureIcon(i),
                        fallback: Icons.check_rounded,
                        size: 20,
                        color: accent.onContainer,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    features[i],
                    textAlign: TextAlign.center,
                    style: theme.textTheme.labelMedium,
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// The monthly price struck through beside the trial price, large.
class _Price extends StatelessWidget {
  const _Price({required this.config, required this.accent});

  final RemoteConfig config;
  final _Accent accent;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    return Semantics(
      label: '${config.trialPriceLabel} today, '
          'then ${config.recurringPriceLabel} a month',
      excludeSemantics: true,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: <Widget>[
          if (config.showStrikePrice) ...<Widget>[
            Text(
              config.recurringPriceLabel,
              style: theme.textTheme.titleLarge?.copyWith(
                color: colors.onSurfaceVariant,
                decoration: TextDecoration.lineThrough,
                decorationColor: colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(width: 14),
          ],
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                config.trialPriceLabel,
                style: theme.textTheme.displayLarge?.copyWith(
                  color: accent.color,
                  fontWeight: FontWeight.w700,
                  height: 1.1,
                ),
              ),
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
    final AppFailure failure = describeError(error);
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
    final String title = switch (stage) {
      CheckoutStage.openingApp =>
        app == null ? 'Opening your UPI app' : 'Opening ${app!.name}',
      CheckoutStage.confirming => 'Confirming your payment',
      _ => 'Getting your payment ready',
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
                'This takes a few seconds. Please keep the app open.',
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

class _UpiSheet extends StatelessWidget {
  const _UpiSheet({
    required this.apps,
    required this.current,
    required this.title,
  });

  final List<UpiApp> apps;
  final UpiApp? current;
  final String title;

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
            if (apps.isEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: Text(
                  'No UPI app was found on this phone. Install PhonePe, '
                  'Google Pay, Paytm or BHIM, then come back.',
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
                  leading: CircleAvatar(
                    backgroundColor: theme.colorScheme.primaryContainer,
                    foregroundColor: theme.colorScheme.onPrimaryContainer,
                    child: Text(app.name.characters.first),
                  ),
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
  const _Accent({
    required this.color,
    required this.onColor,
    required this.container,
    required this.onContainer,
  });

  factory _Accent.of(Color? backend, ColorScheme colors) {
    if (backend == null) {
      return _Accent(
        color: colors.primary,
        onColor: colors.onPrimary,
        container: colors.primaryContainer,
        onContainer: colors.onPrimaryContainer,
      );
    }
    // Text on the pill must stay readable whatever colour is sent.
    final Color on =
        ThemeData.estimateBrightnessForColor(backend) == Brightness.dark
            ? Colors.white
            : Colors.black;
    return _Accent(
      color: backend,
      onColor: on,
      container: backend.withValues(alpha: 0.15),
      onContainer: backend,
    );
  }

  final Color color;
  final Color onColor;
  final Color container;
  final Color onContainer;
}
