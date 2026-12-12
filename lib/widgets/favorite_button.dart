import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../models/favorite_item.dart';
import '../services/app_services.dart';

/// Star toggle for a station, a train or a trip
/// (Android: "Add to favorites" action of the planner / station / train views).
class FavoriteButton extends StatefulWidget {
  const FavoriteButton({super.key, required this.item});

  final FavoriteItem item;

  @override
  State<FavoriteButton> createState() => _FavoriteButtonState();
}

class _FavoriteButtonState extends State<FavoriteButton> {
  @override
  Widget build(BuildContext context) {
    final favorites = AppScope.of(context).favorites;
    final l10n = AppLocalizations.of(context);
    return ListenableBuilder(
      listenable: favorites,
      builder: (context, _) => FutureBuilder<bool>(
        future: favorites.contains(widget.item),
        builder: (context, snapshot) {
          final isFavorite = snapshot.data ?? false;
          return IconButton(
            key: const Key('favoriteButton'),
            tooltip: isFavorite
                ? l10n.removeFromFavorites
                : l10n.actionAddToFavorites,
            isSelected: isFavorite,
            icon: const Icon(Icons.star_outline),
            selectedIcon: const Icon(Icons.star),
            onPressed: () async {
              final messenger = ScaffoldMessenger.maybeOf(context);
              final added = await favorites.toggle(widget.item);
              messenger
                ?..hideCurrentSnackBar()
                ..showSnackBar(
                  SnackBar(
                    content: Text(
                      added ? l10n.favoriteAdded : l10n.favoriteRemoved,
                    ),
                  ),
                );
            },
          );
        },
      ),
    );
  }
}
