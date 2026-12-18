/// Why a call to the backend did not succeed. Deliberately few: each is
/// something the user is told differently, or analytics counts separately.
enum BackendError {
  /// The build was given no Supabase project.
  notConfigured,
  network,

  /// There is no phone sign-in, or the server no longer accepts it.
  signedOut,
  invalidPhone,
  tooManyRequests,

  /// The code is wrong or has expired. The server does not say which.
  wrongCode,

  /// Codes cannot be delivered to the number's country.
  countryNotSupported,

  /// Asked to start a subscription for someone who already has access.
  alreadySubscribed,

  /// The checkout said it showed a plan (`shown_period`, `shown_amount`)
  /// that is no longer the one the server would charge: a 409 with
  /// `{"error":"plan_changed"}`. The paywall asks again and the user decides;
  /// the payment is never retried by itself.
  planChanged,
  server,
}

/// Carries no message from the server: those are written for developers and
/// can contain a phone number.
class BackendFailure implements Exception {
  const BackendFailure(this.kind, {this.code});

  final BackendError kind;

  /// The server's own short name for the failure, such as
  /// `cashfree_auth_failed`, when it sent one. Shown to the user under the
  /// message and sent to analytics, so a failure can be identified without
  /// the server's logs. Never a message, which could hold personal data.
  final String? code;

  @override
  String toString() => 'BackendFailure(${code ?? kind.name})';
}
