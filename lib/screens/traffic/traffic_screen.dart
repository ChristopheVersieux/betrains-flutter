import 'dart:convert';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../l10n/app_localizations.dart';
import '../../models/disturbance.dart';
import '../../services/app_services.dart';
import '../../services/irail_api_service.dart';
import '../../services/irail_language.dart';
import '../../widgets/error_view.dart';
import '../../widgets/segmented_tile.dart';
import '../../widgets/staggered_entrance.dart';
import '../app_shell.dart';

String _cacheKey(IrailLanguage language) =>
    'cached_disturbances_${language.code}';

/// Last list fetched for [language], if any (shared by mobile and web).
Future<List<Disturbance>?> readCachedDisturbances(
  IrailLanguage language,
) async {
  final raw = await SharedPreferencesAsync().getString(_cacheKey(language));
  if (raw == null || raw.isEmpty) return null;
  try {
    return (jsonDecode(raw) as List)
        .whereType<Map>()
        .map((e) => Disturbance.fromJson(e.cast<String, dynamic>()))
        .toList();
  } catch (_) {
    return null;
  }
}

/// Fetches the current list and keeps a copy for the next start.
Future<List<Disturbance>> fetchDisturbances(
  IrailApiService api,
  IrailLanguage language,
) async {
  final items = await api.getDisturbances(language: language);
  await SharedPreferencesAsync().setString(
    _cacheKey(language),
    jsonEncode([
      for (final d in items)
        {
          'title': d.title,
          'description': d.description,
          'link': d.link,
          if (d.timestamp != null)
            'timestamp': d.timestamp!.millisecondsSinceEpoch ~/ 1000,
          'type': d.type == DisturbanceType.works ? 'planned' : 'disturbance',
          if (d.links.isNotEmpty)
            'descriptionLinks': {
              'descriptionLink': [
                for (final l in d.links) {'text': l.text, 'link': l.url},
              ],
            },
        },
    ]),
  );
  return items;
}

/// Full text of a traffic issue, with its link.
Future<void> showDisturbanceDetail(
  BuildContext context,
  Disturbance item,
  void Function(Uri) open,
) {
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
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: SingleChildScrollView(
          child: _LinkedDescription(
            text: item.description,
            links: item.links,
            onOpen: open,
          ),
        ),
      ),
      actions: [
        if (link != null && link.isNotEmpty)
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              open(Uri.parse(link));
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

class _LinkedDescription extends StatefulWidget {
  const _LinkedDescription({
    required this.text,
    required this.links,
    required this.onOpen,
  });

  final String text;
  final List<DisturbanceLink> links;
  final void Function(Uri) onOpen;

  @override
  State<_LinkedDescription> createState() => _LinkedDescriptionState();
}

class _LinkedDescriptionState extends State<_LinkedDescription> {
  final _recognizers = <TapGestureRecognizer>[];

  @override
  void dispose() {
    for (final r in _recognizers) {
      r.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    for (final r in _recognizers) {
      r.dispose();
    }
    _recognizers.clear();

    final text = widget.text;
    if (widget.links.isEmpty) {
      return Text(text);
    }

    final scheme = Theme.of(context).colorScheme;
    final linkStyle = TextStyle(
      color: scheme.primary,
      decoration: TextDecoration.underline,
      decorationColor: scheme.primary,
      fontWeight: FontWeight.w600,
    );

    // Match each link's text in order of appearance inside description.
    final matches = <(int start, int end, DisturbanceLink link)>[];
    var searchFrom = 0;
    for (final link in widget.links) {
      final idx = text.indexOf(link.text, searchFrom);
      if (idx >= 0) {
        matches.add((idx, idx + link.text.length, link));
        searchFrom = idx + link.text.length;
      }
    }

    if (matches.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(text),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final l in widget.links)
                ActionChip(
                  avatar: const Icon(Icons.open_in_new, size: 16),
                  label: Text(l.text),
                  onPressed: () {
                    final uri = Uri.tryParse(l.url);
                    if (uri != null) widget.onOpen(uri);
                  },
                ),
            ],
          ),
        ],
      );
    }

    final spans = <InlineSpan>[];
    var cursor = 0;
    for (final (start, end, link) in matches) {
      if (start > cursor) {
        spans.add(TextSpan(text: text.substring(cursor, start)));
      }
      final recognizer = TapGestureRecognizer()
        ..onTap = () {
          final uri = Uri.tryParse(link.url);
          if (uri != null) widget.onOpen(uri);
        };
      _recognizers.add(recognizer);
      spans.add(
        TextSpan(text: link.text, style: linkStyle, recognizer: recognizer),
      );
      cursor = end;
    }
    if (cursor < text.length) {
      spans.add(TextSpan(text: text.substring(cursor)));
    }

    return Text.rich(TextSpan(children: spans));
  }
}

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

  Future<void> _showDetail(Disturbance item) =>
      showDisturbanceDetail(context, item, _open);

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
