import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:lumi/models/user_profile.dart';
import 'package:lumi/services/auth_storage_service.dart';

const _registration = AuthRegistration(
  guardianName: '  Victor Castelo Branco  ',
  childName: '  Gustavo Castelo Branco  ',
  age: 7,
  gender: ChildGender.male,
  email: '  VICTORCASTELO12345@GMAIL.COM  ',
  password: 'Senha-segura-123',
  pin: '4321',
);

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('cadastro normaliza os dados e restaura a sessão persistida', () async {
    const storage = AuthStorageService();

    final registeredSession = await storage.register(_registration);

    expect(registeredSession.profile.name, 'Gustavo Castelo Branco');
    expect(registeredSession.profile.guardianName, 'Victor Castelo Branco');
    expect(registeredSession.profile.age, 7);
    expect(registeredSession.profile.gender, ChildGender.male);
    expect(registeredSession.profile.email, 'victorcastelo12345@gmail.com');

    final restoredSession = await const AuthStorageService().restoreSession();
    expect(restoredSession, isNotNull);
    expect(restoredSession!.profile.name, 'Gustavo Castelo Branco');
    expect(restoredSession.profile.gender, ChildGender.male);
    expect(restoredSession.profile.email, 'victorcastelo12345@gmail.com');
  });

  test('logout encerra somente a sessão e permite um novo login', () async {
    const storage = AuthStorageService();
    await storage.register(_registration);

    await storage.logout();

    expect(await const AuthStorageService().restoreSession(), isNull);
    await expectLater(
      storage.login(
        email: 'victorcastelo12345@gmail.com',
        password: 'senha-incorreta',
      ),
      throwsA(isA<AuthStorageException>()),
    );

    final session = await storage.login(
      email: '  VictorCastelo12345@GMAIL.com  ',
      password: _registration.password,
    );
    expect(session.profile.name, 'Gustavo Castelo Branco');
    expect(await const AuthStorageService().restoreSession(), isNotNull);
  });

  test('senha e PIN não são salvos em claro e o PIN é verificado', () async {
    const storage = AuthStorageService();
    await storage.register(_registration);

    expect(await storage.verifyPin('4321'), isTrue);
    expect(await storage.verifyPin('1234'), isFalse);

    final preferences = await SharedPreferences.getInstance();
    final encodedAccount = preferences.getString(
      AuthStorageService.accountStorageKey,
    );
    expect(encodedAccount, isNotNull);
    final account = Map<String, dynamic>.from(
      jsonDecode(encodedAccount!) as Map,
    );

    expect(account.containsKey('password'), isFalse);
    expect(account.containsKey('pin'), isFalse);
    expect(account['passwordHash'], isNot(_registration.password));
    expect(account['pinHash'], isNot(_registration.pin));
    expect(account['passwordSalt'], isNotEmpty);
    expect(account['pinSalt'], isNotEmpty);

    await storage.logout();
    expect(await storage.verifyPin('4321'), isFalse);
  });

  test('JSON de conta corrompido não restaura sessão nem valida PIN', () async {
    SharedPreferences.setMockInitialValues({
      AuthStorageService.accountStorageKey: '{json inválido',
      AuthStorageService.sessionStorageKey: true,
    });
    const storage = AuthStorageService();

    expect(await storage.restoreSession(), isNull);
    expect(await storage.verifyPin('4321'), isFalse);
    await expectLater(
      storage.login(
        email: 'victorcastelo12345@gmail.com',
        password: _registration.password,
      ),
      throwsA(isA<AuthStorageException>()),
    );

    final preferences = await SharedPreferences.getInstance();
    expect(preferences.getBool(AuthStorageService.sessionStorageKey), isFalse);
  });
}
