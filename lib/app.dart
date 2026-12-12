import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'l10n/app_localizations.dart';
import 'screens/app_shell.dart';
import 'services/app_services.dart';
import 'theme/app_theme.dart';
import 'web/web_shell.dart';
import 'web/web_theme.dart';

class BeTrainsApp extends StatelessWidget {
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

  /// Forces a locale (tests); null follows the device.
  final Locale? locale;

  @override
  Widget build(BuildContext context) {
    return AppScope(
      services: services,
      child: MaterialApp(
        onGenerateTitle: (context) => AppLocalizations.of(context).appName,
        debugShowCheckedModeBanner: false,
        theme: web ? WebTheme.light() : AppTheme.light(),
        darkTheme: web ? WebTheme.dark() : AppTheme.dark(),
        themeMode: ThemeMode.system,
        locale: locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: web
            ? LayoutBuilder(
                builder: (context, constraints) =>
                    constraints.maxWidth >= webLayoutMinWidth
                        ? const WebShell()
                        : const AppShell(),
              )
            : const AppShell(),
      ),
    );
  }
}
