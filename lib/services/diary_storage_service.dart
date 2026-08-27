import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/diary_entry.dart';

class DiaryStorageService {
  const DiaryStorageService();

  static const storageKey = 'diary_entries';

  Future<SharedPreferences> _getPreferences() async {
    return SharedPreferences.getInstance();
  }

  Future<List<DiaryEntry>> loadEntries() async {
    final preferences = await _getPreferences();
    final encodedEntries = preferences.getString(storageKey);
    if (encodedEntries == null || encodedEntries.isEmpty) {
      return [];
    }

    try {
      final decodedEntries = jsonDecode(encodedEntries);
      if (decodedEntries is! List<dynamic>) {
        return [];
      }

      final entries = <DiaryEntry>[];
      for (final value in decodedEntries) {
        try {
          entries.add(
            DiaryEntry.fromJson(Map<String, dynamic>.from(value as Map)),
          );
        } on Object {
          // A damaged item should not hide the remaining diary entries.
        }
      }
      entries.sort((a, b) => b.date.compareTo(a.date));
      return entries;
    } on FormatException {
      return [];
    }
  }

  Future<DiaryEntry?> loadEntryForDate(DateTime date) async {
    final entries = await loadEntries();
    for (final entry in entries) {
      if (DiaryEntry.isOnSameDay(entry.date, date)) {
        return entry;
      }
    }
    return null;
  }

  Future<void> saveOrUpdate(DiaryEntry entry) async {
    final entries = await loadEntries();
    final existingIndex = entries.indexWhere(
      (savedEntry) => DiaryEntry.isOnSameDay(savedEntry.date, entry.date),
    );

    if (existingIndex == -1) {
      entries.add(entry);
    } else {
      entries[existingIndex] = entry;
    }
    entries.sort((a, b) => b.date.compareTo(a.date));

    final preferences = await _getPreferences();
    await preferences.setString(
      storageKey,
      jsonEncode(entries.map((savedEntry) => savedEntry.toJson()).toList()),
    );
  }
}
