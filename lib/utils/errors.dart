import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderException;

import '../l10n/app_localizations.dart';
import '../services/evos_backend.dart' show BackendError, BackendFailure;
import '../services/payment_gateway.dart' show PaymentError, PaymentFailure;

/// A failure rendered for a human, with an optional actionable hint.
class AppFailure {
  const AppFailure(this.message, {this.hint});

  final String message;
  final String? hint;
}

/// A short, stable name for an error, for analytics. Never the error's
/// message: that is free text and can contain an email address or a document
/// path.
String errorCode(Object error) {
  if (error is ProviderException) return errorCode(error.exception);
  if (error is BackendFailure) return error.code ?? error.kind.name;
  if (error is PaymentFailure) return error.code ?? error.kind.name;
  // Covers FirebaseAuthException, which extends it.
  if (error is FirebaseException) return error.code;
  return error.runtimeType.toString();
}

/// Maps any thrown object to something worth showing a user, in the app's
/// language ([l]).
AppFailure describeError(Object error, AppLocalizations l) {
  // Riverpod 3 wraps errors that propagate through ref.watch/ref.read. Unwrap
  // first or every message would read "ProviderException".
  if (error is ProviderException) {
    return describeError(error.exception, l);
  }

  if (error is BackendFailure) {
    return switch (error.kind) {
      BackendError.network =>
        AppFailure(l.errNetwork, hint: l.errNetworkHint),
      BackendError.invalidPhone => AppFailure(l.phoneInvalidIndia),
      BackendError.tooManyRequests =>
        AppFailure(l.errTooMany, hint: l.errTooManyHint),
      BackendError.wrongCode =>
        AppFailure(l.errWrongCode, hint: l.errWrongCodeHint),
      BackendError.signedOut => AppFailure(l.errSignedOut),
      BackendError.countryNotSupported =>
        AppFailure(l.errCountry, hint: l.errCountryHint),
      BackendError.alreadySubscribed => AppFailure(l.errAlreadySubscribed),
      BackendError.planChanged => AppFailure(l.errPlanChanged),
      BackendError.notConfigured || BackendError.server => AppFailure(
          l.errServer,
          // Lets a tester or a support request say exactly what failed.
          hint: error.code == null ? null : l.errCodeHint(error.code!),
        ),
    };
  }

  if (error is PaymentFailure) {
    return switch (error.kind) {
      PaymentError.upiAppUnavailable =>
        AppFailure(l.errUpiUnavailable, hint: l.errUpiUnavailableHint),
      PaymentError.declined =>
        AppFailure(l.errDeclined, hint: l.errDeclinedHint),
      PaymentError.pending => AppFailure(l.errPending, hint: l.errPendingHint),
      PaymentError.slowNetwork =>
        AppFailure(l.errNetwork, hint: l.errSlowNetworkHint),
      PaymentError.unsupported => AppFailure(l.errUnsupported),
    };
  }

  // The Firebase notes path is unused since 2026-10-22; kept worded in case
  // a device with an old session still reaches it.
  if (error is FirebaseAuthException) {
    return error.code == 'network-request-failed'
        ? AppFailure(l.errNetwork, hint: l.errNetworkHint)
        : AppFailure(l.errGeneric);
  }

  if (error is FirebaseException) {
    return switch (error.code) {
      'unauthenticated' => AppFailure(l.errSignedOut),
      'unavailable' => AppFailure(l.errNetwork, hint: l.errNetworkHint),
      _ => AppFailure(l.errGeneric),
    };
  }

  return AppFailure(l.errGeneric);
}
