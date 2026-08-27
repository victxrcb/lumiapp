import 'dart:async';

import 'package:flutter/material.dart';

import 'data/profile_data.dart';
import 'models/auth_session.dart';
import 'screens/app_shell.dart';
import 'screens/login_screen.dart';
import 'screens/onboarding_screen.dart';
import 'services/auth_storage_service.dart';
import 'services/card_audio_player.dart';
import 'services/onboarding_storage_service.dart';
import 'theme/app_theme.dart';
import 'widgets/lumi_mascot.dart';
import 'widgets/lumi/lumi_controller.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(LumiApp(cardAudioPlayer: DeviceCardAudioPlayer()));
}

class LumiApp extends StatefulWidget {
  const LumiApp({
    this.cardAudioPlayer = const SilentCardAudioPlayer(),
    this.authStorageService = const AuthStorageService(),
    this.onboardingStorageService = const OnboardingStorageService(),
    super.key,
  }) : initialSession = null,
       initialAccessPin = null;

  const LumiApp.authenticated({
    this.cardAudioPlayer = const SilentCardAudioPlayer(),
    this.authStorageService = const AuthStorageService(),
    this.onboardingStorageService = const OnboardingStorageService(),
    this.initialSession = ProfileData.session,
    this.initialAccessPin = ProfileData.accessPin,
    super.key,
  });

  final CardAudioPlayer cardAudioPlayer;
  final AuthStorageService authStorageService;
  final OnboardingStorageService onboardingStorageService;
  final AuthSession? initialSession;
  final String? initialAccessPin;

  @override
  State<LumiApp> createState() => _LumiAppState();
}

class _LumiAppState extends State<LumiApp> {
  final _lumiController = LumiController();
  AuthSession? _session;
  late bool _isRestoringSession;
  var _hasCompletedOnboarding = false;
  var _usesInitialAccessPin = false;

  @override
  void initState() {
    super.initState();
    _session = widget.initialSession;
    _usesInitialAccessPin = widget.initialSession != null;
    _hasCompletedOnboarding = widget.initialSession != null;
    _isRestoringSession = widget.initialSession == null;
    if (_isRestoringSession) {
      unawaited(_restoreSession());
    }
  }

  Future<void> _restoreSession() async {
    AuthSession? session;
    var hasCompletedOnboarding = false;
    try {
      final results = await Future.wait<Object?>([
        widget.authStorageService.restoreSession(),
        widget.onboardingStorageService.isCompleted(),
      ]);
      session = results[0] as AuthSession?;
      hasCompletedOnboarding = results[1] as bool;
    } on Object catch (error) {
      debugPrint('Não foi possível restaurar o estado inicial: $error');
    }
    if (!mounted) return;

    setState(() {
      _session = session;
      _hasCompletedOnboarding = hasCompletedOnboarding;
      _isRestoringSession = false;
      _usesInitialAccessPin = false;
    });
  }

  Future<void> _completeOnboarding() async {
    try {
      await widget.onboardingStorageService.markCompleted();
    } on Object catch (error) {
      debugPrint('Não foi possível salvar o onboarding: $error');
    }
    if (!mounted) return;
    setState(() => _hasCompletedOnboarding = true);
  }

  void _handleAuthenticated(AuthSession session) {
    setState(() {
      _session = session;
      _usesInitialAccessPin = false;
    });
  }

  Future<bool> _verifyProfilePin(String pin) {
    if (_usesInitialAccessPin) {
      return Future<bool>.value(pin == widget.initialAccessPin);
    }
    return widget.authStorageService.verifyPin(pin);
  }

  Future<void> _logout() async {
    await widget.authStorageService.logout();
    await widget.cardAudioPlayer.stop();
    if (!mounted) return;

    setState(() {
      _session = null;
      _usesInitialAccessPin = false;
    });
  }

  @override
  void dispose() {
    unawaited(widget.cardAudioPlayer.dispose());
    _lumiController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LumiControllerScope(
      controller: _lumiController,
      child: MaterialApp(
        title: 'LUMI',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        home: _isRestoringSession
            ? const _AuthLoadingScreen()
            : !_hasCompletedOnboarding
            ? OnboardingScreen(onFinished: _completeOnboarding)
            : _session == null
            ? LoginScreen(
                authStorageService: widget.authStorageService,
                onAuthenticated: _handleAuthenticated,
              )
            : AppShell(
                cardAudioPlayer: widget.cardAudioPlayer,
                profile: _session!.profile,
                verifyProfilePin: _verifyProfilePin,
                onLogout: _logout,
              ),
      ),
    );
  }
}

class _AuthLoadingScreen extends StatelessWidget {
  const _AuthLoadingScreen();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: SafeArea(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              LumiMascot(size: 108),
              SizedBox(height: 20),
              CircularProgressIndicator(),
            ],
          ),
        ),
      ),
    );
  }
}
