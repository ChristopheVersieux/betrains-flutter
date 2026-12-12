import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../models/favorite_item.dart';
import '../services/app_services.dart';
import 'about/about_screen.dart';
import 'chat/chat_screen.dart';
import 'closest/closest_stations_screen.dart';
import 'planner/planner_controller.dart';
import 'planner/planner_screen.dart';
import 'starred/starred_screen.dart';
import 'traffic/traffic_screen.dart';

/// Exposes [openDrawer] to top-level tab AppBars on compact screens.
class AppShellScope extends InheritedWidget {
  const AppShellScope({
    super.key,
    required this.openDrawer,
    required super.child,
  });

  final VoidCallback? openDrawer;

  static VoidCallback? maybeOpenDrawer(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<AppShellScope>()?.openDrawer;
  }

  @override
  bool updateShouldNotify(AppShellScope oldWidget) =>
      openDrawer != oldWidget.openDrawer;
}

class AppDrawerButton {
  static Widget? maybeOf(BuildContext context) {
    final open = AppShellScope.maybeOpenDrawer(context);
    if (open == null) return null;
    return IconButton(
      tooltip: MaterialLocalizations.of(context).openAppDrawerTooltip,
      icon: const Icon(Icons.menu),
      onPressed: open,
    );
  }
}

/// Main navigation: a hamburger [NavigationDrawer] on phones, a
/// [NavigationRail] from 600dp (Android: `WelcomeActivity`).
class AppShell extends StatefulWidget {
  const AppShell({super.key});

  static const plannerTab = 0;
  static const trafficTab = 1;
  static const chatTab = 2;
  static const starredTab = 3;
  static const closestTab = 4;
  static const aboutTab = 5;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  final _scaffoldKey = GlobalKey<ScaffoldState>();
  int _index = AppShell.plannerTab;
  PlannerController? _planner;

  /// Tabs are built the first time they are shown (no traffic request or
  /// location prompt before the user opens those tabs).
  final _visited = <int>{AppShell.plannerTab};

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_planner == null) {
      final services = AppScope.of(context);
      _planner = PlannerController(
        api: services.api,
        preferences: services.plannerPreferences,
      )..init();
    }
  }

  @override
  void dispose() {
    _planner?.dispose();
    super.dispose();
  }

  void _select(int index) {
    setState(() {
      _index = index;
      _visited.add(index);
    });
  }

  /// Favourites → planner (module `StarredScreen.onOpenRoute`).
  void _openRoute(FavoriteItem route) {
    _select(AppShell.plannerTab);
    _planner!.openRoute(route.routeFrom, route.routeTo);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final destinations = [
      (
        l10n.navPlanner,
        Icons.directions_railway_outlined,
        Icons.directions_railway,
      ),
      (l10n.navTraffic, Icons.warning_amber_outlined, Icons.warning_amber),
      ('Chat', Icons.chat_bubble_outline, Icons.chat_bubble),
      (l10n.navFavorites, Icons.star_outline, Icons.star),
      (l10n.navClosest, Icons.near_me_outlined, Icons.near_me),
      (l10n.navAbout, Icons.info_outline, Icons.info),
    ];
    Widget page(int i) => switch (i) {
      AppShell.plannerTab => PlannerScreen(controller: _planner!),
      AppShell.trafficTab => const TrafficScreen(),
      AppShell.chatTab => const ChatScreen(),
      AppShell.starredTab => StarredScreen(onOpenRoute: _openRoute),
      AppShell.closestTab => const ClosestStationsScreen(),
      _ => const AboutScreen(),
    };
    final body = IndexedStack(
      index: _index,
      children: [
        for (var i = 0; i < destinations.length; i++)
          _visited.contains(i) ? page(i) : const SizedBox.shrink(),
      ],
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 600) {
          return AppShellScope(
            openDrawer: () => _scaffoldKey.currentState?.openDrawer(),
            child: Scaffold(
              key: _scaffoldKey,
              drawer: NavigationDrawer(
                selectedIndex: _index,
                onDestinationSelected: (i) {
                  Navigator.of(context).pop();
                  _select(i);
                },
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 16, 12, 12),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(24),
                      child: SizedBox(
                        height: 140,
                        width: double.infinity,
                        child: Image.asset(
                          'assets/images/drawerlogo.png',
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => Container(
                            color: Theme.of(context).colorScheme.primaryContainer,
                            alignment: Alignment.centerLeft,
                            padding: const EdgeInsets.all(20),
                            child: Text(
                              'BeTrains',
                              style: Theme.of(context)
                                  .textTheme
                                  .headlineSmall
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  for (var i = 0; i < destinations.length; i++) ...[
                    if (i == AppShell.aboutTab)
                      const Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: 28,
                          vertical: 8,
                        ),
                        child: Divider(height: 1),
                      ),
                    NavigationDrawerDestination(
                      icon: Icon(destinations[i].$2),
                      selectedIcon: Icon(destinations[i].$3),
                      label: Text(destinations[i].$1),
                    ),
                  ],
                ],
              ),
              body: body,
            ),
          );
        }
        return AppShellScope(
          openDrawer: null,
          child: Scaffold(
            body: Row(
              children: [
                SafeArea(
                  child: NavigationRail(
                    selectedIndex: _index,
                    onDestinationSelected: _select,
                    labelType: NavigationRailLabelType.all,
                    groupAlignment: -0.85,
                    destinations: [
                      for (final d in destinations)
                        NavigationRailDestination(
                          icon: Icon(d.$2),
                          selectedIcon: Icon(d.$3),
                          label: Text(d.$1),
                        ),
                    ],
                  ),
                ),
                const VerticalDivider(width: 1),
                Expanded(child: body),
              ],
            ),
          ),
        );
      },
    );
  }
}
