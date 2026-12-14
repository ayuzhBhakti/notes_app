/// What the backend says about app updates, from two public `app_config` rows.
/// Changing them needs no app release.
class UpdatePolicy {
  const UpdatePolicy({this.minVersionCode = 0, this.flexibleEnabled = false});

  /// An install whose versionCode is below this must update before it can be
  /// used. 0 forces nothing.
  final int minVersionCode;

  /// Whether Play's background (flexible) update is offered.
  final bool flexibleEnabled;

  static const String minVersionCodeKey = 'update_min_version_code';
  static const String flexibleEnabledKey = 'update_flexible_enabled';

  /// Parses defensively: a row that is missing, not a whole number or negative
  /// counts as 0, and anything but the word `true` leaves flexible off.
  factory UpdatePolicy.fromConfig(Map<String, String> config) {
    final int? min = int.tryParse((config[minVersionCodeKey] ?? '').trim());
    final String flexible =
        (config[flexibleEnabledKey] ?? '').trim().toLowerCase();
    return UpdatePolicy(
      minVersionCode: (min == null || min < 0) ? 0 : min,
      flexibleEnabled: flexible == 'true',
    );
  }
}
