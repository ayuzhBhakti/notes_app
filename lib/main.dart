import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show SystemChrome, DeviceOrientation;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;

import 'firebase_options.dart';
import 'l10n/app_localizations.dart';
import 'models/app_language.dart';
import 'models/install_source.dart';
import 'providers.dart';
import 'screens/app_gate.dart';
import 'services/analytics.dart';
import 'services/attribution_service.dart';
import 'services/deep_link_service.dart';
import 'services/install_referrer_service.dart';
import 'services/onboarding_store.dart';
import 'theme.dart';
import 'utils/app_locales.dart';
import 'utils/errors.dart';
import 'widgets/update_lifecycle.dart';

Future<void> main() async {
  final WidgetsBinding binding = WidgetsFlutterBinding.ensureInitialized();

  // The app is portrait-only. The Android manifest also locks the activity
  // (covering the native splash); this covers the Flutter side and iOS.
  await SystemChrome.setPreferredOrientations(const <DeviceOrientation>[
    DeviceOrientation.portraitUp,
  ]);

  // Before runApp, so this observer is asked about an incoming link ahead of
  // the one WidgetsApp registers. See DeepLinkService.start.
  final DeepLinkService deepLinks = DeepLinkService(binding)..start();

  // The same stateless object analyticsProvider hands out; made here because
  // these two events come before there is a ProviderScope to read it from.
  const Analytics analytics = Analytics(MethodChannelAnalyticsClient());
  analytics.appOpened();

  final OnboardingStore onboardingStore;
  String? installReferrer;
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    onboardingStore = await OnboardingStore.open();

    // Until Play has given an answer that settles it (see isReferrerFinal).
    // For attribution only: everyone signs in by phone whatever it says. A
    // failed read is left unmarked and tried again on the next launch.
    if (!onboardingStore.installReferrerChecked) {
      final InstallReferrer? answer =
          await const InstallReferrerService().fetch();
      if (answer != null) {
        final int attempt = onboardingStore.installReferrerAttempts + 1;
        if (isReferrerFinal(answer.referrer, attempt)) {
          // Once per install. A Meta ad click is decoded later, after the
          // first frame, by AttributionService.
          await recordInstallAttribution(
            store: onboardingStore,
            analytics: analytics,
            answer: answer,
            attempt: attempt,
          );
          await onboardingStore.markInstallReferrerChecked();
        } else {
          await onboardingStore.saveInstallReferrerAttempts(attempt);
        }
        final InstallSource source = InstallSource.parse(answer.referrer);
        // Remembered for the web-page step, which runs many launches later and
        // no longer has the referrer. Anything but the unattributed default is
        // worth keeping; an unmatched source just falls back to the global URL.
        // The raw utm_source on purpose: it is the webview_sources key.
        if (source.source != InstallSource.sourceUnknown) {
          await onboardingStore.saveInstallSource(source.source.toLowerCase());
        }
        installReferrer = answer.referrer;
      }
    }
  } catch (error) {
    // A failure here means the app can never work, so show why rather than
    // leaving the user on a black screen.
    // Before the store is open, so the language is the default one.
    runApp(_BootstrapErrorApp(
      strings: lookupAppLocalizations(AppLanguage.fallback.locale),
      error: error,
    ));
    return;
  }

  runApp(
    ProviderScope(
      overrides: <Override>[
        deepLinkServiceProvider.overrideWithValue(deepLinks),
        onboardingStoreProvider.overrideWithValue(onboardingStore),
        installReferrerProvider.overrideWithValue(installReferrer),
      ],
      child: const NotesApp(),
    ),
  );
}

class NotesApp extends ConsumerWidget {
  const NotesApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp(
      title: 'Ghar AI',
      debugShowCheckedModeBanner: false,
      // The whole app follows the language chosen on the first screen or in
      // Settings, not the phone's: everyone gets the screen to choose.
      locale: ref.watch(appLanguageProvider).locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: appLocalizationsDelegates,
      theme: buildNotesTheme(Brightness.light),
      darkTheme: buildNotesTheme(Brightness.dark),
      // No `home`: a cold-start deep link reaches Flutter as the platform's
      // initial route name, which takes precedence over `initialRoute`. With
      // `home`, the Navigator would try to push that URL as a named route and
      // report an error. The link is read by DeepLinkService instead, so
      // whatever the initial route name is, the app starts on the one root
      // route. `home` and `onGenerateInitialRoutes` cannot be combined, hence
      // `onGenerateRoute`.
      onGenerateInitialRoutes: (String _) => <Route<void>>[_rootRoute()],
      onGenerateRoute: (RouteSettings _) => _rootRoute(),
    );
  }

  static Route<void> _rootRoute() => MaterialPageRoute<void>(
        settings: const RouteSettings(name: Navigator.defaultRouteName),
        builder: (BuildContext _) => const UpdateLifecycle(child: AppGate()),
      );
}

class _BootstrapErrorApp extends StatelessWidget {
  const _BootstrapErrorApp({required this.strings, required this.error});

  final AppLocalizations strings;
  final Object error;

  @override
  Widget build(BuildContext context) {
    final AppFailure failure = describeError(error, strings);
    return MaterialApp(
      locale: AppLanguage.fallback.locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: appLocalizationsDelegates,
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              const Icon(Icons.error_outline, size: 48),
              const SizedBox(height: 16),
              Text(
                strings.bootstrapFailed('Ghar AI'),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              Text(failure.message, textAlign: TextAlign.center),
              if (failure.hint != null) ...<Widget>[
                const SizedBox(height: 8),
                Text(
                  failure.hint!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 12),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
