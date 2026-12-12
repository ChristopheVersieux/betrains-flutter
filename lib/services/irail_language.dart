/// Language of iRail requests and of the station names
/// (Android: `R.string.url_lang`, overridden by the "prefnl" setting).
enum IrailLanguage {
  en,
  fr,
  nl,
  de;

  /// Maps an app locale to an iRail language; unknown → English.
  static IrailLanguage fromLanguageCode(String code) =>
      switch (code.toLowerCase()) {
        'fr' => IrailLanguage.fr,
        'nl' => IrailLanguage.nl,
        'de' => IrailLanguage.de,
        _ => IrailLanguage.en,
      };

  String get code => name;
}
