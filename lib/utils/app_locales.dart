import 'package:flutter/foundation.dart' show describeIdentity;
import 'package:flutter/widgets.dart';

import '../l10n/app_localizations.dart';

/// The app's own words plus Flutter's Material, Cupertino and widgets words.
/// Flutter has those for every app language but Hinglish, which it would
/// read as Hindi and show in Devanagari; Hinglish gets the English ones
/// instead (Latin letters), as Kisan Bhai does.
final List<LocalizationsDelegate<Object?>> appLocalizationsDelegates =
    List<LocalizationsDelegate<Object?>>.unmodifiable(
  <LocalizationsDelegate<Object?>>[
    AppLocalizations.delegate,
    for (final LocalizationsDelegate<Object?> delegate
        in AppLocalizations.localizationsDelegates.skip(1))
      _HinglishAsEnglish<Object?>(delegate),
  ],
);

class _HinglishAsEnglish<T> extends LocalizationsDelegate<T> {
  const _HinglishAsEnglish(this._inner);

  final LocalizationsDelegate<T> _inner;

  static Locale _forFlutter(Locale locale) =>
      locale.languageCode == 'hi' && locale.scriptCode == 'Latn'
          ? const Locale('en')
          : locale;

  @override
  Type get type => _inner.type;

  @override
  bool isSupported(Locale locale) => _inner.isSupported(_forFlutter(locale));

  @override
  Future<T> load(Locale locale) => _inner.load(_forFlutter(locale));

  @override
  bool shouldReload(covariant LocalizationsDelegate<T> old) => false;

  @override
  String toString() => '_HinglishAsEnglish(${describeIdentity(_inner)})';
}
