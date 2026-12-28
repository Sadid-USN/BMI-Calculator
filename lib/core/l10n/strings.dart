import 'package:material_ui/material_ui.dart';

import 'translations.dart';

const languages = {
  'en': 'English',
  'zh': '中文',
  'hi': 'हिन्दी',
  'es': 'Español',
  'ar': 'العربية',
  'fr': 'Français',
  'bn': 'বাংলা',
  'pt': 'Português',
  'id': 'Bahasa Indonesia',
  'ur': 'اردو',
  'ru': 'Русский',
};
final appLocales = languages.keys
    .map((code) => Locale(code))
    .toList(growable: false);
const appDelegates = GlobalMaterialLocalizations.delegates;

Locale resolveLanguage(List<Locale>? preferred, Iterable<Locale> supported) {
  for (final locale in preferred ?? const <Locale>[]) {
    for (final choice in supported) {
      if (choice.languageCode == locale.languageCode) return choice;
    }
  }
  return const Locale('en');
}

extension LocalText on BuildContext {
  String tr(String key, [List<Object?> args = const []]) {
    final language = Localizations.localeOf(this).languageCode;
    return translate(language, key, args);
  }

  String? errorText(String? key) => key == null ? null : tr(key);
}

String translate(String language, String key, [List<Object?> args = const []]) {
  final template = translations[language]?[key] ?? key;
  if (args.isEmpty) return template;
  return template.replaceAllMapped(
    RegExp(r'\{(\d+)\}'),
    (m) => args[int.parse(m[1]!)].toString(),
  );
}
