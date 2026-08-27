import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:lumi/data/home_data.dart';
import 'package:lumi/main.dart';
import 'package:lumi/models/user_profile.dart';
import 'package:lumi/screens/communication_screen.dart';
import 'package:lumi/screens/diary_screen.dart';
import 'package:lumi/services/auth_storage_service.dart';
import 'package:lumi/services/card_audio_player.dart';
import 'package:lumi/services/card_usage_storage_service.dart';
import 'package:lumi/services/onboarding_storage_service.dart';
import 'package:lumi/theme/app_theme.dart';

class _RecordingCardAudioPlayer implements CardAudioPlayer {
  final playedAssets = <String>[];
  var stopCount = 0;

  @override
  Future<void> playAsset(String assetPath) async {
    playedAssets.add(assetPath);
  }

  @override
  Future<void> stop() async {
    stopCount++;
  }

  @override
  Future<void> dispose() async {}
}

const _authRegistration = AuthRegistration(
  guardianName: 'Mariana Oliveira',
  childName: 'Lucas Oliveira',
  age: 8,
  gender: ChildGender.male,
  email: 'mariana@lumi.com',
  password: 'Senha-segura-123',
  pin: '4321',
);

Future<void> _setAppLifecycleState(
  WidgetTester tester,
  AppLifecycleState state,
) async {
  final message = const StringCodec().encodeMessage(state.toString());
  await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
    SystemChannels.lifecycle.name,
    message,
    (_) {},
  );
}

Future<void> _enterTextByKey(
  WidgetTester tester,
  String key,
  String value,
) async {
  final field = find.byKey(ValueKey(key));
  await tester.ensureVisible(field);
  await tester.pump();
  await tester.enterText(field, value);
}

Future<void> _centerWidget(WidgetTester tester, Finder finder) async {
  await Scrollable.ensureVisible(
    tester.element(finder),
    alignment: 0.5,
    duration: Duration.zero,
  );
  await tester.pump();
}

Future<void> _unlockProfile(WidgetTester tester, {String pin = '1234'}) async {
  await tester.tap(find.text('Perfil'));
  await tester.pumpAndSettle();
  await tester.enterText(find.byKey(const ValueKey('profile-pin-field')), pin);
  await tester.pump();
  await tester.tap(find.byKey(const ValueKey('profile-pin-submit')));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 800));
  await tester.pump(const Duration(milliseconds: 450));
  expect(find.byKey(const ValueKey('profile-details')), findsOneWidget);
}

Future<void> _openChildReport(WidgetTester tester) async {
  await _unlockProfile(tester);
  await tester.ensureVisible(
    find.byKey(const ValueKey('profile-child-report-button')),
  );
  await tester.pump();
  await tester.tap(find.byKey(const ValueKey('profile-child-report-button')));
  await tester.pumpAndSettle();
}

int _reportCount(WidgetTester tester, String id) {
  final count = tester.widget<Text>(find.byKey(ValueKey('report-count-$id')));
  final match = RegExp(r'\d+').firstMatch(count.data ?? '');
  expect(match, isNotNull, reason: 'Contagem ausente para o card $id');
  return int.parse(match!.group(0)!);
}

List<String> get _allHomeCardIds => [
  ...HomeData.emotions.map((item) => item.id),
  ...HomeData.communicationItems.map((item) => item.id),
  ...HomeData.interactionItems.map((item) => item.id),
  ...HomeData.funItems.map((item) => item.id),
];

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({
      OnboardingStorageService.completedStorageKey: true,
    });
  });

  testWidgets('Primeiro acesso apresenta o Lumi antes da autenticação', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const LumiApp());
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('onboarding-screen')), findsOneWidget);
    expect(find.text('Um jeito mais leve de se comunicar'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('onboarding-next')));
    await tester.pumpAndSettle();
    expect(find.text('Comunique com apenas um toque'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('onboarding-next')));
    await tester.pumpAndSettle();
    expect(find.text('Acompanhe cada pequena conquista'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('onboarding-next')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('auth-screen')), findsOneWidget);

    final preferences = await SharedPreferences.getInstance();
    expect(
      preferences.getBool(OnboardingStorageService.completedStorageKey),
      isTrue,
    );
  });

  testWidgets('Acesso seguinte sem conta apresenta a autenticação', (
    tester,
  ) async {
    await tester.pumpWidget(const LumiApp());
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('auth-screen')), findsOneWidget);
    expect(find.byKey(const ValueKey('login-form')), findsOneWidget);
    expect(find.byKey(const ValueKey('auth-login-tab')), findsOneWidget);
    expect(find.byKey(const ValueKey('auth-signup-tab')), findsOneWidget);
    expect(find.text('Olá!'), findsNothing);
    expect(find.text('Perfil'), findsNothing);
  });

  testWidgets(
    'Entrar e Cadastrar animam com um indicador e sem sobrepor formulários',
    (tester) async {
      await tester.pumpWidget(const LumiApp());
      await tester.pumpAndSettle();

      final indicator = find.byKey(const ValueKey('auth-tab-indicator-pill'));
      final initialX = tester.getCenter(indicator).dx;
      expect(indicator, findsOneWidget);
      final indicatorDecoration =
          tester.widget<DecoratedBox>(indicator).decoration as BoxDecoration;
      expect(indicatorDecoration.color, AppColors.blue);
      expect(find.byKey(const ValueKey('login-panel')), findsOneWidget);
      expect(find.byKey(const ValueKey('signup-panel')), findsNothing);

      await tester.tap(find.byKey(const ValueKey('auth-signup-tab')));
      await tester.pump();
      expect(find.byKey(const ValueKey('login-panel')), findsNothing);
      expect(find.byKey(const ValueKey('signup-panel')), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 140));
      final middleX = tester.getCenter(indicator).dx;
      expect(middleX, greaterThan(initialX));

      await tester.pumpAndSettle();
      final signupX = tester.getCenter(indicator).dx;
      expect(signupX, greaterThan(middleX));

      await tester.tap(find.byKey(const ValueKey('auth-login-tab')));
      await tester.pump(const Duration(milliseconds: 70));
      await tester.tap(find.byKey(const ValueKey('auth-signup-tab')));
      await tester.pump();
      expect(find.byKey(const ValueKey('login-panel')), findsNothing);
      expect(find.byKey(const ValueKey('signup-panel')), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.pumpAndSettle();
      expect(tester.getCenter(indicator).dx, closeTo(signupX, 0.5));
    },
  );

  testWidgets('Cadastro cria a sessão e usa os dados e o PIN no perfil', (
    tester,
  ) async {
    await tester.pumpWidget(const LumiApp());
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('auth-signup-tab')));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('signup-form')), findsOneWidget);
    await _enterTextByKey(
      tester,
      'signup-guardian-name-field',
      'Mariana Oliveira',
    );
    await _enterTextByKey(tester, 'signup-child-name-field', 'Lucas Oliveira');
    await _enterTextByKey(tester, 'signup-child-age-field', '8');
    final genderField = find.byKey(const ValueKey('signup-gender-field'));
    await _centerWidget(tester, genderField);
    expect(find.byKey(const ValueKey('signup-gender-boy')), findsOneWidget);
    expect(find.byKey(const ValueKey('signup-gender-girl')), findsOneWidget);
    expect(find.text('Menino'), findsOneWidget);
    expect(find.text('Menina'), findsOneWidget);
    expect(find.text('Não binário'), findsNothing);
    expect(find.text('Prefiro não informar'), findsNothing);
    await tester.tap(find.byKey(const ValueKey('signup-gender-boy')));
    await tester.pump();
    await _enterTextByKey(tester, 'signup-pin-field', '4321');
    await _enterTextByKey(tester, 'signup-pin-confirmation-field', '4321');
    await _enterTextByKey(tester, 'signup-email-field', 'mariana@lumi.com');
    await _enterTextByKey(tester, 'signup-password-field', 'Senha-segura-123');
    await _enterTextByKey(
      tester,
      'signup-password-confirmation-field',
      'Senha-segura-123',
    );
    await tester.ensureVisible(find.byKey(const ValueKey('signup-submit')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('signup-submit')));
    await tester.pumpAndSettle();

    expect(find.text('Olá!'), findsOneWidget);
    expect(find.byKey(const ValueKey('auth-screen')), findsNothing);

    await tester.tap(find.text('Perfil'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('profile-pin-field')),
      '1234',
    );
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('profile-pin-submit')));
    await tester.pumpAndSettle();
    expect(find.text('PIN incorreto'), findsOneWidget);
    expect(find.text('Lucas Oliveira'), findsNothing);

    await tester.enterText(
      find.byKey(const ValueKey('profile-pin-field')),
      '4321',
    );
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('profile-pin-submit')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 800));
    await tester.pump(const Duration(milliseconds: 450));

    expect(find.byKey(const ValueKey('profile-details')), findsOneWidget);
    expect(find.text('Lucas Oliveira'), findsOneWidget);
    expect(find.text('Mariana Oliveira'), findsOneWidget);
    expect(find.text('8 anos'), findsOneWidget);
    expect(find.text('mariana@lumi.com'), findsOneWidget);
    expect(find.byKey(const ValueKey('profile-gender-detail')), findsOneWidget);
    expect(find.text('Menino'), findsOneWidget);
    expect(find.text('4321'), findsNothing);
    expect(find.text('Senha-segura-123'), findsNothing);
  });

  testWidgets('Logout exige perfil desbloqueado e permite entrar novamente', (
    tester,
  ) async {
    await const AuthStorageService().register(_authRegistration);
    await tester.pumpWidget(const LumiApp());
    await tester.pumpAndSettle();

    expect(find.text('Olá!'), findsOneWidget);
    await tester.tap(find.text('Perfil'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('profile-logout-button')), findsNothing);

    await tester.enterText(
      find.byKey(const ValueKey('profile-pin-field')),
      '4321',
    );
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('profile-pin-submit')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 800));
    await tester.pump(const Duration(milliseconds: 450));
    await tester.ensureVisible(
      find.byKey(const ValueKey('profile-logout-button')),
    );
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('profile-logout-button')));
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('logout-confirmation-dialog')),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const ValueKey('logout-confirm-button')));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('auth-screen')), findsOneWidget);
    expect(find.byKey(const ValueKey('login-form')), findsOneWidget);
    expect(find.text('Olá!'), findsNothing);

    await tester.enterText(
      find.byKey(const ValueKey('login-email-field')),
      'mariana@lumi.com',
    );
    await tester.enterText(
      find.byKey(const ValueKey('login-password-field')),
      'senha-incorreta',
    );
    await tester.ensureVisible(find.byKey(const ValueKey('login-submit')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('login-submit')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('auth-error')), findsOneWidget);
    expect(find.byKey(const ValueKey('login-form')), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('login-email-field')),
      '  MARIANA@LUMI.COM  ',
    );
    await tester.enterText(
      find.byKey(const ValueKey('login-password-field')),
      'Senha-segura-123',
    );
    await tester.ensureVisible(find.byKey(const ValueKey('login-submit')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('login-submit')));
    await tester.pumpAndSettle();
    expect(find.text('Olá!'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    await tester.pumpWidget(const LumiApp());
    await tester.pumpAndSettle();

    expect(find.text('Olá!'), findsOneWidget);
    expect(find.byKey(const ValueKey('auth-screen')), findsNothing);
    await tester.tap(find.text('Perfil'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('profile-pin-gate')), findsOneWidget);
    expect(find.byKey(const ValueKey('profile-details')), findsNothing);
  });

  testWidgets('Home apresenta as principais áreas de comunicação', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(800, 1200);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(const LumiApp.authenticated());

    expect(tester.takeException(), isNull);
    expect(find.text('Olá!'), findsOneWidget);
    expect(find.text('Emoções'), findsOneWidget);
    expect(find.text('Ansioso'), findsOneWidget);
    expect(find.text('Cansado'), findsOneWidget);
    expect(find.text('Assustado'), findsOneWidget);
    expect(find.text('Necessidades'), findsOneWidget);
    expect(find.text('Estou com fome'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('communication-asset-icon-bathroom')),
      findsOneWidget,
    );
    expect(find.text('Categorias'), findsNothing);
    expect(find.text('Monte sua frase'), findsNothing);
  });

  testWidgets('Home apresenta os novos cards de necessidade e interação', (
    tester,
  ) async {
    final audioPlayer = _RecordingCardAudioPlayer();
    await tester.pumpWidget(
      LumiApp.authenticated(cardAudioPlayer: audioPlayer),
    );

    await tester.scrollUntilVisible(
      find.text('Quero tomar banho'),
      400,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();

    expect(find.text('Estou com frio'), findsOneWidget);
    expect(find.text('Estou com calor'), findsOneWidget);
    expect(find.text('Quero ficar sozinho'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Interação'),
      400,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();

    expect(find.text('Gostei'), findsOneWidget);
    expect(find.text('Não gostei'), findsOneWidget);
    expect(find.text('Olá'), findsOneWidget);

    await tester.tap(find.text('Gostei'));
    await tester.pump();
    expect(find.text('Eu gostei.'), findsOneWidget);
    expect(audioPlayer.stopCount, 1);
  });

  testWidgets('Áudios cadastrados existem e estão ligados aos cards corretos', (
    tester,
  ) async {
    const expectedAudioById = <String, String>{
      'happy': 'assets/audio/cards/Estou_feliz.mp3',
      'okay': 'assets/audio/cards/Estou_calmo.mp3',
      'sad': 'assets/audio/cards/Estou_triste.mp3',
      'angry': 'assets/audio/cards/Estou_com_raiva.mp3',
      'anxious': 'assets/audio/cards/Estou_ansioso.mp3',
      'tired': 'assets/audio/cards/Estou_cansado.mp3',
      'scared': 'assets/audio/cards/Estou_assustado.mp3',
      'hungry': 'assets/audio/cards/Eu_quero_comer.mp3',
      'thirsty': 'assets/audio/cards/Estou_com_sede.mp3',
      'bathroom': 'assets/audio/cards/Quero_ir_ao_banheiro.mp3',
      'sleepy': 'assets/audio/cards/Estou_com_sono.mp3',
      'pain': 'assets/audio/cards/Estou_com_dor.mp3',
      'hug': 'assets/audio/cards/Quero_carinho.mp3',
      'play': 'assets/audio/cards/quero_brincar.mp3',
      'watch': 'assets/audio/cards/Quero_assistir.mp3',
      'read': 'assets/audio/cards/Quero_ler.mp3',
      'draw': 'assets/audio/cards/Quero_desenhar.mp3',
      'listen-to-music': 'assets/audio/cards/Quero_ouvir_música.mp3',
    };
    final audioById = <String, String>{
      for (final emotion in HomeData.emotions) emotion.id: ?emotion.audioAsset,
      for (final item in HomeData.communicationItems) item.id: ?item.audioAsset,
      for (final item in HomeData.interactionItems) item.id: ?item.audioAsset,
      for (final item in HomeData.funItems) item.id: ?item.audioAsset,
    };

    expect(audioById, expectedAudioById);
    for (final assetPath in audioById.values) {
      final audio = await rootBundle.load(assetPath);
      expect(audio.lengthInBytes, greaterThan(0), reason: assetPath);
    }
  });

  testWidgets('Toque nos cards reproduz os áudios correspondentes', (
    tester,
  ) async {
    final audioPlayer = _RecordingCardAudioPlayer();
    await tester.pumpWidget(
      LumiApp.authenticated(cardAudioPlayer: audioPlayer),
    );

    await tester.tap(find.text('Feliz').first);
    await tester.pump();
    expect(audioPlayer.playedAssets, ['assets/audio/cards/Estou_feliz.mp3']);

    await tester.scrollUntilVisible(
      find.text('Estou com dor'),
      400,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 1601));
    await tester.tap(find.text('Estou com dor'));
    await tester.pump();
    expect(
      audioPlayer.playedAssets.last,
      'assets/audio/cards/Estou_com_dor.mp3',
    );

    await tester.pump(const Duration(milliseconds: 1601));
    await tester.tap(find.text('Estou com sono'));
    await tester.pump();
    expect(
      audioPlayer.playedAssets.last,
      'assets/audio/cards/Estou_com_sono.mp3',
    );
    expect(audioPlayer.stopCount, 0);
  });

  testWidgets('Cards voltam ao normal depois da espera de 1,6 segundos', (
    tester,
  ) async {
    final audioPlayer = _RecordingCardAudioPlayer();
    await tester.pumpWidget(
      LumiApp.authenticated(cardAudioPlayer: audioPlayer),
    );

    Color emotionBorderColor(String id) {
      final card = tester.widget<AnimatedContainer>(
        find.byKey(ValueKey('emotion-card-$id')),
      );
      final decoration = card.decoration! as BoxDecoration;
      return (decoration.border! as Border).top.color;
    }

    await tester.tap(find.text('Feliz').first);
    await tester.pump();
    expect(emotionBorderColor('happy'), AppColors.blue);
    await tester.tap(find.text('Feliz').first, warnIfMissed: false);
    await tester.tap(find.text('Calmo'), warnIfMissed: false);
    await tester.pump();
    expect(audioPlayer.playedAssets, ['assets/audio/cards/Estou_feliz.mp3']);

    await tester.pump(const Duration(milliseconds: 1599));
    await tester.tap(find.text('Calmo'), warnIfMissed: false);
    await tester.pump();
    expect(audioPlayer.playedAssets, hasLength(1));
    expect(emotionBorderColor('happy'), AppColors.blue);

    await tester.pump(const Duration(milliseconds: 1));
    expect(emotionBorderColor('happy'), Colors.white);
    await tester.tap(find.text('Calmo'));
    await tester.pump();
    expect(audioPlayer.playedAssets, [
      'assets/audio/cards/Estou_feliz.mp3',
      'assets/audio/cards/Estou_calmo.mp3',
    ]);
  });

  testWidgets('Relatório conta somente os toques aceitos depois do cooldown', (
    tester,
  ) async {
    await tester.pumpWidget(const LumiApp.authenticated());

    await tester.tap(find.text('Feliz').first);
    await tester.pump();

    await tester.tap(find.text('Feliz').first, warnIfMissed: false);
    await tester.tap(find.text('Calmo'), warnIfMissed: false);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1599));
    await tester.tap(find.text('Calmo'), warnIfMissed: false);
    await tester.pump();

    await tester.pump(const Duration(milliseconds: 1));
    await tester.tap(find.text('Calmo'));
    await tester.pump();

    await tester.pump(const Duration(milliseconds: 1600));
    await tester.tap(find.text('Feliz').first);
    await tester.pump();

    await tester.pump(const Duration(milliseconds: 1600));
    await tester.tap(find.text('Raiva'));
    await tester.pump();

    await _openChildReport(tester);

    expect(find.byKey(const ValueKey('child-report-screen')), findsOneWidget);
    expect(_reportCount(tester, 'happy'), 2);
    expect(_reportCount(tester, 'okay'), 1);
    expect(_reportCount(tester, 'angry'), 1);
    expect(_reportCount(tester, 'sad'), 0);
    expect(find.byKey(const ValueKey('report-top-happy')), findsOneWidget);
    expect(find.byKey(const ValueKey('report-top-okay')), findsOneWidget);
    expect(find.byKey(const ValueKey('report-top-angry')), findsOneWidget);
    expect(find.byKey(const ValueKey('report-top-sad')), findsNothing);
  });

  testWidgets(
    'Relatório lista os 25 cards e desempata o top 3 pela ordem da Home',
    (tester) async {
      SharedPreferences.setMockInitialValues({
        CardUsageStorageService.storageKey: jsonEncode({
          'happy': 4,
          'okay': 4,
          'sad': 4,
          'angry': 4,
        }),
      });
      await tester.pumpWidget(const LumiApp.authenticated());

      await _openChildReport(tester);

      expect(find.byKey(const ValueKey('child-report-screen')), findsOneWidget);
      final reportCards = find.byWidgetPredicate((widget) {
        final key = widget.key;
        return key is ValueKey<String> && key.value.startsWith('report-card-');
      });
      expect(_allHomeCardIds, hasLength(25));
      expect(reportCards, findsNWidgets(25));
      for (final id in _allHomeCardIds) {
        expect(
          find.byKey(ValueKey('report-card-$id')),
          findsOneWidget,
          reason: 'O card $id deve aparecer uma vez no relatório',
        );
      }

      expect(find.byKey(const ValueKey('report-top-happy')), findsOneWidget);
      expect(find.byKey(const ValueKey('report-top-okay')), findsOneWidget);
      expect(find.byKey(const ValueKey('report-top-sad')), findsOneWidget);
      expect(find.byKey(const ValueKey('report-top-angry')), findsNothing);

      Color reportSurfaceColor(String id) {
        final surface = tester.widget<Container>(
          find.byKey(ValueKey('report-surface-$id')),
        );
        return (surface.decoration! as BoxDecoration).color!;
      }

      expect(
        reportSurfaceColor('happy'),
        HomeData.emotions
            .firstWhere((item) => item.id == 'happy')
            .backgroundColor,
      );
      expect(
        reportSurfaceColor('okay'),
        HomeData.emotions
            .firstWhere((item) => item.id == 'okay')
            .backgroundColor,
      );
      expect(
        reportSurfaceColor('sad'),
        HomeData.emotions
            .firstWhere((item) => item.id == 'sad')
            .backgroundColor,
      );
      expect(reportSurfaceColor('angry'), Colors.white);

      final zeroIds = _allHomeCardIds.where(
        (id) => !const {'happy', 'okay', 'sad', 'angry'}.contains(id),
      );
      for (final id in zeroIds) {
        expect(_reportCount(tester, id), 0);
        expect(find.byKey(ValueKey('report-top-$id')), findsNothing);
      }
    },
  );

  testWidgets('Diversão apresenta e seleciona uma atividade por vez', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(400, 800);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(const LumiApp.authenticated());

    await tester.scrollUntilVisible(
      find.text('Quero brincar'),
      500,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();

    expect(find.text('Diversão'), findsOneWidget);
    expect(find.text('Quero assistir'), findsOneWidget);
    expect(find.text('Quero ler'), findsOneWidget);
    expect(find.text('Quero desenhar'), findsOneWidget);
    expect(find.text('Quero ouvir música'), findsOneWidget);

    await tester.tap(find.text('Quero brincar'));
    await tester.pump();

    final playCard = tester.widget<AnimatedContainer>(
      find.byKey(const ValueKey('communication-card-play')),
    );
    final playDecoration = playCard.decoration! as BoxDecoration;
    final playBorder = playDecoration.border! as Border;
    expect(playBorder.top.color, AppColors.blue);
    expect(find.text('Eu quero brincar.'), findsOneWidget);

    await tester.ensureVisible(find.text('Quero assistir'));
    await tester.pump(const Duration(milliseconds: 1601));
    await tester.tap(find.text('Quero assistir'));
    await tester.pump(const Duration(milliseconds: 250));

    final previousCard = tester.widget<AnimatedContainer>(
      find.byKey(const ValueKey('communication-card-play')),
    );
    final previousDecoration = previousCard.decoration! as BoxDecoration;
    final previousBorder = previousDecoration.border! as Border;
    expect(previousBorder.top.color, Colors.white);
    expect(find.text('Eu quero assistir.'), findsOneWidget);
  });

  testWidgets('Seleção de emoção fornece feedback e navegação responde', (
    tester,
  ) async {
    await tester.pumpWidget(const LumiApp.authenticated());

    await tester.tap(find.text('Feliz').first);
    await tester.pump();
    expect(find.text('Estou feliz.'), findsOneWidget);

    await tester.tap(find.text('Corpo'));
    await tester.pumpAndSettle();
    expect(find.text('Onde está doendo?'), findsOneWidget);
    expect(find.text('Selecione uma parte do corpo'), findsOneWidget);
  });

  testWidgets('Necessidades exibe a reação do Lumi no feedback visível', (
    tester,
  ) async {
    await tester.pumpWidget(const LumiApp.authenticated());

    Color cardBorderColor(String key) {
      final card = tester.widget<AnimatedContainer>(find.byKey(ValueKey(key)));
      final decoration = card.decoration! as BoxDecoration;
      final border = decoration.border! as Border;
      return border.top.color;
    }

    await tester.tap(find.text('Raiva'));
    await tester.pump();
    expect(cardBorderColor('emotion-card-angry'), AppColors.blue);
    ScaffoldMessenger.of(tester.element(find.text('Raiva')))
        .removeCurrentSnackBar();
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Estou com fome'),
      400,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 1601));
    await tester.tap(find.text('Estou com fome'));
    await tester.pump();

    expect(
      find.byKey(const ValueKey('communication-feedback-lumi')),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('lumi-state-hungry')), findsWidgets);
    expect(find.text('Eu estou com fome.'), findsOneWidget);
    expect(cardBorderColor('communication-card-hungry'), AppColors.blue);
    expect(find.byIcon(Icons.check_circle_rounded), findsNothing);

    await tester.pump(const Duration(milliseconds: 1601));
    await tester.tap(find.text('Estou com sede'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    expect(cardBorderColor('communication-card-hungry'), Colors.white);
    expect(cardBorderColor('communication-card-thirsty'), AppColors.blue);

    await tester.pump(const Duration(milliseconds: 1800));
    expect(find.byKey(const ValueKey('lumi-state-idle')), findsWidgets);
  });

  testWidgets('Perfil exige o PIN correto antes de exibir os dados', (
    tester,
  ) async {
    await tester.pumpWidget(const LumiApp.authenticated());

    await tester.tap(find.text('Perfil'));
    await tester.pumpAndSettle();

    expect(find.text('Perfil protegido'), findsOneWidget);
    expect(find.text('Gustavo Castelo Branco'), findsNothing);
    expect(find.text('victorcastelo12345@gmail.com'), findsNothing);
    expect(
      find.byKey(const ValueKey('profile-diary-history-button')),
      findsNothing,
    );
    expect(
      find.byKey(const ValueKey('profile-child-report-button')),
      findsNothing,
    );
    expect(find.byKey(const ValueKey('profile-logout-button')), findsNothing);
    expect(find.text('Relatório da criança'), findsNothing);
    final emptyPinField = tester.widget<TextField>(
      find.byKey(const ValueKey('profile-pin-field')),
    );
    expect(emptyPinField.decoration?.hintText, isNull);
    expect(emptyPinField.controller?.text, isEmpty);
    expect(emptyPinField.textAlign, TextAlign.center);
    expect(emptyPinField.textAlignVertical, TextAlignVertical.center);
    expect(emptyPinField.decoration?.prefixIcon, isNotNull);
    expect(emptyPinField.decoration?.suffixIcon, isNotNull);

    await tester.enterText(
      find.byKey(const ValueKey('profile-pin-field')),
      '0000',
    );
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('profile-pin-submit')));
    await tester.pump();

    expect(find.text('PIN incorreto'), findsOneWidget);
    expect(find.text('Gustavo Castelo Branco'), findsNothing);
    expect(
      find.byKey(const ValueKey('profile-child-report-button')),
      findsNothing,
    );
    expect(find.byKey(const ValueKey('profile-logout-button')), findsNothing);

    await tester.enterText(
      find.byKey(const ValueKey('profile-pin-field')),
      '1234',
    );
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('profile-pin-submit')));
    await tester.pump();

    expect(find.text('Acesso permitido'), findsOneWidget);
    expect(find.byKey(const ValueKey('lumi-state-yes')), findsWidgets);

    await tester.pump(const Duration(milliseconds: 800));
    expect(find.byKey(const ValueKey('profile-details')), findsOneWidget);
    expect(find.text('Gustavo Castelo Branco'), findsOneWidget);
    expect(find.text('Victor Castelo Branco'), findsOneWidget);
    expect(find.text('7 anos'), findsOneWidget);
    expect(find.text('victorcastelo12345@gmail.com'), findsOneWidget);
    expect(find.byKey(const ValueKey('profile-gender-detail')), findsOneWidget);
    expect(find.text('Menino'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('profile-diary-history-button')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('profile-child-report-button')),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('profile-logout-button')), findsOneWidget);
    expect(find.text('Relatório da criança'), findsOneWidget);
    expect(find.byKey(const ValueKey('lock-profile-button')), findsNothing);
    expect(find.text('Bloquear perfil'), findsNothing);
    await tester.pump(const Duration(milliseconds: 450));
    expect(find.text('Acesso permitido'), findsNothing);

    await tester.tap(find.text('Início'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Perfil'));
    await tester.pumpAndSettle();

    expect(find.text('Perfil protegido'), findsOneWidget);
    expect(find.text('Gustavo Castelo Branco'), findsNothing);
    expect(
      find.byKey(const ValueKey('profile-child-report-button')),
      findsNothing,
    );
    expect(find.byKey(const ValueKey('profile-logout-button')), findsNothing);
  });

  testWidgets('Perfil volta a exigir PIN ao app ir para segundo plano', (
    tester,
  ) async {
    addTearDown(() => _setAppLifecycleState(tester, AppLifecycleState.resumed));
    await tester.pumpWidget(const LumiApp.authenticated());
    await _unlockProfile(tester);

    await _setAppLifecycleState(tester, AppLifecycleState.paused);
    await _setAppLifecycleState(tester, AppLifecycleState.resumed);
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('profile-pin-gate')), findsOneWidget);
    expect(find.text('Perfil protegido'), findsOneWidget);
    expect(find.byKey(const ValueKey('profile-details')), findsNothing);
  });

  testWidgets('Bloquear o celular fecha o relatório protegido', (tester) async {
    addTearDown(() => _setAppLifecycleState(tester, AppLifecycleState.resumed));
    await tester.pumpWidget(const LumiApp.authenticated());
    await _openChildReport(tester);
    expect(find.byKey(const ValueKey('child-report-screen')), findsOneWidget);

    await _setAppLifecycleState(tester, AppLifecycleState.inactive);
    await _setAppLifecycleState(tester, AppLifecycleState.hidden);
    await _setAppLifecycleState(tester, AppLifecycleState.paused);
    await _setAppLifecycleState(tester, AppLifecycleState.resumed);
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('child-report-screen')), findsNothing);
    expect(find.byKey(const ValueKey('profile-pin-gate')), findsOneWidget);
    expect(find.text('Perfil protegido'), findsOneWidget);
    expect(find.byKey(const ValueKey('profile-details')), findsNothing);
  });

  testWidgets('Bloquear o celular fecha o histórico protegido', (tester) async {
    addTearDown(() => _setAppLifecycleState(tester, AppLifecycleState.resumed));
    await tester.pumpWidget(const LumiApp.authenticated());
    await _unlockProfile(tester);
    await tester.ensureVisible(
      find.byKey(const ValueKey('profile-diary-history-button')),
    );
    await tester.pump();
    await tester.tap(
      find.byKey(const ValueKey('profile-diary-history-button')),
    );
    await tester.pumpAndSettle();
    expect(find.text('Histórico'), findsOneWidget);

    await _setAppLifecycleState(tester, AppLifecycleState.inactive);
    await _setAppLifecycleState(tester, AppLifecycleState.resumed);
    await tester.pumpAndSettle();

    expect(find.text('Histórico'), findsNothing);
    expect(find.byKey(const ValueKey('profile-pin-gate')), findsOneWidget);
    expect(find.text('Perfil protegido'), findsOneWidget);
  });

  testWidgets('Perfil volta bloqueado depois de fechar e reabrir o app', (
    tester,
  ) async {
    await tester.pumpWidget(const LumiApp.authenticated());
    await _unlockProfile(tester);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    await tester.pumpWidget(const LumiApp.authenticated());
    await tester.tap(find.text('Perfil'));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('profile-pin-gate')), findsOneWidget);
    expect(find.text('Perfil protegido'), findsOneWidget);
    expect(find.byKey(const ValueKey('profile-details')), findsNothing);
  });

  testWidgets('Perfil permite rolagem em celular compacto com teclado', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 568);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetViewInsets);

    await tester.pumpWidget(const LumiApp.authenticated());
    await tester.tap(find.text('Perfil'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('profile-pin-field')));
    tester.view.viewInsets = const FakeViewPadding(bottom: 250);
    await tester.pump();

    expect(find.text('Perfil protegido'), findsOneWidget);
    expect(find.byKey(const ValueKey('profile-pin-field')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Tela Corpo oferece seis regiões e troca a parte selecionada', (
    tester,
  ) async {
    await tester.pumpWidget(const LumiApp.authenticated());

    await tester.tap(find.text('Corpo'));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('body-part-head')), findsOneWidget);
    expect(find.byKey(const ValueKey('body-part-torso')), findsOneWidget);
    expect(find.byKey(const ValueKey('body-part-leftArm')), findsOneWidget);
    expect(find.byKey(const ValueKey('body-part-rightArm')), findsOneWidget);
    expect(find.byKey(const ValueKey('body-part-leftLeg')), findsOneWidget);
    expect(find.byKey(const ValueKey('body-part-rightLeg')), findsOneWidget);
    expect(find.byKey(const ValueKey('body-silhouette-male')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('body-part-torso')));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Dor no tronco'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('body-part-highlight-torso')),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const ValueKey('body-part-head')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Dor no tronco'), findsNothing);
    expect(find.text('Dor na cabeça'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('body-part-highlight-head')),
      findsOneWidget,
    );
  });

  testWidgets('Tela Corpo mantém o texto e encerra o piscar após 5 segundos', (
    tester,
  ) async {
    await tester.pumpWidget(const LumiApp.authenticated());
    await tester.tap(find.text('Corpo'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('body-part-leftArm')));
    await tester.pump(const Duration(seconds: 3));
    await tester.tap(find.byKey(const ValueKey('body-part-leftArm')));
    await tester.pump(const Duration(seconds: 3));
    expect(
      find.byKey(const ValueKey('body-part-highlight-leftArm')),
      findsOneWidget,
    );

    await tester.pump(const Duration(seconds: 2, milliseconds: 100));
    expect(find.text('Dor no braço esquerdo'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('body-part-highlight-none')),
      findsOneWidget,
    );
  });

  testWidgets('Tela Corpo escolhe a silhueta feminina pelo perfil', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: const Scaffold(body: BodyScreen(gender: ChildGender.female)),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('body-silhouette-female')),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('body-silhouette-male')), findsNothing);
  });

  testWidgets('Tela Corpo não apresenta overflow em celular compacto', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 568);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: const Scaffold(body: BodyScreen(gender: ChildGender.male)),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Onde está doendo?'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Pulso de dor termina ao sair e voltar para a aba Corpo', (
    tester,
  ) async {
    await tester.pumpWidget(const LumiApp.authenticated());

    await tester.tap(find.text('Corpo'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('body-part-torso')));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Dor no tronco'), findsOneWidget);

    await tester.tap(find.text('Início'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Corpo'));
    await tester.pumpAndSettle();

    expect(find.text('Dor no tronco'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('body-part-highlight-none')),
      findsOneWidget,
    );
  });

  testWidgets('Diário salva o sentimento e exibe o registro no histórico', (
    tester,
  ) async {
    await tester.pumpWidget(const LumiApp.authenticated());

    await tester.tap(find.text('Diário'));
    await tester.pumpAndSettle();

    expect(find.text('Como você se sentiu hoje?'), findsOneWidget);
    expect(find.text('Ver histórico'), findsNothing);
    expect(
      find.byKey(const ValueKey('profile-diary-history-button')),
      findsNothing,
    );
    final disabledButton = tester.widget<FilledButton>(
      find.byKey(const ValueKey('save-diary-entry')),
    );
    expect(disabledButton.onPressed, isNull);

    await tester.tap(find.byKey(const ValueKey('mood-happy')));
    await tester.enterText(
      find.byKey(const ValueKey('diary-note-field')),
      'Brinquei com meus amigos.',
    );
    await tester.ensureVisible(find.byKey(const ValueKey('save-diary-entry')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('save-diary-entry')));
    await tester.pumpAndSettle();

    expect(find.text('Seu dia foi salvo 💙'), findsOneWidget);
    expect(find.text('Atualizar meu dia'), findsOneWidget);

    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Perfil'));
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('profile-diary-history-button')),
      findsNothing,
    );
    await tester.enterText(
      find.byKey(const ValueKey('profile-pin-field')),
      '1234',
    );
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('profile-pin-submit')));
    await tester.pump(const Duration(milliseconds: 800));
    await tester.ensureVisible(
      find.byKey(const ValueKey('profile-diary-history-button')),
    );
    await tester.pump();
    await tester.tap(
      find.byKey(const ValueKey('profile-diary-history-button')),
    );
    await tester.pumpAndSettle();

    expect(find.text('Histórico'), findsOneWidget);
    expect(find.text('Feliz'), findsWidgets);
    expect(find.text('Brinquei com meus amigos.'), findsOneWidget);
  });

  testWidgets('Histórico vazio apresenta orientação amigável', (tester) async {
    await tester.pumpWidget(const LumiApp.authenticated());

    await tester.tap(find.text('Perfil'));
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('profile-diary-history-button')),
      findsNothing,
    );
    await tester.enterText(
      find.byKey(const ValueKey('profile-pin-field')),
      '1234',
    );
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('profile-pin-submit')));
    await tester.pump(const Duration(milliseconds: 800));
    await tester.ensureVisible(
      find.byKey(const ValueKey('profile-diary-history-button')),
    );
    await tester.pump();
    await tester.tap(
      find.byKey(const ValueKey('profile-diary-history-button')),
    );
    await tester.pumpAndSettle();

    expect(find.text('Seu diário ainda está vazio.'), findsOneWidget);
    expect(
      find.text(
        'Quando você contar como está se sentindo, seus dias aparecerão aqui.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('Diário permite rolagem em celular compacto com teclado', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 640);
    tester.view.viewInsets = const FakeViewPadding(bottom: 260);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetViewInsets);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: const Scaffold(body: DiaryScreen()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const ValueKey('diary-note-field')));
    await tester.pump();

    expect(find.text('Como você se sentiu hoje?'), findsOneWidget);
    expect(find.byKey(const ValueKey('diary-note-field')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
