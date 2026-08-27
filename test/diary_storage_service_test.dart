import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:lumi/models/diary_entry.dart';
import 'package:lumi/services/diary_storage_service.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('salvar novamente no mesmo dia atualiza sem duplicar', () async {
    const storage = DiaryStorageService();
    final morning = DateTime(2026, 8, 20, 9);
    final afternoon = DateTime(2026, 8, 20, 16, 30);

    await storage.saveOrUpdate(
      DiaryEntry(
        id: DiaryEntry.idForDate(morning),
        date: morning,
        mood: Mood.happy,
        note: 'Brinquei bastante hoje.',
      ),
    );
    await storage.saveOrUpdate(
      DiaryEntry(
        id: DiaryEntry.idForDate(afternoon),
        date: afternoon,
        mood: Mood.neutral,
        note: 'Fiquei cansado depois.',
      ),
    );

    final entries = await storage.loadEntries();

    expect(entries, hasLength(1));
    expect(entries.single.mood, Mood.neutral);
    expect(entries.single.note, 'Fiquei cansado depois.');
    expect(entries.single.date, afternoon);
  });
}
