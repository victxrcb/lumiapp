import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:lumi/services/card_usage_storage_service.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('inicia sem contagens salvas', () async {
    final storage = CardUsageStorageService();

    expect(await storage.loadCounts(), isEmpty);
  });

  test(
    'mantém contagens independentes e persiste em uma nova instância',
    () async {
      final storage = CardUsageStorageService();

      await storage.increment('happy');
      await storage.increment('happy');
      await storage.increment('hungry');

      final reloadedStorage = CardUsageStorageService();
      expect(await reloadedStorage.loadCounts(), {'happy': 2, 'hungry': 1});
    },
  );

  test('serializa incrementos concorrentes sem perder contagens', () async {
    final storage = CardUsageStorageService();

    await Future.wait([
      for (var index = 0; index < 50; index++) storage.increment('happy'),
      for (var index = 0; index < 30; index++) storage.increment('sad'),
    ]);

    expect(await storage.loadCounts(), {'happy': 50, 'sad': 30});
  });

  test('rejeita identificadores vazios', () async {
    final storage = CardUsageStorageService();

    await expectLater(storage.increment(''), throwsArgumentError);
    await expectLater(storage.increment('   '), throwsArgumentError);
    expect(await storage.loadCounts(), isEmpty);
  });

  test('trata JSON corrompido como contagens vazias', () async {
    SharedPreferences.setMockInitialValues({
      CardUsageStorageService.storageKey: '{json inválido',
    });
    final storage = CardUsageStorageService();

    expect(await storage.loadCounts(), isEmpty);
  });

  test('ignora identificadores e valores inválidos do armazenamento', () async {
    SharedPreferences.setMockInitialValues({
      CardUsageStorageService.storageKey: jsonEncode({
        'happy': 3,
        'zero': 0,
        'negative': -1,
        'text': '4',
        'decimal': 2.5,
        'boolean': true,
        'null': null,
        '': 8,
        '   ': 9,
      }),
    });
    final storage = CardUsageStorageService();

    expect(await storage.loadCounts(), {'happy': 3, 'zero': 0});
  });
}
