import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/saved_match.dart';

class MatchHistoryRepository {
  MatchHistoryRepository({SharedPreferencesAsync? preferences})
    : _preferences = preferences ?? SharedPreferencesAsync();

  static const _storageKey = 'prancheta_match_history_v1';
  final SharedPreferencesAsync _preferences;

  Future<List<SavedMatch>> loadAll() async {
    final encoded = await _preferences.getString(_storageKey);
    if (encoded == null || encoded.isEmpty) return [];
    try {
      final items = jsonDecode(encoded) as List<dynamic>;
      final matches = items
          .map((item) => SavedMatch.fromJson(item as Map<String, dynamic>))
          .toList();
      matches.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return matches;
    } on FormatException {
      return [];
    } on TypeError {
      return [];
    }
  }

  Future<void> save(SavedMatch match) async {
    final matches = await loadAll();
    final index = matches.indexWhere((item) => item.id == match.id);
    if (index == -1) {
      matches.insert(0, match);
    } else {
      matches[index] = match;
    }
    await _write(matches);
  }

  Future<void> delete(String id) async {
    final matches = await loadAll();
    matches.removeWhere((item) => item.id == id);
    await _write(matches);
  }

  Future<void> _write(List<SavedMatch> matches) => _preferences.setString(
    _storageKey,
    jsonEncode(matches.map((match) => match.toJson()).toList()),
  );
}
