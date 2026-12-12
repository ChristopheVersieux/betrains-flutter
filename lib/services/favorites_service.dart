import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/favorite_item.dart';

/// Favourite stations, trains and trips, stored as JSON in shared
/// preferences. Notifies listeners on every change so the star buttons and
/// the Favourites tab stay in sync.
class FavoritesService extends ChangeNotifier {
  FavoritesService([SharedPreferencesAsync? prefs])
    : _prefs = prefs ?? SharedPreferencesAsync();

  static const storageKey = 'betrains_favorites_v1';

  final SharedPreferencesAsync _prefs;
  List<FavoriteItem>? _items;

  /// Last loaded list (empty before the first [loadAll]).
  List<FavoriteItem> get items => _items ?? const [];

  Future<List<FavoriteItem>> loadAll() async {
    final raw = await _prefs.getString(storageKey);
    var items = <FavoriteItem>[];
    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is List) {
          items = decoded
              .whereType<Map>()
              .map((e) => FavoriteItem.fromJson(e.cast<String, dynamic>()))
              .toList();
        }
      } on FormatException {
        items = [];
      }
    }
    _items = items;
    return List.unmodifiable(items);
  }

  Future<bool> contains(FavoriteItem item) async =>
      (_items ?? await loadAll()).contains(item);

  /// Adds [item] unless it is already there.
  Future<void> add(FavoriteItem item) async {
    final list = List<FavoriteItem>.of(await loadAll());
    if (list.contains(item)) return;
    list.add(item);
    await _save(list);
  }

  Future<void> remove(FavoriteItem item) async {
    final list = List<FavoriteItem>.of(await loadAll())..remove(item);
    await _save(list);
  }

  /// Adds or removes [item]; returns true when it is now a favourite.
  Future<bool> toggle(FavoriteItem item) async {
    if (await contains(item)) {
      await remove(item);
      return false;
    }
    await add(item);
    return true;
  }

  Future<void> _save(List<FavoriteItem> items) async {
    await _prefs.setString(
      storageKey,
      jsonEncode(items.map((e) => e.toJson()).toList()),
    );
    _items = items;
    notifyListeners();
  }
}
