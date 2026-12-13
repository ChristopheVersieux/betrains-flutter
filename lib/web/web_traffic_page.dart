import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/app_localizations.dart';
import '../models/disturbance.dart';
import '../screens/traffic/traffic_screen.dart';
import '../services/app_services.dart';
import '../utils/formatters.dart';
import '../widgets/error_view.dart';
import 'web_theme.dart';

/// Traffic issues for wide windows: a filterable grid of cards, works and
/// disruptions told apart at a glance. Same data and cache as the mobile
/// [TrafficScreen].
class WebTrafficPage extends StatefulWidget {
  const WebTrafficPage({super.key});

  @override
  State<WebTrafficPage> createState() => _WebTrafficPageState();
}

class _WebTrafficPageState extends State<WebTrafficPage> {
  List<Disturbance>? _items;
  Object? _error;
  bool _loading = true;
  bool _started = false;

  /// null: everything.
  DisturbanceType? _filter;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) {
      _started = true;
      _load();
    }
  }

  Future<void> _load() async {
    final api = AppScope.of(context).api;
    final language = AppScope.languageOf(context);
    if (_items == null) {
      final cached = await readCachedDisturbances(language);
      if (cached != null && cached.isNotEmpty && mounted) {
        setState(() => _items = cached);
      }
    }
    if (!mounted) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final items = await fetchDisturbances(api, language);
      if (mounted) setState(() => _items = items);
    } catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _open(Uri uri) => AppScope.of(context).openUrl(uri);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = WebColors.of(context);
    final items = _items ?? const <Disturbance>[];
    final disruptions = items
        .where((d) => d.type == DisturbanceType.disruption)
        .length;
    final works = items.length - disruptions;
    // Disruptions first, then works; most recent first within each.
    final shown =
        items.where((d) => _filter == null || d.type == _filter).toList()
          ..sort((a, b) {
            final t = a.type.index.compareTo(b.type.index);
            if (t != 0) return t;
            final ta = a.timestamp, tb = b.timestamp;
            if (ta == null || tb == null) return 0;
            return tb.compareTo(ta);
          });

    return LayoutBuilder(
      builder: (context, constraints) {
        final gutter = constraints.maxWidth >= 1400 ? 56.0 : 32.0;
        final width = constraints.maxWidth - 2 * gutter;
        final columns = width >= 1180 ? 3 : (width >= 760 ? 2 : 1);
        return RefreshIndicator(
          onRefresh: _load,
          child: CustomScrollView(
            slivers: [
              SliverPadding(
                padding: EdgeInsets.fromLTRB(gutter, 28, gutter, 0),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Expanded(
                            child: Text(
                              l10n.navIssues,
                              style: Theme.of(context).textTheme.displayMedium,
                            ),
                          ),
                          IconButton(
                            key: const Key('webTrafficRefresh'),
                            tooltip: l10n.trafficRefresh,
                            onPressed: _loading ? null : _load,
                            icon: const Icon(Icons.refresh),
                          ),
                          const SizedBox(width: 4),
                          OutlinedButton.icon(
                            onPressed: () => _open(
                              TrafficScreen.officialUri(
                                AppScope.languageOf(context),
                              ),
                            ),
                            icon: const Icon(Icons.open_in_new, size: 18),
                            label: Text(l10n.trafficOfficialButton),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        l10n.trafficOfficialMessage,
                        style: TextStyle(fontSize: 15, color: c.steel),
                      ),
                      const SizedBox(height: 20),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _FilterChip(
                            key: const Key('webTrafficAll'),
                            label: l10n.trafficAll,
                            count: items.length,
                            selected: _filter == null,
                            onTap: () => setState(() => _filter = null),
                          ),
                          _FilterChip(
                            key: const Key('webTrafficDisruptions'),
                            label: l10n.trafficTypeDisruption,
                            count: disruptions,
                            icon: Icons.warning_amber_rounded,
                            accent: c.delay,
                            selected: _filter == DisturbanceType.disruption,
                            onTap: () => setState(
                              () => _filter = DisturbanceType.disruption,
                            ),
                          ),
                          _FilterChip(
                            key: const Key('webTrafficWorks'),
                            label: l10n.trafficTypeWorks,
                            count: works,
                            icon: Icons.construction,
                            accent: c.signal,
                            selected: _filter == DisturbanceType.works,
                            onTap: () =>
                                setState(() => _filter = DisturbanceType.works),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      if (_loading)
                        const Padding(
                          padding: EdgeInsets.only(bottom: 16),
                          child: LinearProgressIndicator(minHeight: 3),
                        ),
                      if (_error != null)
                        ErrorCard(error: _error!, onRetry: _load),
                      if (_items != null && shown.isEmpty)
                        EmptyState(
                          icon: Icons.check_circle_outline,
                          message: l10n.issuesEmpty,
                        ),
                    ],
                  ),
                ),
              ),
              SliverPadding(
                padding: EdgeInsets.fromLTRB(gutter, 0, gutter, 48),
                sliver: SliverToBoxAdapter(
                  child: _Grid(
                    columns: columns,
                    spacing: 16,
                    children: [
                      for (final d in shown)
                        _DisturbanceCard(
                          item: d,
                          onTap: () => showDisturbanceDetail(context, d, _open),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Rows of [columns] cards; the cards of a row share its height.
class _Grid extends StatelessWidget {
  const _Grid({
    required this.columns,
    required this.spacing,
    required this.children,
  });

  final int columns;
  final double spacing;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var i = 0; i < children.length; i += columns) {
      rows.add(
        Padding(
          padding: EdgeInsets.only(bottom: spacing),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var j = 0; j < columns; j++) ...[
                  if (j > 0) SizedBox(width: spacing),
                  Expanded(
                    child: i + j < children.length
                        ? children[i + j]
                        : const SizedBox.shrink(),
                  ),
                ],
              ],
            ),
          ),
        ),
      );
    }
    return Column(children: rows);
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    super.key,
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
    this.icon,
    this.accent,
  });

  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    final c = WebColors.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final fg = selected
        ? (dark ? WebPalette.concourseDark : Colors.white)
        : c.ink;
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? c.ink : c.platform,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(4),
          side: BorderSide(color: selected ? c.ink : c.rail),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(4),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 18, color: selected ? fg : accent),
                  const SizedBox(width: 8),
                ],
                Text(
                  label,
                  style: TextStyle(fontWeight: FontWeight.w600, color: fg),
                ),
                const SizedBox(width: 8),
                Text(
                  '$count',
                  style: TextStyle(
                    color: selected ? fg : c.steel,
                    fontFeatures: WebType.tabular,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DisturbanceCard extends StatefulWidget {
  const _DisturbanceCard({required this.item, required this.onTap});

  final Disturbance item;
  final VoidCallback onTap;

  @override
  State<_DisturbanceCard> createState() => _DisturbanceCardState();
}

class _DisturbanceCardState extends State<_DisturbanceCard> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = WebColors.of(context);
    final item = widget.item;
    final works = item.type == DisturbanceType.works;
    final accent = works ? c.signal : c.delay;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final when = item.timestamp == null
        ? null
        : '${DateFormat('d MMM', locale).format(toBrusselsTime(item.timestamp!))}'
              ' · ${formatClock(item.timestamp!)}';

    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: Material(
        color: c.platform,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(6),
          side: BorderSide(color: _hover ? c.ink : c.rail),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: widget.onTap,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Signage stripe: red for a disruption, yellow for works.
              Container(width: 6, color: accent),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            works
                                ? Icons.construction
                                : Icons.warning_amber_rounded,
                            size: 18,
                            color: works ? c.ink : c.delay,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            (works
                                    ? l10n.trafficTypeWorks
                                    : l10n.trafficTypeDisruption)
                                .toUpperCase(),
                            style: TextStyle(
                              fontSize: 12,
                              letterSpacing: 0.8,
                              fontWeight: FontWeight.w700,
                              color: works ? c.steel : c.delay,
                            ),
                          ),
                          const Spacer(),
                          if (when != null)
                            Text(
                              when,
                              style: TextStyle(
                                fontSize: 13,
                                color: c.steel,
                                fontFeatures: WebType.tabular,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        item.title,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: WebType.condensed,
                          fontSize: 24,
                          fontWeight: FontWeight.w600,
                          height: 1.15,
                          color: c.ink,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        item.description,
                        maxLines: 4,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14,
                          height: 1.4,
                          color: c.steel,
                        ),
                      ),
                      const Spacer(),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Text(
                            l10n.trafficReadMore,
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: c.ink,
                              decoration: _hover
                                  ? TextDecoration.underline
                                  : null,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Icon(Icons.arrow_forward, size: 16, color: c.ink),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
