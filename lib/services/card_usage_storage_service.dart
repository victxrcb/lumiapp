import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class CardUsageStorageService {
  static const storageKey = 'card_usage_counts_v1';

  Future<void> _pendingOperations = Future<void>.value();
  Map<String, int>? _cachedCounts;

  Future<SharedPreferences> _getPreferences() {
    return SharedPreferences.getInstance();
  }

  Future<void> increment(String cardId) {
    final normalizedCardId = cardId.trim();
    if (normalizedCardId.isEmpty) {
      return Future<void>.error(
        ArgumentError.value(
          cardId,
          'cardId',
          'O identificador não pode ser vazio.',
        ),
      );
    }

    final operation = _pendingOperations.then(
      (_) => _incrementNow(normalizedCardId),
    );

    // Keep the queue usable after a failed operation while still returning the
    // original failure to the caller through `operation`.
    _pendingOperations = operation.then<void>(
      (_) {},
      onError: (Object _, StackTrace _) {},
    );

    return operation;
  }

  Future<Map<String, int>> loadCounts() async {
    await _pendingOperations;
    final counts = await _loadCountsFromCacheOrStorage();
    return Map<String, int>.unmodifiable(counts);
  }

  Future<void> _incrementNow(String cardId) async {
    final currentCounts = await _loadCountsFromCacheOrStorage();
    final updatedCounts = Map<String, int>.of(currentCounts);
    updatedCounts[cardId] = (updatedCounts[cardId] ?? 0) + 1;

    final preferences = await _getPreferences();
    final wasSaved = await preferences.setString(
      storageKey,
      jsonEncode(updatedCounts),
    );
    if (!wasSaved) {
      throw StateError('Não foi possível salvar as contagens dos cards.');
    }

    // The cache changes only after SharedPreferences confirms the write.
    _cachedCounts = updatedCounts;
  }

  Future<Map<String, int>> _loadCountsFromCacheOrStorage() async {
    final cachedCounts = _cachedCounts;
    if (cachedCounts != null) {
      return cachedCounts;
    }

    final preferences = await _getPreferences();
    final counts = _decodeCounts(preferences.getString(storageKey));
    _cachedCounts = counts;
    return counts;
  }

  Map<String, int> _decodeCounts(String? encodedCounts) {
    if (encodedCounts == null || encodedCounts.isEmpty) {
      return <String, int>{};
    }

    try {
      final decodedCounts = jsonDecode(encodedCounts);
      if (decodedCounts is! Map) {
        return <String, int>{};
      }

      final validCounts = <String, int>{};
      for (final entry in decodedCounts.entries) {
        final cardId = entry.key;
        final count = entry.value;
        if (cardId is String &&
            cardId.trim().isNotEmpty &&
            count is int &&
            count >= 0) {
          validCounts[cardId] = count;
        }
      }
      return validCounts;
    } on Object {
      return <String, int>{};
    }
  }
}
