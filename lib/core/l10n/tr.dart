import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';

import 'ms.dart';

/// The languages the app is written in.
enum AppLanguage {
  en('English'),
  ms('Bahasa Melayu');

  /// The language's own name, which is never translated.
  final String label;
  const AppLanguage(this.label);
}

AppLanguage _language = AppLanguage.en;

AppLanguage get appLanguage => _language;

/// Switches the words and the dates. Screens that are already built need to be
/// rebuilt afterwards.
Future<void> setAppLanguage(AppLanguage language) async {
  await initializeDateFormatting();
  _language = language;
  Intl.defaultLocale = language.name;
}

/// [english] in the app's language. The English text is the key, so a text
/// with no translation yet still shows. `{name}` is filled from [values].
String tr(String english, [Map<String, Object> values = const {}]) {
  var text = _language == AppLanguage.ms ? ms[english] ?? english : english;
  for (final MapEntry(:key, :value) in values.entries) {
    text = text.replaceAll('{$key}', '$value');
  }
  return text;
}
