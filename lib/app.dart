import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'l10n/app_localizations.dart';
import 'screens/app_shell.dart';
import 'services/app_services.dart';
import 'theme/app_theme.dart';
import 'web/web_shell.dart';
import 'web/web_theme.dart';

/// Exposes the current locale setter so UI controls (e.g. web top bar) can
/// switch language live and persist it.
class LocaleScope extends InheritedWidget {
  const LocaleScope({
    super.key,
    required this.setLocale,
    required super.child,
  });

  final ValueChanged<Locale> setLocale;

  static ValueChanged<Locale>? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<LocaleScope>()?.setLocale;

  @override
  bool updateShouldNotify(LocaleScope oldWidget) =>
      setLocale != oldWidget.setLocale;
}

class BeTrainsApp extends StatefulWidget {
  const BeTrainsApp({
    super.key,
    required this.services,
    this.locale,
    bool? web,
  }) : web = web ?? kIsWeb;

  /// Browser build: web theme, and the [WebShell] layout on wide windows.
  final bool web;

  /// Below this width the browser gets the mobile layout.
  static const webLayoutMinWidth = 1024.0;

  final AppServices services;

  /// Forces a locale (tests); null follows the saved choice or device.
  final Locale? locale;

  @override
  State<BeTrainsApp> createState() => _BeTrainsAppState();
}

class _BeTrainsAppState extends State<BeTrainsApp> {
  static const _prefKey = 'app_locale';
  Locale? _locale;

  @override
  void initState() {
    super.initState();
    _locale = widget.locale;
    if (_locale == null) {
      _loadSavedLocale();
    }
  }

  @override
  void didUpdateWidget(covariant BeTrainsApp oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.locale != oldWidget.locale) {
      _locale = widget.locale;
    }
  }

  Future<void> _loadSavedLocale() async {
    try {
      final code = await SharedPreferencesAsync().getString(_prefKey);
      if (!mounted || code == null) return;
      if (const ['fr', 'en', 'nl'].contains(code)) {
        setState(() => _locale = Locale(code));
      }
    } catch (_) {}
  }

  void _setLocale(Locale locale) {
    setState(() => _locale = locale);
    SharedPreferencesAsync().setString(_prefKey, locale.languageCode);
  }

  @override
  Widget build(BuildContext context) {
    return AppScope(
      services: widget.services,
      child: LocaleScope(
        setLocale: _setLocale,
        child: MaterialApp(
          onGenerateTitle: (context) => AppLocalizations.of(context).appName,
          debugShowCheckedModeBanner: false,
          theme: widget.web ? WebTheme.light() : AppTheme.light(),
          darkTheme: widget.web ? WebTheme.dark() : AppTheme.dark(),
          themeMode: ThemeMode.system,
          locale: _locale,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: widget.web
              ? LayoutBuilder(
                  builder: (context, constraints) =>
                      constraints.maxWidth >= BeTrainsApp.webLayoutMinWidth
                          ? const WebShell()
                          : const AppShell(),
                )
              : const AppShell(),
        ),
      ),
    );
  }
}
