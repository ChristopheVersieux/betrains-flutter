import 'package:flutter/material.dart';

import '../app.dart';
import '../l10n/app_localizations.dart';
import '../models/favorite_item.dart';
import '../screens/about/about_screen.dart';
import '../screens/chat/chat_screen.dart';
import '../screens/closest/closest_stations_screen.dart';
import '../screens/planner/planner_controller.dart';
import '../screens/starred/starred_screen.dart';
import '../services/app_services.dart';
import 'nested_frame.dart';
import 'web_planner_page.dart';
import 'web_theme.dart';
import 'web_traffic_page.dart';

/// Browser layout for wide windows: a slim top bar with the sections, the
/// planner across the whole width, the other sections (the same screens as
/// the mobile app) in a reading-width column.
class WebShell extends StatefulWidget {
  const WebShell({super.key, this.clock});

  /// Injectable clock (tests).
  final DateTime Function()? clock;

  static const planner = 0;
  static const traffic = 1;
  static const favorites = 2;
  static const closest = 3;
  static const chat = 4;
  static const about = 5;

  @override
  State<WebShell> createState() => _WebShellState();
}

class _WebShellState extends State<WebShell> {
  int _index = WebShell.planner;
  final _visited = <int>{WebShell.planner};
  PlannerController? _planner;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_planner == null) {
      final services = AppScope.of(context);
      _planner = PlannerController(
        api: services.api,
        preferences: services.plannerPreferences,
        clock: widget.clock,
      )..init();
    }
  }

  @override
  void dispose() {
    _planner?.dispose();
    super.dispose();
  }

  void _select(int i) => setState(() {
    _index = i;
    _visited.add(i);
  });

  void _openRoute(FavoriteItem route) {
    _select(WebShell.planner);
    _planner!.openRoute(route.routeFrom, route.routeTo);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = WebColors.of(context);
    final sections = [
      l10n.navPlanner,
      l10n.navTraffic,
      l10n.navFavorites,
      l10n.navClosest,
      l10n.navChat,
      l10n.navAbout,
    ];
    Widget page(int i) => switch (i) {
      WebShell.planner => WebPlannerPage(
        controller: _planner!,
        clock: widget.clock,
      ),
      WebShell.traffic => const WebTrafficPage(),
      WebShell.favorites => NestedFrame(
        maxWidth: 820,
        child: StarredScreen(onOpenRoute: _openRoute),
      ),
      WebShell.closest => const NestedFrame(
        maxWidth: 820,
        child: ClosestStationsScreen(),
      ),
      WebShell.chat => const NestedFrame(maxWidth: 820, child: ChatScreen()),
      _ => const NestedFrame(maxWidth: 820, child: AboutScreen()),
    };

    return Scaffold(
      backgroundColor: c.concourse,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _TopBar(sections: sections, selected: _index, onSelect: _select),
          Expanded(
            child: IndexedStack(
              index: _index,
              children: [
                for (var i = 0; i < sections.length; i++)
                  _visited.contains(i) ? page(i) : const SizedBox.shrink(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.sections,
    required this.selected,
    required this.onSelect,
  });

  final List<String> sections;
  final int selected;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final c = WebColors.of(context);
    return Container(
      height: 64,
      padding: const EdgeInsets.symmetric(horizontal: 32),
      decoration: BoxDecoration(
        color: c.platform,
        border: Border(bottom: BorderSide(color: c.rail)),
      ),
      child: Row(
        children: [
          const _Wordmark(),
          const SizedBox(width: 40),
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (var i = 0; i < sections.length; i++)
                    _NavItem(
                      key: ValueKey('webNav_$i'),
                      label: sections[i],
                      selected: i == selected,
                      onTap: () => onSelect(i),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 16),
          const _LanguagePill(),
        ],
      ),
    );
  }
}

/// "BeTrains" set in condensed bold, preceded by the three stripes of the
/// app icon.
class _Wordmark extends StatelessWidget {
  const _Wordmark();

  @override
  Widget build(BuildContext context) {
    final c = WebColors.of(context);
    Widget stripe(Color color) => Container(width: 5, height: 22, color: color);
    return Semantics(
      label: 'BeTrains',
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          stripe(c.ink),
          stripe(WebPalette.signal),
          stripe(WebPalette.delay),
          const SizedBox(width: 10),
          Text(
            'BeTrains',
            style: TextStyle(
              fontFamily: WebType.condensed,
              fontWeight: FontWeight.w700,
              fontSize: 26,
              height: 1,
              color: c.ink,
            ),
          ),
        ],
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = WebColors.of(context);
    return Semantics(
      selected: selected,
      button: true,
      child: InkWell(
        onTap: onTap,
        child: Container(
          height: 64,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: selected ? WebPalette.signal : Colors.transparent,
                width: 4,
              ),
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 16,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
              color: selected ? c.ink : c.steel,
            ),
          ),
        ),
      ),
    );
  }
}

class _LanguagePill extends StatelessWidget {
  const _LanguagePill();

  static const _langs = [
    ('fr', 'Français'),
    ('en', 'English'),
    ('nl', 'Nederlands'),
  ];

  @override
  Widget build(BuildContext context) {
    final c = WebColors.of(context);
    final active = Localizations.localeOf(context).languageCode;
    final setLocale = LocaleScope.maybeOf(context);
    final dark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: c.concourse,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: c.rail),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final (code, name) in _langs)
            Tooltip(
              message: name,
              child: Material(
                type: MaterialType.transparency,
                child: InkWell(
                  key: Key('webLang_$code'),
                  borderRadius: BorderRadius.circular(999),
                  onTap: active == code || setLocale == null
                      ? null
                      : () => setLocale(Locale(code)),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: active == code ? c.ink : Colors.transparent,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _MiniFlag(code: code),
                        const SizedBox(width: 5),
                        Text(
                          code.toUpperCase(),
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: active == code
                                ? FontWeight.w700
                                : FontWeight.w600,
                            color: active == code
                                ? (dark
                                      ? WebPalette.concourseDark
                                      : Colors.white)
                                : c.steel,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _MiniFlag extends StatelessWidget {
  const _MiniFlag({required this.code});

  final String code;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(2),
      child: CustomPaint(
        size: const Size(16, 11),
        painter: _FlagPainter(code),
      ),
    );
  }
}

class _FlagPainter extends CustomPainter {
  const _FlagPainter(this.code);

  final String code;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    switch (code) {
      case 'fr':
        canvas.drawRect(
          Rect.fromLTWH(0, 0, w / 3, h),
          Paint()..color = const Color(0xFF0055A4),
        );
        canvas.drawRect(
          Rect.fromLTWH(w / 3, 0, w / 3, h),
          Paint()..color = Colors.white,
        );
        canvas.drawRect(
          Rect.fromLTWH(2 * w / 3, 0, w / 3, h),
          Paint()..color = const Color(0xFFEF4135),
        );
      case 'nl':
        canvas.drawRect(
          Rect.fromLTWH(0, 0, w, h / 3),
          Paint()..color = const Color(0xFFAE1C28),
        );
        canvas.drawRect(
          Rect.fromLTWH(0, h / 3, w, h / 3),
          Paint()..color = Colors.white,
        );
        canvas.drawRect(
          Rect.fromLTWH(0, 2 * h / 3, w, h / 3),
          Paint()..color = const Color(0xFF21468B),
        );
      default:
        // UK flag for English.
        canvas.drawRect(
          Rect.fromLTWH(0, 0, w, h),
          Paint()..color = const Color(0xFF012169),
        );
        final whiteDiag = Paint()
          ..color = Colors.white
          ..strokeWidth = 2.2;
        final redDiag = Paint()
          ..color = const Color(0xFFC8102E)
          ..strokeWidth = 1.0;
        canvas.drawLine(Offset.zero, Offset(w, h), whiteDiag);
        canvas.drawLine(Offset(w, 0), Offset(0, h), whiteDiag);
        canvas.drawLine(Offset.zero, Offset(w, h), redDiag);
        canvas.drawLine(Offset(w, 0), Offset(0, h), redDiag);
        canvas.drawRect(
          Rect.fromLTWH(0, h * 0.36, w, h * 0.28),
          Paint()..color = Colors.white,
        );
        canvas.drawRect(
          Rect.fromLTWH(w * 0.4, 0, w * 0.2, h),
          Paint()..color = Colors.white,
        );
        canvas.drawRect(
          Rect.fromLTWH(0, h * 0.42, w, h * 0.16),
          Paint()..color = const Color(0xFFC8102E),
        );
        canvas.drawRect(
          Rect.fromLTWH(w * 0.44, 0, w * 0.12, h),
          Paint()..color = const Color(0xFFC8102E),
        );
    }
  }

  @override
  bool shouldRepaint(covariant _FlagPainter old) => old.code != code;
}
