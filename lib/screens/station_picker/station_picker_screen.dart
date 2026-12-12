import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../models/favorite_item.dart';
import '../../models/station.dart';
import '../../services/app_services.dart';
import '../../services/irail_language.dart';
import '../../services/station_repository.dart';
import '../../widgets/segmented_tile.dart';

/// Station search over the local list (Android: `StationPickerActivity`,
/// "Belgium" tab). Pops with the chosen [StationRef].
class StationPickerScreen extends StatefulWidget {
  const StationPickerScreen({
    super.key,
    required this.repository,
    required this.language,
    required this.title,
  });

  final StationRepository repository;
  final IrailLanguage language;

  /// "From" / "To".
  final String title;

  /// Opens the picker and returns the selected station, or null.
  static Future<StationRef?> open(
    BuildContext context, {
    required StationRepository repository,
    required IrailLanguage language,
    required String title,
  }) => Navigator.of(context).push<StationRef>(
    MaterialPageRoute(
      builder: (_) => StationPickerScreen(
        repository: repository,
        language: language,
        title: title,
      ),
    ),
  );

  @override
  State<StationPickerScreen> createState() => _StationPickerScreenState();
}

class _StationPickerScreenState extends State<StationPickerScreen> {
  final _queryController = TextEditingController();
  late final Future<List<Station>> _stations = widget.repository.load(
    widget.language,
  );
  String _query = '';

  @override
  void dispose() {
    _queryController.dispose();
    super.dispose();
  }

  String _nameOf(Station s) =>
      StationRepository.displayName(s, widget.language);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: TextField(
              key: const Key('stationSearchField'),
              controller: _queryController,
              autofocus: true,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: l10n.stationPickerSearch,
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _query.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.close),
                        tooltip: l10n.cancel,
                        onPressed: () {
                          _queryController.clear();
                          setState(() => _query = '');
                        },
                      ),
              ),
              onChanged: (v) => setState(() => _query = v),
              onSubmitted: (_) async {
                final list = StationSearch.filter(
                  await _stations,
                  _query,
                  nameOf: _nameOf,
                );
                if (list.isNotEmpty && context.mounted) _select(list.first);
              },
            ),
          ),
          Expanded(
            child: FutureBuilder<List<Station>>(
              future: _stations,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(child: Text(l10n.genericError));
                }
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final results = StationSearch.filter(
                  snapshot.data!,
                  _query,
                  nameOf: _nameOf,
                );
                if (results.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: Text(
                        l10n.stationPickerEmpty(_query.trim()),
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyLarge,
                      ),
                    ),
                  );
                }
                final favorites = AppScope.of(context).favorites;
                return ListenableBuilder(
                  listenable: favorites,
                  builder: (context, _) {
                    final favStations = _query.trim().isEmpty
                        ? favorites.items
                              .where((f) => f.type == FavoriteType.station)
                              .toList()
                        : const <FavoriteItem>[];
                    return ListView(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                      children: [
                        if (favStations.isNotEmpty) ...[
                          _SectionHeader(l10n.stationPickerTitleFavorite),
                          for (var i = 0; i < favStations.length; i++)
                            SegmentedTile(
                              position: SegmentPosition.of(
                                i,
                                favStations.length,
                              ),
                              onTap: () =>
                                  Navigator.of(context)
                                      .pop(favStations[i].asStation),
                              child: ListTile(
                                leading: Icon(
                                  Icons.star,
                                  color: theme.colorScheme.primary,
                                ),
                                title: Text(favStations[i].name),
                              ),
                            ),
                          _SectionHeader(l10n.stationPickerTitleBelgium),
                        ],
                        for (var i = 0; i < results.length; i++)
                          _stationTile(
                            context,
                            results[i],
                            SegmentPosition.of(i, results.length),
                          ),
                      ],
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _stationTile(
    BuildContext context,
    Station station,
    SegmentPosition position,
  ) {
    final theme = Theme.of(context);
    final name = _nameOf(station);
    final other = name == station.standardName ? null : station.standardName;
    return SegmentedTile(
      key: ValueKey(station.id),
      position: position,
      onTap: () => _select(station),
      child: ListTile(
        leading: Icon(Icons.place_outlined, color: theme.colorScheme.primary),
        title: Text(name),
        subtitle: other == null ? null : Text(other),
        // Android: long press in the station list adds a favourite.
        onLongPress: () => _addFavorite(station),
        onTap: () => _select(station),
      ),
    );
  }

  Future<void> _addFavorite(Station station) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    await AppScope.of(context).favorites.add(
      FavoriteItem.station(StationRef.fromStation(station, _nameOf(station))),
    );
    messenger.showSnackBar(SnackBar(content: Text(l10n.favoriteAdded)));
  }

  void _select(Station station) {
    Navigator.of(context)
        .pop(StationRef.fromStation(station, _nameOf(station)));
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(8, 12, 8, 8),
    child: Text(
      text,
      style: Theme.of(context).textTheme.labelLarge
          ?.copyWith(color: Theme.of(context).colorScheme.primary),
    ),
  );
}
