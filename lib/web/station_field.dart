import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../l10n/app_localizations.dart';
import '../models/favorite_item.dart';
import '../models/station.dart';
import '../services/app_services.dart';
import '../services/station_repository.dart';
import 'web_theme.dart';

/// Height shared by every box of the planner's search line.
const webFieldHeight = 72.0;

/// A box of the planner's search line: small caption above a large value,
/// the whole box clickable. Used for stations, date and time.
class WebFieldBox extends StatefulWidget {
  const WebFieldBox({
    super.key,
    required this.caption,
    required this.value,
    required this.onTap,
    this.semanticLabel,
    this.icon,
  });

  final String caption;
  final String value;
  final VoidCallback onTap;
  final String? semanticLabel;
  final IconData? icon;

  @override
  State<WebFieldBox> createState() => _WebFieldBoxState();
}

class _WebFieldBoxState extends State<WebFieldBox> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final c = WebColors.of(context);
    return Semantics(
      button: true,
      label: widget.semanticLabel ?? '${widget.caption}: ${widget.value}',
      excludeSemantics: true,
      child: MouseRegion(
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        child: Material(
          color: c.platform,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(6),
            side: BorderSide(
              color: _hover ? c.ink : c.rail,
              width: _hover ? 1.5 : 1,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: widget.onTap,
            child: SizedBox(
              height: webFieldHeight,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.caption,
                            maxLines: 1,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              color: c.steel,
                            ),
                          ),
                          const SizedBox(height: 2),
                          // Long names shrink rather than being cut.
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              widget.value,
                              maxLines: 1,
                              style: TextStyle(
                                fontFamily: WebType.condensed,
                                fontSize: 30,
                                fontWeight: FontWeight.w600,
                                height: 1.05,
                                color: c.ink,
                                fontFeatures: WebType.tabular,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (widget.icon != null) ...[
                      const SizedBox(width: 8),
                      Icon(widget.icon, size: 20, color: c.steel),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A station of the route; clicking opens [showWebStationPicker].
class StationField extends StatelessWidget {
  const StationField({
    super.key,
    required this.label,
    required this.value,
    required this.onSelected,
  });

  /// "De" / "Vers".
  final String label;
  final StationRef value;
  final ValueChanged<StationRef> onSelected;

  @override
  Widget build(BuildContext context) => WebFieldBox(
    caption: label,
    value: value.name.isEmpty ? '—' : value.name,
    onTap: () async {
      final ref = await showWebStationPicker(
        context,
        title: label,
        current: value,
      );
      if (ref != null) onSelected(ref);
    },
  );
}

/// Station search in a dialog: type to filter the local list (accents and
/// both languages ignored), ↑/↓ to move, Enter to choose, Esc to close.
/// Favourite stations come first while the search is empty.
Future<StationRef?> showWebStationPicker(
  BuildContext context, {
  required String title,
  StationRef? current,
}) => showDialog<StationRef>(
  context: context,
  builder: (_) => _StationPickerDialog(title: title, current: current),
);

class _Entry {
  const _Entry(this.ref, {this.secondary, this.favorite = false});
  final StationRef ref;
  final String? secondary;
  final bool favorite;
}

class _StationPickerDialog extends StatefulWidget {
  const _StationPickerDialog({required this.title, this.current});

  final String title;
  final StationRef? current;

  @override
  State<_StationPickerDialog> createState() => _StationPickerDialogState();
}

class _StationPickerDialogState extends State<_StationPickerDialog> {
  final _query = TextEditingController();
  final _scroll = ScrollController();
  List<Station>? _stations;
  int _highlight = 0;
  bool _loaded = false;

  static const _rowHeight = 52.0;
  static const _headerHeight = 36.0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_loaded) {
      _loaded = true;
      AppScope.of(context).stations
          .load(AppScope.languageOf(context))
          .then((list) {
            if (mounted) setState(() => _stations = list);
          });
    }
  }

  @override
  void dispose() {
    _query.dispose();
    _scroll.dispose();
    super.dispose();
  }

  String _name(Station s) =>
      StationRepository.displayName(s, AppScope.languageOf(context));

  List<_Entry> _favorites() {
    if (_query.text.trim().isNotEmpty) return const [];
    return [
      for (final f in AppScope.of(context).favorites.items)
        if (f.type == FavoriteType.station) _Entry(f.asStation, favorite: true),
    ];
  }

  List<_Entry> _results() {
    final stations = _stations;
    if (stations == null) return const [];
    return [
      for (final s in StationSearch.filter(
        stations,
        _query.text,
        nameOf: _name,
      ))
        _Entry(
          StationRef.fromStation(s, _name(s)),
          secondary: s.standardName == _name(s) ? null : s.standardName,
        ),
    ];
  }

  void _move(int delta, int count) {
    if (count == 0) return;
    setState(() => _highlight = (_highlight + delta).clamp(0, count - 1));
    // Keep the highlighted row in view (rows have a fixed height).
    final favCount = _favorites().length;
    final headers = favCount == 0 ? 0 : (_highlight < favCount ? 1 : 2);
    final top = _highlight * _rowHeight + headers * _headerHeight;
    final view = _scroll.position;
    if (top < view.pixels) {
      _scroll.jumpTo(top);
    } else if (top + _rowHeight > view.pixels + view.viewportDimension) {
      _scroll.jumpTo(top + _rowHeight - view.viewportDimension);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = WebColors.of(context);
    final size = MediaQuery.sizeOf(context);
    final favorites = _favorites();
    final results = _results();
    final all = [...favorites, ...results];
    if (_highlight >= all.length) _highlight = 0;

    Widget header(String text) => SizedBox(
      height: _headerHeight,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 14, 24, 0),
        child: Text(
          text.toUpperCase(),
          style: TextStyle(
            fontSize: 12,
            letterSpacing: 0.8,
            fontWeight: FontWeight.w600,
            color: c.steel,
          ),
        ),
      ),
    );

    Widget row(int index) {
      final e = all[index];
      final current = widget.current != null && e.ref.sameAs(widget.current!);
      return SizedBox(
        key: ValueKey('pick_${e.ref.id}_${e.favorite}'),
        height: _rowHeight,
        child: InkWell(
          onTap: () => Navigator.of(context).pop(e.ref),
          onHover: (h) {
            if (h) setState(() => _highlight = index);
          },
          child: Container(
            color: index == _highlight ? c.signalSoft : null,
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Row(
              children: [
                Icon(
                  e.favorite ? Icons.star_rounded : Icons.place_outlined,
                  size: 20,
                  color: e.favorite ? c.ink : c.steel,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    e.ref.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                if (e.secondary != null) ...[
                  const SizedBox(width: 12),
                  Text(
                    e.secondary!,
                    style: TextStyle(color: c.steel, fontSize: 14),
                  ),
                ],
                if (current) ...[
                  const SizedBox(width: 12),
                  Icon(Icons.check, size: 20, color: c.ink),
                ],
              ],
            ),
          ),
        ),
      );
    }

    final children = <Widget>[
      if (favorites.isNotEmpty) header(l10n.stationPickerTitleFavorite),
      for (var i = 0; i < favorites.length; i++) row(i),
      if (favorites.isNotEmpty) header(l10n.stationPickerTitleBelgium),
    ];

    Widget list;
    if (_stations == null) {
      list = const Center(child: CircularProgressIndicator());
    } else if (all.isEmpty) {
      list = Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Text(
            l10n.stationPickerEmpty(_query.text.trim()),
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 16, color: c.steel),
          ),
        ),
      );
    } else {
      list = CustomScrollView(
        controller: _scroll,
        slivers: [
          SliverList.list(children: children),
          SliverFixedExtentList.builder(
            itemExtent: _rowHeight,
            itemCount: results.length,
            itemBuilder: (_, i) => row(favorites.length + i),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 8)),
        ],
      );
    }

    return Dialog(
      backgroundColor: c.platform,
      surfaceTintColor: Colors.transparent,
      alignment: Alignment.topCenter,
      insetPadding: EdgeInsets.only(top: size.height > 760 ? 96 : 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      clipBehavior: Clip.antiAlias,
      child: SizedBox(
        width: 560,
        height: (size.height - 160).clamp(320.0, 620.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 18, 12, 0),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.title,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: c.steel,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: MaterialLocalizations.of(context)
                        .closeButtonTooltip,
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 12),
              child: CallbackShortcuts(
                bindings: {
                  const SingleActivator(LogicalKeyboardKey.arrowDown): () =>
                      _move(1, all.length),
                  const SingleActivator(LogicalKeyboardKey.arrowUp): () =>
                      _move(-1, all.length),
                },
                child: TextField(
                  key: const Key('webStationSearch'),
                  controller: _query,
                  autofocus: true,
                  textInputAction: TextInputAction.done,
                  style: TextStyle(
                    fontFamily: WebType.condensed,
                    fontSize: 34,
                    fontWeight: FontWeight.w600,
                    color: c.ink,
                  ),
                  cursorColor: c.ink,
                  decoration: InputDecoration(
                    filled: false,
                    isDense: true,
                    hintText: l10n.stationPickerSearch,
                    hintStyle: TextStyle(
                      fontFamily: WebType.condensed,
                      fontSize: 34,
                      fontWeight: FontWeight.w500,
                      color: c.rail,
                    ),
                    contentPadding: const EdgeInsets.symmetric(vertical: 10),
                    border: UnderlineInputBorder(
                      borderSide: BorderSide(color: c.rail, width: 2),
                    ),
                    enabledBorder: UnderlineInputBorder(
                      borderSide: BorderSide(color: c.rail, width: 2),
                    ),
                    focusedBorder: UnderlineInputBorder(
                      borderSide: BorderSide(color: c.signal, width: 3),
                    ),
                  ),
                  onChanged: (_) => setState(() {
                    _highlight = 0;
                    if (_scroll.hasClients) _scroll.jumpTo(0);
                  }),
                  onSubmitted: (_) {
                    if (all.isNotEmpty) {
                      Navigator.of(context).pop(all[_highlight].ref);
                    }
                  },
                ),
              ),
            ),
            Expanded(child: list),
          ],
        ),
      ),
    );
  }
}
