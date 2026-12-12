import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../l10n/app_localizations.dart';
import '../../models/disturbance.dart';
import '../../services/app_services.dart';
import '../../services/irail_language.dart';
import '../../widgets/error_view.dart';
import '../../widgets/segmented_tile.dart';
import '../../widgets/staggered_entrance.dart';
import '../app_shell.dart';

/// Disruptions and planned works (Android: `TrafficFragment`; module
/// `TrafficScreen`): official-source banner, then a segmented list.
class TrafficScreen extends StatefulWidget {
  const TrafficScreen({super.key});

  /// Android: `TrafficFragment` "official" link.
  static Uri officialUri(IrailLanguage language) => Uri.parse(
    'https://www.belgiantrain.be/${language.code}'
    '/travel-info/current/ongoing-disturbances-and-works/ongoing-works',
  );

  @override
  State<TrafficScreen> createState() => _TrafficScreenState();
}

class _TrafficScreenState extends State<TrafficScreen> {
  List<Disturbance>? _items;
  Object? _error;
  bool _loading = true;
  bool _started = false;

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
    final cacheKey = 'cached_disturbances_${language.code}';
    final prefs = SharedPreferencesAsync();

    if (_items == null) {
      final raw = await prefs.getString(cacheKey);
      if (raw != null && raw.isNotEmpty && mounted) {
        try {
          final list = (jsonDecode(raw) as List)
              .whereType<Map>()
              .map((e) => Disturbance.fromJson(e.cast<String, dynamic>()))
              .toList();
          if (list.isNotEmpty) setState(() => _items = list);
        } catch (_) {}
      }
    }

    if (!mounted) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final items = await api.getDisturbances(language: language);
      await prefs.setString(
        cacheKey,
        jsonEncode([
          for (final d in items)
            {
              'title': d.title,
              'description': d.description,
              'link': d.link,
              if (d.timestamp != null)
                'timestamp': d.timestamp!.millisecondsSinceEpoch ~/ 1000,
              'type': d.type == DisturbanceType.works ? 'planned' : 'disturbance',
            },
        ]),
      );
      if (mounted) setState(() => _items = items);
    } catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _open(Uri uri) => AppScope.of(context).openUrl(uri);

  Future<void> _showDetail(Disturbance item) {
    final l10n = AppLocalizations.of(context);
    final link = item.link;
    return showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        icon: Icon(
          item.type == DisturbanceType.works
              ? Icons.construction
              : Icons.warning_amber_rounded,
        ),
        title: Text(item.title),
        content: SingleChildScrollView(child: Text(item.description)),
        actions: [
          if (link != null && link.isNotEmpty)
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                _open(Uri.parse(link));
              },
              child: Text(l10n.trafficOpenLink),
            ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(l10n.ok),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final items = _items;
    return Scaffold(
      appBar: AppBar(
        leading: AppDrawerButton.maybeOf(context),
        title: Text(l10n.navIssues),
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          children: [
            _OfficialBanner(
              onOpen: () => _open(
                TrafficScreen.officialUri(AppScope.languageOf(context)),
              ),
            ),
            const SizedBox(height: 12),
            if (_loading) const LinearProgressIndicator(),
            if (_error != null) ErrorCard(error: _error!, onRetry: _load),
            if (items != null && items.isEmpty)
              EmptyState(
                icon: Icons.check_circle_outline,
                message: l10n.issuesEmpty,
              ),
            if (items != null)
              for (var i = 0; i < items.length; i++)
                StaggeredEntrance(
                  index: i,
                  child: _DisturbanceTile(
                    item: items[i],
                    position: SegmentPosition.of(i, items.length),
                    onTap: () => _showDetail(items[i]),
                  ),
                ),
          ],
        ),
      ),
    );
  }
}

class _OfficialBanner extends StatelessWidget {
  const _OfficialBanner({required this.onOpen});

  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Card(
      color: scheme.secondaryContainer,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 8, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.trafficOfficialTitle,
              style: theme.textTheme.titleSmall?.copyWith(
                color: scheme.onSecondaryContainer,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              l10n.trafficOfficialMessage,
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSecondaryContainer,
              ),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: onOpen,
                icon: const Icon(Icons.open_in_new),
                label: Text(l10n.trafficOfficialButton),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DisturbanceTile extends StatelessWidget {
  const _DisturbanceTile({
    required this.item,
    required this.position,
    required this.onTap,
  });

  final Disturbance item;
  final SegmentPosition position;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final works = item.type == DisturbanceType.works;
    return SegmentedTile(
      position: position,
      onTap: onTap,
      child: ListTile(
        leading: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: works ? scheme.tertiaryContainer : scheme.errorContainer,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(
            works ? Icons.construction : Icons.warning_amber_rounded,
            color: works ? scheme.onTertiaryContainer : scheme.onErrorContainer,
          ),
        ),
        title: Text(item.title, maxLines: 2, overflow: TextOverflow.ellipsis),
        subtitle: Text(
          '${works ? l10n.trafficTypeWorks : l10n.trafficTypeDisruption} · ${item.description}',
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
      ),
    );
  }
}
