import 'dart:ui' show Locale;

/// The app's eight languages, Kisan Bhai's (owner's decision, 2026-12-16), in
/// the language screen's order: Hindi first (the default) with Hinglish next
/// to it, then English and the rest.
///
/// [code] is what is saved on the device, sent to analytics and to the
/// server, and used in the backend's per-language rows (`paywall_title_hi`,
/// `paywall_features_hinglish`). **Never change a code:** phones have it
/// saved, and the backend's rows are named after it.
enum AppLanguage {
  hindi('hi', 'हिन्दी', 'Hindi', 'hin'),
  hinglish('hinglish', 'Hinglish', 'Hindi + English', 'hin'),
  english('en', 'English', 'English', 'eng'),
  marathi('mr', 'मराठी', 'Marathi', 'mar'),
  telugu('te', 'తెలుగు', 'Telugu', 'tel'),
  tamil('ta', 'தமிழ்', 'Tamil', 'tam'),
  kannada('kn', 'ಕನ್ನಡ', 'Kannada', 'kan'),
  malayalam('ml', 'മലയാളം', 'Malayalam', 'mal');

  const AppLanguage(this.code, this.ownName, this.englishName, this._card);

  final String code;

  /// The language's name in itself, so a reader finds it whatever the app is
  /// showing.
  final String ownName;
  final String englishName;
  final String _card;

  /// The picture on the language screen's card. Hinglish shares Hindi's, as
  /// in Kisan Bhai.
  String get cardImage => 'assets/images/languages/$_card.jpg';

  /// The Flutter locale of the app's own words (lib/l10n). Hinglish is Hindi
  /// written in Latin letters: its file is `app_hi_Latn.arb`.
  Locale get locale => this == hinglish
      ? const Locale.fromSubtags(languageCode: 'hi', scriptCode: 'Latn')
      : Locale(code);

  /// Before anyone chooses. Hindi: the language the people this is made for
  /// read, and what the house screens showed by default before 2026-12-16.
  static const AppLanguage fallback = hindi;

  /// Null for nothing saved or a code this version does not know.
  static AppLanguage? fromCode(String? code) {
    for (final AppLanguage language in values) {
      if (language.code == code) return language;
    }
    return null;
  }
}

/// The app's language and whether the user has picked it. Someone who has not
/// is shown the language screen before the mobile number.
class LanguageSetting {
  const LanguageSetting({required this.language, required this.chosen});

  final AppLanguage language;
  final bool chosen;
}

/// The language a device starts in. [saved] is the stored code (the app's own
/// key, or the house screens' `house_language_v1` from before 2026-12-16, whose
/// `hi`/`en` are the same codes). [signedInBefore] is true when the device is
/// already past the mobile number: someone who used an earlier version is not
/// sent to the language screen, and keeps the language they had (Hindi, unless
/// they chose English on the house screens).
LanguageSetting startingLanguage({
  required String? saved,
  required bool signedInBefore,
}) {
  final AppLanguage? language = AppLanguage.fromCode(saved);
  if (language != null) {
    return LanguageSetting(language: language, chosen: true);
  }
  return LanguageSetting(
    language: AppLanguage.fallback,
    chosen: signedInBefore,
  );
}
