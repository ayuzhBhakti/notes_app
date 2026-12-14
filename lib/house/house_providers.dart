import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/onboarding.dart';
import '../providers.dart';
import '../services/analytics.dart';
import '../services/evos_backend.dart';
import '../utils/errors.dart';
import 'house_models.dart';
import 'house_strings.dart';

// The house screens' state. Kept out of providers.dart, which is the
// onboarding and payment state and long enough already.

/// The language of the house screens, saved on the device.
class HouseLanguageController extends Notifier<HouseLanguage> {
  @override
  HouseLanguage build() => HouseLanguage.fromCode(
        ref.watch(onboardingStoreProvider).houseLanguage,
      );

  void choose(HouseLanguage language) {
    if (language == state) return;
    state = language;
    // Not awaited: SharedPreferences updates its in-memory copy at once.
    unawaited(
      ref.read(onboardingStoreProvider).saveHouseLanguage(language.code),
    );
    ref.read(analyticsProvider).houseLanguageChanged(language.code);
  }
}

final NotifierProvider<HouseLanguageController, HouseLanguage>
    houseLanguageProvider =
    NotifierProvider<HouseLanguageController, HouseLanguage>(
  HouseLanguageController.new,
);

final Provider<HouseStrings> houseStringsProvider = Provider<HouseStrings>(
  (Ref ref) => HouseStrings.of(ref.watch(houseLanguageProvider)),
);

/// A failed read is shown with a "Try again" button. Riverpod's own retries
/// would only keep the spinner turning for a server that has just said no.
Duration? _noRetry(int retryCount, Object error) => null;

/// Whether the home screen is what is showing: someone is signed in and past
/// the paywall. The plots and the day's allowance are one person's; watching
/// this makes both start again when that person changes (a log-out and
/// another sign-in on the same phone), so nobody is shown someone else's.
bool _watchAtHome(Ref ref) {
  final OnboardingStage stage = ref.watch(
    onboardingControllerProvider.select((OnboardingState s) => s.stage),
  );
  return stage == OnboardingStage.web || stage == OnboardingStage.notes;
}

/// The user's plots, newest first.
class HouseSessionsController extends AsyncNotifier<List<HouseSession>> {
  /// Plots the server made or changed since the list was last read. A list
  /// that arrives late (a slow first load, a refresh started earlier) is
  /// older than these and must not drop them.
  final Map<String, HouseSession> _made = <String, HouseSession>{};

  /// Counts the reads, so an answer overtaken by a newer read is ignored.
  int _reads = 0;

  @override
  Future<List<HouseSession>> build() async {
    _made.clear();
    if (!_watchAtHome(ref)) return const <HouseSession>[];
    return _read();
  }

  Future<List<HouseSession>> _read() async {
    _reads += 1;
    final List<HouseSession> listed =
        await ref.read(evosBackendProvider).houseSessions();
    return _withMade(listed);
  }

  /// [listed] with the plots made meanwhile on top, each in place of the
  /// copy the list has of it.
  List<HouseSession> _withMade(List<HouseSession> listed) => <HouseSession>[
        ..._made.values.toList().reversed,
        ...listed.where((HouseSession s) => !_made.containsKey(s.id)),
      ];

  /// Puts a plot the server has just made or changed at the top, without
  /// asking for the whole list again.
  void put(HouseSession session) {
    _made
      ..remove(session.id)
      ..[session.id] = session;
    final List<HouseSession>? current = state.value;
    state = AsyncData<List<HouseSession>>(
      _withMade(current ?? const <HouseSession>[]),
    );
    // The list had not arrived (still loading, or it failed): the plots made
    // before are not in it yet. Fetch them now, behind what is showing.
    if (current == null) unawaited(reload());
  }

  /// Reads the list again. What is showing stays until the answer comes; an
  /// error replaces it only when there was nothing to show.
  Future<void> reload() async {
    final int read = _reads + 1;
    if (!state.hasValue) state = const AsyncLoading<List<HouseSession>>();
    final AsyncValue<List<HouseSession>> next = await AsyncValue.guard(_read);
    // Overtaken by a newer read, or the person changed meanwhile.
    if (!ref.mounted || read != _reads) return;
    if (next.hasError && state.hasValue) return;
    state = next;
  }
}

final AsyncNotifierProvider<HouseSessionsController, List<HouseSession>>
    houseSessionsProvider =
    AsyncNotifierProvider<HouseSessionsController, List<HouseSession>>(
  HouseSessionsController.new,
  retry: _noRetry,
);

/// One plot by id, as the list has it now. Null while the list is loading or
/// when the plot is not in it. For `houseSessionsProvider.select`.
HouseSession? findHouseSession(AsyncValue<List<HouseSession>> list, String id) {
  for (final HouseSession session in list.value ?? const <HouseSession>[]) {
    if (session.id == id) return session;
  }
  return null;
}

/// How many plans are left today. Every answer of the server carries it, so
/// it is asked for once and then kept up to date from those.
class HouseQuotaController extends AsyncNotifier<HouseQuota> {
  @override
  Future<HouseQuota> build() async {
    // Nobody is at home to be shown it.
    if (!_watchAtHome(ref)) {
      return const HouseQuota(limit: 0, used: 0, remaining: 0);
    }
    return ref.read(evosBackendProvider).houseQuota();
  }

  void set(HouseQuota quota) => state = AsyncData<HouseQuota>(quota);
}

final AsyncNotifierProvider<HouseQuotaController, HouseQuota>
    houseQuotaProvider =
    AsyncNotifierProvider<HouseQuotaController, HouseQuota>(
  HouseQuotaController.new,
  retry: _noRetry,
);

/// Asks the server for a plan, a change or a cost, and puts the answer where
/// the screens read it. Every call either returns the result or throws a
/// [HouseFailure] or a [BackendFailure]; `houseErrorText` words either.
class HouseActions {
  HouseActions(this._ref);

  final Ref _ref;

  Future<HouseResult> makeNaksha({HouseForm? form, String? sessionId}) => _run(
        'naksha',
        <String, Object>{
          'new_plot': sessionId == null,
          if (form != null) ...<String, Object>{
            'has_notes': form.notes.isNotEmpty,
            'upper_floors': form.upperFloors,
            'quality': form.quality.name,
            'scope': form.scope.name,
          },
        },
        (EvosBackend backend) =>
            backend.makeNaksha(sessionId: sessionId, form: form),
      );

  Future<HouseResult> changeNaksha(String sessionId, String changes) => _run(
        'change',
        const <String, Object>{},
        (EvosBackend backend) => backend.changeNaksha(sessionId, changes),
      );

  Future<HouseResult> makeKharcha({String? sessionId, HouseForm? form}) => _run(
        'kharcha',
        <String, Object>{'new_plot': sessionId == null},
        (EvosBackend backend) =>
            backend.makeKharcha(sessionId: sessionId, form: form),
      );

  Future<HouseResult> _run(
    String kind,
    Map<String, Object> details,
    Future<HouseResult> Function(EvosBackend backend) call,
  ) async {
    final Analytics analytics = _ref.read(analyticsProvider);
    analytics.houseRequested(kind, details);
    try {
      final HouseResult result = await call(_ref.read(evosBackendProvider));
      _ref.read(houseSessionsProvider.notifier).put(result.session);
      _ref.read(houseQuotaProvider.notifier).set(result.quota);
      analytics.houseMade(kind, <String, Object>{
        'by_ai': result.session.madeByAi,
        'notes_applied': ?result.notesApplied,
        'plans_left': result.quota.remaining,
      });
      return result;
    } on HouseFailure catch (failure) {
      // A refusal still says where things stand: what is left today, and the
      // plot as it is after a change that was not made.
      final HouseQuota? quota = failure.quota;
      if (quota != null) _ref.read(houseQuotaProvider.notifier).set(quota);
      final HouseSession? session = failure.session;
      if (session != null) {
        _ref.read(houseSessionsProvider.notifier).put(session);
      }
      analytics.houseFailed(kind, failure.kind.name);
      if (failure.kind == HouseError.subscriptionRequired) {
        // Asks the server who has paid, which shows the paywall.
        await _ref.read(onboardingControllerProvider.notifier).refresh();
      }
      rethrow;
    } on BackendFailure catch (failure) {
      analytics.houseFailed(kind, errorCode(failure));
      if (failure.kind == BackendError.signedOut) {
        // The server has ended the sign-in: back to the mobile number.
        _ref.read(onboardingControllerProvider.notifier).sessionExpired();
      }
      rethrow;
    }
  }
}

final Provider<HouseActions> houseActionsProvider =
    Provider<HouseActions>(HouseActions.new);

/// What to tell the user about [error], in their language.
String houseErrorText(HouseStrings strings, Object error) {
  if (error is HouseFailure) {
    return switch (error.kind) {
      HouseError.dailyLimit => strings.errorDailyLimit,
      HouseError.changesUnavailable => strings.errorChangesUnavailable,
      HouseError.changesFailed => strings.errorChangesFailed,
      HouseError.changesNotApplied => strings.errorChangesNotApplied,
      HouseError.subscriptionRequired => strings.errorSubscriptionRequired,
      HouseError.invalidInput || HouseError.failed => strings.errorFailed,
    };
  }
  if (error is BackendFailure) {
    return switch (error.kind) {
      BackendError.network => strings.errorNetwork,
      BackendError.signedOut => strings.errorSignedOut,
      _ => strings.errorFailed,
    };
  }
  return strings.errorFailed;
}
