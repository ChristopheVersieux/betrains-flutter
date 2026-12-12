import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../models/favorite_item.dart';
import '../screens/about/about_screen.dart';
import '../screens/chat/chat_screen.dart';
import '../screens/closest/closest_stations_screen.dart';
import '../screens/planner/planner_controller.dart';
import '../screens/starred/starred_screen.dart';
import '../screens/traffic/traffic_screen.dart';
import '../services/app_services.dart';
import 'nested_frame.dart';
import 'web_planner_page.dart';
import 'web_theme.dart';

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
      WebShell.traffic => const NestedFrame(
        maxWidth: 820,
        child: TrafficScreen(),
      ),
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
