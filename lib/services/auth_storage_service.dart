import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/auth_session.dart';
import '../models/user_profile.dart';

class AuthRegistration {
  const AuthRegistration({
    required this.guardianName,
    required this.childName,
    required this.age,
    required this.gender,
    required this.email,
    required this.password,
    required this.pin,
  });

  final String guardianName;
  final String childName;
  final int age;
  final ChildGender gender;
  final String email;
  final String password;
  final String pin;
}

class AuthStorageException implements Exception {
  const AuthStorageException(this.message);

  final String message;

  @override
  String toString() => message;
}

class AuthStorageService {
  const AuthStorageService();

  static const accountStorageKey = 'auth_account_v1';
  static const sessionStorageKey = 'auth_session_v1';

  Future<AuthSession> register(AuthRegistration registration) async {
    final preferences = await SharedPreferences.getInstance();
    final existingAccount = _decodeAccount(
      preferences.getString(accountStorageKey),
    );
    if (existingAccount != null) {
      throw const AuthStorageException(
        'Já existe uma conta cadastrada neste dispositivo.',
      );
    }

    final guardianName = registration.guardianName.trim();
    final childName = registration.childName.trim();
    final normalizedEmail = _normalizeEmail(registration.email);
    _validateRegistration(
      guardianName: guardianName,
      childName: childName,
      age: registration.age,
      email: normalizedEmail,
      password: registration.password,
      pin: registration.pin,
    );

    final passwordSalt = _generateSalt();
    final pinSalt = _generateSalt();
    final profile = UserProfile(
      name: childName,
      guardianName: guardianName,
      age: registration.age,
      gender: registration.gender,
      email: normalizedEmail,
    );
    final account = _StoredAccount(
      profile: profile,
      normalizedEmail: normalizedEmail,
      passwordSalt: passwordSalt,
      passwordHash: _hashSecret(registration.password, passwordSalt),
      pinSalt: pinSalt,
      pinHash: _hashSecret(registration.pin, pinSalt),
    );

    final accountWasSaved = await preferences.setString(
      accountStorageKey,
      jsonEncode(account.toJson()),
    );
    if (!accountWasSaved) {
      throw const AuthStorageException('Não foi possível salvar a conta.');
    }

    final sessionWasSaved = await preferences.setBool(sessionStorageKey, true);
    if (!sessionWasSaved) {
      throw const AuthStorageException(
        'A conta foi criada, mas não foi possível iniciar a sessão.',
      );
    }

    return AuthSession(profile: profile);
  }

  Future<AuthSession> login({
    required String email,
    required String password,
  }) async {
    final preferences = await SharedPreferences.getInstance();
    final account = _decodeAccount(preferences.getString(accountStorageKey));
    if (account == null) {
      throw const AuthStorageException(
        'Nenhuma conta cadastrada foi encontrada.',
      );
    }

    final normalizedEmail = _normalizeEmail(email);
    final suppliedPasswordHash = _hashSecret(password, account.passwordSalt);
    final credentialsAreValid =
        normalizedEmail == account.normalizedEmail &&
        _constantTimeEquals(suppliedPasswordHash, account.passwordHash);
    if (!credentialsAreValid) {
      throw const AuthStorageException('E-mail ou senha incorretos.');
    }

    final sessionWasSaved = await preferences.setBool(sessionStorageKey, true);
    if (!sessionWasSaved) {
      throw const AuthStorageException('Não foi possível iniciar a sessão.');
    }

    return AuthSession(profile: account.profile);
  }

  Future<AuthSession?> restoreSession() async {
    final preferences = await SharedPreferences.getInstance();
    if (preferences.getBool(sessionStorageKey) != true) return null;

    final account = _decodeAccount(preferences.getString(accountStorageKey));
    if (account == null) {
      await preferences.setBool(sessionStorageKey, false);
      return null;
    }

    return AuthSession(profile: account.profile);
  }

  Future<bool> verifyPin(String pin) async {
    final preferences = await SharedPreferences.getInstance();
    if (preferences.getBool(sessionStorageKey) != true) return false;

    final account = _decodeAccount(preferences.getString(accountStorageKey));
    if (account == null) return false;

    try {
      return _constantTimeEquals(
        _hashSecret(pin, account.pinSalt),
        account.pinHash,
      );
    } on FormatException {
      return false;
    }
  }

  Future<void> logout() async {
    final preferences = await SharedPreferences.getInstance();
    final sessionWasSaved = await preferences.setBool(sessionStorageKey, false);
    if (!sessionWasSaved) {
      throw const AuthStorageException('Não foi possível encerrar a sessão.');
    }
  }

  static void _validateRegistration({
    required String guardianName,
    required String childName,
    required int age,
    required String email,
    required String password,
    required String pin,
  }) {
    if (guardianName.isEmpty) {
      throw const AuthStorageException('Informe o nome do responsável.');
    }
    if (childName.isEmpty) {
      throw const AuthStorageException('Informe o nome da criança.');
    }
    if (age < 1 || age > 17) {
      throw const AuthStorageException(
        'A idade da criança deve estar entre 1 e 17 anos.',
      );
    }
    if (!_isValidEmail(email)) {
      throw const AuthStorageException('Informe um e-mail válido.');
    }
    if (password.length < 8) {
      throw const AuthStorageException(
        'A senha deve conter pelo menos 8 caracteres.',
      );
    }
    if (!RegExp(r'^\d{4}$').hasMatch(pin)) {
      throw const AuthStorageException(
        'O PIN deve conter exatamente 4 dígitos.',
      );
    }
  }

  static String _normalizeEmail(String email) => email.trim().toLowerCase();

  static bool _isValidEmail(String email) {
    return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email);
  }

  static String _generateSalt() {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    return base64UrlEncode(bytes);
  }

  static String _hashSecret(String secret, String salt) {
    final saltBytes = base64Url.decode(salt);
    final secretBytes = utf8.encode(secret);
    return sha256.convert([...saltBytes, 0, ...secretBytes]).toString();
  }

  static bool _constantTimeEquals(String first, String second) {
    if (first.length != second.length) return false;

    var difference = 0;
    for (var index = 0; index < first.length; index++) {
      difference |= first.codeUnitAt(index) ^ second.codeUnitAt(index);
    }
    return difference == 0;
  }

  static _StoredAccount? _decodeAccount(String? encodedAccount) {
    if (encodedAccount == null || encodedAccount.trim().isEmpty) return null;

    try {
      final decodedAccount = jsonDecode(encodedAccount);
      if (decodedAccount is! Map) return null;
      return _StoredAccount.fromJson(Map<String, dynamic>.from(decodedAccount));
    } on Object {
      return null;
    }
  }
}

class _StoredAccount {
  const _StoredAccount({
    required this.profile,
    required this.normalizedEmail,
    required this.passwordSalt,
    required this.passwordHash,
    required this.pinSalt,
    required this.pinHash,
  });

  final UserProfile profile;
  final String normalizedEmail;
  final String passwordSalt;
  final String passwordHash;
  final String pinSalt;
  final String pinHash;

  factory _StoredAccount.fromJson(Map<String, dynamic> json) {
    final profileJson = json['profile'];
    final normalizedEmail = json['normalizedEmail'];
    final passwordSalt = json['passwordSalt'];
    final passwordHash = json['passwordHash'];
    final pinSalt = json['pinSalt'];
    final pinHash = json['pinHash'];

    if (profileJson is! Map ||
        normalizedEmail is! String ||
        normalizedEmail.trim().isEmpty ||
        passwordSalt is! String ||
        passwordSalt.isEmpty ||
        passwordHash is! String ||
        passwordHash.isEmpty ||
        pinSalt is! String ||
        pinSalt.isEmpty ||
        pinHash is! String ||
        pinHash.isEmpty) {
      throw const FormatException('Conta armazenada inválida.');
    }

    base64Url.decode(passwordSalt);
    base64Url.decode(pinSalt);

    return _StoredAccount(
      profile: UserProfile.fromJson(Map<String, dynamic>.from(profileJson)),
      normalizedEmail: normalizedEmail.trim().toLowerCase(),
      passwordSalt: passwordSalt,
      passwordHash: passwordHash,
      pinSalt: pinSalt,
      pinHash: pinHash,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'profile': profile.toJson(),
      'normalizedEmail': normalizedEmail,
      'passwordSalt': passwordSalt,
      'passwordHash': passwordHash,
      'pinSalt': pinSalt,
      'pinHash': pinHash,
    };
  }
}
