import 'package:flutter/material.dart';

import 'strings_ar.dart';
import 'strings_en.dart';
import 'strings_fr.dart';

/// Lightweight localisation: keys are plain strings so that error codes
/// coming from validators / repositories can be translated directly.
/// Supports `{name}` placeholders. Falls back to English, then to the key.
class AppLocalizations {
  AppLocalizations(this.locale);

  final Locale locale;

  static const supportedLocales = [Locale('en'), Locale('fr'), Locale('ar')];
  static const delegate = _Delegate();

  static const _tables = {'en': stringsEn, 'fr': stringsFr, 'ar': stringsAr};

  static AppLocalizations of(BuildContext context) =>
      Localizations.of<AppLocalizations>(context, AppLocalizations) ?? AppLocalizations(const Locale('en'));

  String t(String key, [Map<String, Object?> args = const {}]) {
    // Error codes may carry a value: "errorInvalidCredentials:3".
    var k = key;
    final extra = <String, Object?>{...args};
    final colon = key.indexOf(':');
    if (colon > 0) {
      k = key.substring(0, colon);
      extra['n'] = key.substring(colon + 1);
    }
    var s = _tables[locale.languageCode]?[k] ?? stringsEn[k] ?? k;
    extra.forEach((name, value) => s = s.replaceAll('{$name}', '$value'));
    return s;
  }
}

class _Delegate extends LocalizationsDelegate<AppLocalizations> {
  const _Delegate();

  @override
  bool isSupported(Locale locale) => ['en', 'fr', 'ar'].contains(locale.languageCode);

  @override
  Future<AppLocalizations> load(Locale locale) async => AppLocalizations(locale);

  @override
  bool shouldReload(_Delegate old) => false;
}

extension LocalizationX on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);
  String tr(String key, [Map<String, Object?> args = const {}]) => l10n.t(key, args);
  String get langCode => l10n.locale.languageCode;
}
