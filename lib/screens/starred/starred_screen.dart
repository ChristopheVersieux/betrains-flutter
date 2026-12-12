import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../models/favorite_item.dart';
import '../../services/app_services.dart';
import '../../utils/formatters.dart';
import '../../widgets/error_view.dart';
import '../../widgets/segmented_tile.dart';
import '../app_shell.dart';
import '../station_board/station_board_screen.dart';
import '../train_info/train_info_screen.dart';

/// Favourite stations, trains and trips (Android: `StarredFragment`; module
/// `StarredScreen`). A trip is handed to the planner through [onOpenRoute].
class StarredScreen extends StatefulWidget {
  const StarredScreen({super.key, this.onOpenRoute});

  final void Function(FavoriteItem route)? onOpenRoute;

  @override
  State<StarredScreen> createState() => _StarredScreenState();
}

class _StarredScreenState extends State<StarredScreen> {
  bool _loaded = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_loaded) {
      AppScope.of(context).favorites.loadAll().then((_) {
        if (mounted) setState(() => _loaded = true);
      });
    }
  }

  void _open(FavoriteItem item) {
    switch (item.type) {
      case FavoriteType.station:
        StationBoardScreen.open(
          context,
          stationId: item.secondary.isEmpty ? null : item.secondary,
          stationName: item.name,
        );
      case FavoriteType.train:
        TrainInfoScreen.open(context, vehicleId: item.name);
      case FavoriteType.route:
        widget.onOpenRoute?.call(item);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final favorites = AppScope.of(context).favorites;
    return Scaffold(
      appBar: AppBar(
        leading: AppDrawerButton.maybeOf(context),
        title: Text(l10n.navStarred),
      ),
      body: !_loaded
          ? const Center(child: CircularProgressIndicator())
          : ListenableBuilder(
              listenable: favorites,
              builder: (context, _) {
                final items = favorites.items;
                if (items.isEmpty) {
                  return Center(
                    child: SingleChildScrollView(
                      child: EmptyState(
                        icon: Icons.star_outline,
                        message: l10n.favoritesEmpty,
                      ),
                    ),
                  );
                }
                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                  itemCount: items.length,
                  itemBuilder: (context, i) => _FavoriteTile(
                    key: ValueKey(items[i].uniqueKey),
                    item: items[i],
                    position: SegmentPosition.of(i, items.length),
                    onTap: () => _open(items[i]),
                    onRemove: () => favorites.remove(items[i]),
                  ),
                );
              },
            ),
    );
  }
}

class _FavoriteTile extends StatelessWidget {
  const _FavoriteTile({
    super.key,
    required this.item,
    required this.position,
    required this.onTap,
    required this.onRemove,
  });

  final FavoriteItem item;
  final SegmentPosition position;
  final VoidCallback onTap;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final (icon, title, kind) = switch (item.type) {
      FavoriteType.station => (Icons.location_city, item.name, l10n.station),
      FavoriteType.train => (
        Icons.train,
        formatTrainName(item.name),
        l10n.train,
      ),
      FavoriteType.route => (
        Icons.route,
        '${item.name} → ${item.secondary}',
        l10n.trip,
      ),
    };
    return Dismissible(
      key: ValueKey('dismiss_${item.uniqueKey}'),
      direction: DismissDirection.endToStart,
      onDismissed: (_) => onRemove(),
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 24),
        decoration: BoxDecoration(
          color: scheme.errorContainer,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Icon(Icons.delete_outline, color: scheme.onErrorContainer),
      ),
      child: SegmentedTile(
        position: position,
        onTap: onTap,
        child: ListTile(
          leading: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: scheme.primaryContainer,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: scheme.onPrimaryContainer),
          ),
          title: Text(title),
          subtitle: Text(kind),
          trailing: IconButton(
            tooltip: l10n.remove,
            icon: const Icon(Icons.delete_outline),
            onPressed: onRemove,
          ),
        ),
      ),
    );
  }
}
