import 'dart:convert';

import 'package:flutter/services.dart';

import '../models/station.dart';
import 'irail_language.dart';

/// Local station list, read from `assets/data/stations{fr,nl}.json`
/// (copied from the Android app's assets).
///
/// The Android picker shows `name` in French and Dutch and `standardname`
/// in English (`StationLocation.getStation()`); German uses the standard
/// name too.
class StationRepository {
  StationRepository({AssetBundle? bundle}) : _bundle = bundle ?? rootBundle;

  final AssetBundle _bundle;
  final Map<String, List<Station>> _cache = {};

  static String assetFor(IrailLanguage language) => language == IrailLanguage.nl
      ? 'assets/data/stationsnl.json'
      : 'assets/data/stationsfr.json';

  /// Stations sorted by their display name in [language].
  Future<List<Station>> load(IrailLanguage language) async {
    final key = language.code;
    final cached = _cache[key];
    if (cached != null) return cached;
    final raw = await _bundle.loadString(assetFor(language));
    final stations =
        Station.listFromResponse(
          (jsonDecode(raw) as Map).cast<String, dynamic>(),
        )..sort(
          (a, b) =>
              StationSearch.normalize(displayName(a, language))
                  .compareTo(StationSearch.normalize(displayName(b, language))),
        );
    return _cache[key] = List.unmodifiable(stations);
  }

  static String displayName(Station station, IrailLanguage language) =>
      switch (language) {
        IrailLanguage.fr || IrailLanguage.nl => station.name,
        IrailLanguage.en || IrailLanguage.de => station.standardName,
      };
}

/// Accent- and punctuation-insensitive station search.
abstract final class StationSearch {
  static const _accents = {
    'à': 'a',
    'á': 'a',
    'â': 'a',
    'ä': 'a',
    'ã': 'a',
    'å': 'a',
    'ç': 'c',
    'è': 'e',
    'é': 'e',
    'ê': 'e',
    'ë': 'e',
    'ì': 'i',
    'í': 'i',
    'î': 'i',
    'ï': 'i',
    'ñ': 'n',
    'ò': 'o',
    'ó': 'o',
    'ô': 'o',
    'ö': 'o',
    'õ': 'o',
    'ù': 'u',
    'ú': 'u',
    'û': 'u',
    'ü': 'u',
    'ý': 'y',
    'ÿ': 'y',
    'œ': 'oe',
    'æ': 'ae',
    'ß': 'ss',
  };

  /// "Gand-Saint-Pierre" → "gand saint pierre"; "Liège" → "liege".
  static String normalize(String input) {
    final buffer = StringBuffer();
    for (final ch in input.toLowerCase().split('')) {
      buffer.write(_accents[ch] ?? ch);
    }
    return buffer
        .toString()
        .replaceAll(RegExp(r"[-'’/().,·_]"), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  /// Filters and ranks [stations] for [query].
  ///
  /// Both the localised and the standard name are searched, so "Gent" finds
  /// "Gand-Saint-Pierre". Each word of the query must start a word of the
  /// name (or, failing that, appear inside it). Ranking: name starts with the
  /// query, then every word matches a word start, then substring matches;
  /// ties keep the input order (alphabetical).
  static List<Station> filter(
    List<Station> stations,
    String query, {
    required String Function(Station) nameOf,
  }) {
    final q = normalize(query);
    if (q.isEmpty) return stations;
    final tokens = q.split(' ');
    final ranked = <(int, int, Station)>[];
    for (var i = 0; i < stations.length; i++) {
      final s = stations[i];
      var best = -1;
      for (final candidate in {nameOf(s), s.name, s.standardName}) {
        final score = _score(normalize(candidate), q, tokens);
        if (score > best) best = score;
      }
      if (best >= 0) ranked.add((best, i, s));
    }
    ranked.sort(
      (a, b) => a.$1 != b.$1 ? b.$1.compareTo(a.$1) : a.$2.compareTo(b.$2),
    );
    return [for (final r in ranked) r.$3];
  }

  static int _score(String name, String q, List<String> tokens) {
    if (name == q) return 4;
    if (name.startsWith(q)) return 3;
    final words = name.split(' ');
    if (tokens.every((t) => words.any((w) => w.startsWith(t)))) return 2;
    if (tokens.every(name.contains)) return 1;
    return -1;
  }
}
