import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/user_profile.dart';
import '../services/card_usage_storage_service.dart';
import '../services/diary_storage_service.dart';
import '../theme/app_theme.dart';
import '../widgets/lumi_mascot.dart';
import '../widgets/lumi/lumi_controller.dart';
import '../widgets/lumi/lumi_state.dart';
import 'child_report_screen.dart';
import 'diary_history_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({
    required this.cardUsageStorageService,
    required this.profile,
    required this.verifyPin,
    required this.onLogout,
    this.diaryStorageService = const DiaryStorageService(),
    super.key,
  });

  final CardUsageStorageService cardUsageStorageService;
  final UserProfile profile;
  final Future<bool> Function(String pin) verifyPin;
  final Future<void> Function() onLogout;
  final DiaryStorageService diaryStorageService;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

enum _PinFeedback { idle, success, error }

class _ProfileScreenState extends State<ProfileScreen>
    with SingleTickerProviderStateMixin {
  final _pinController = TextEditingController();
  final _pinFocusNode = FocusNode();
  late final AnimationController _shakeController;

  String _pin = '';
  bool _isChecking = false;
  bool _isUnlocked = false;
  _PinFeedback _feedback = _PinFeedback.idle;

  @override
  void initState() {
    super.initState();
    _shakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 440),
    );
  }

  @override
  void dispose() {
    _shakeController.dispose();
    _pinController.dispose();
    _pinFocusNode.dispose();
    super.dispose();
  }

  void _onPinChanged(String value) {
    setState(() {
      _pin = value;
      if (_feedback == _PinFeedback.error) {
        _feedback = _PinFeedback.idle;
      }
    });
  }

  Future<void> _verifyPin() async {
    if (_pin.length != 4 || _isChecking) return;

    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _isChecking = true;
      _feedback = _PinFeedback.idle;
    });

    var accessGranted = false;
    try {
      accessGranted = await widget.verifyPin(_pin);
    } on Object catch (error) {
      debugPrint('Não foi possível verificar o PIN: $error');
    }
    if (!mounted) return;

    if (!accessGranted) {
      HapticFeedback.mediumImpact();
      _pinController.clear();
      setState(() {
        _pin = '';
        _isChecking = false;
        _feedback = _PinFeedback.error;
      });
      _shakeController.forward(from: 0);
      LumiControllerScope.of(context).react(LumiState.no);
      _pinFocusNode.requestFocus();
      return;
    }

    HapticFeedback.selectionClick();
    setState(() {
      _feedback = _PinFeedback.success;
    });
    LumiControllerScope.of(context).react(LumiState.yes);

    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    await Future<void>.delayed(
      reduceMotion ? Duration.zero : const Duration(milliseconds: 720),
    );
    if (!mounted) return;

    _pinController.clear();
    setState(() {
      _pin = '';
      _isChecking = false;
      _isUnlocked = true;
    });
  }

  Future<void> _openDiaryHistory() async {
    FocusManager.instance.primaryFocus?.unfocus();
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (context) =>
            DiaryHistoryScreen(storageService: widget.diaryStorageService),
      ),
    );
  }

  Future<void> _openChildReport() async {
    FocusManager.instance.primaryFocus?.unfocus();
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (context) =>
            ChildReportScreen(storageService: widget.cardUsageStorageService),
      ),
    );
  }

  Future<void> _confirmLogout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        key: const ValueKey('logout-confirmation-dialog'),
        icon: const Icon(Icons.logout_rounded),
        title: const Text('Sair da conta?'),
        content: const Text(
          'Será necessário informar o e-mail e a senha para entrar novamente.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            key: const ValueKey('logout-confirm-button'),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Sair'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      await widget.onLogout();
    }
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    return SafeArea(
      bottom: false,
      child: SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 32),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: AnimatedSwitcher(
              duration: reduceMotion
                  ? Duration.zero
                  : const Duration(milliseconds: 420),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              transitionBuilder: (child, animation) {
                final slide = Tween<Offset>(
                  begin: const Offset(0.06, 0),
                  end: Offset.zero,
                ).animate(animation);
                return FadeTransition(
                  opacity: animation,
                  child: SlideTransition(position: slide, child: child),
                );
              },
              child: _isUnlocked
                  ? _UnlockedProfile(
                      key: const ValueKey('profile-details'),
                      profile: widget.profile,
                      onOpenChildReport: _openChildReport,
                      onOpenHistory: _openDiaryHistory,
                      onLogout: _confirmLogout,
                    )
                  : AnimatedBuilder(
                      key: const ValueKey('profile-pin-gate'),
                      animation: _shakeController,
                      builder: (context, child) {
                        final progress = _shakeController.value;
                        final offset =
                            math.sin(progress * math.pi * 6) *
                            (1 - progress) *
                            12;
                        return Transform.translate(
                          offset: Offset(offset, 0),
                          child: child,
                        );
                      },
                      child: _PinGate(
                        controller: _pinController,
                        focusNode: _pinFocusNode,
                        pinLength: _pin.length,
                        isChecking: _isChecking,
                        feedback: _feedback,
                        onChanged: _onPinChanged,
                        onSubmit: _verifyPin,
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PinGate extends StatelessWidget {
  const _PinGate({
    required this.controller,
    required this.focusNode,
    required this.pinLength,
    required this.isChecking,
    required this.feedback,
    required this.onChanged,
    required this.onSubmit,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final int pinLength;
  final bool isChecking;
  final _PinFeedback feedback;
  final ValueChanged<String> onChanged;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    final canSubmit = pinLength == 4 && !isChecking;

    return Column(
      key: const ValueKey('profile-locked-content'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Align(child: LumiMascot(size: 94)),
        const SizedBox(height: 10),
        Text(
          'Perfil protegido',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.headlineLarge,
        ),
        const SizedBox(height: 8),
        Text(
          'Digite o PIN de 4 dígitos para acessar as informações do perfil.',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyLarge,
        ),
        const SizedBox(height: 22),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(26),
            border: Border.all(color: AppColors.outline),
            boxShadow: const [
              BoxShadow(
                color: Color(0x0D213A5C),
                blurRadius: 18,
                offset: Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                key: const ValueKey('profile-pin-field'),
                controller: controller,
                focusNode: focusNode,
                enabled: !isChecking,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.done,
                obscureText: true,
                obscuringCharacter: '●',
                enableSuggestions: false,
                autocorrect: false,
                maxLength: 4,
                textAlign: TextAlign.center,
                textAlignVertical: TextAlignVertical.center,
                style: const TextStyle(
                  color: AppColors.navy,
                  fontSize: 25,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 14,
                ),
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(4),
                ],
                autofillHints: const [AutofillHints.oneTimeCode],
                scrollPadding: const EdgeInsets.only(bottom: 140),
                onChanged: onChanged,
                onSubmitted: (_) {
                  if (canSubmit) onSubmit();
                },
                decoration: InputDecoration(
                  labelText: 'PIN de acesso',
                  counterText: '',
                  prefixIcon: const Icon(Icons.lock_rounded),
                  suffixIcon: const SizedBox.square(dimension: 48),
                  filled: true,
                  fillColor: AppColors.background,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(18),
                    borderSide: const BorderSide(color: AppColors.outline),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(18),
                    borderSide: BorderSide(
                      color: feedback == _PinFeedback.error
                          ? Colors.red.shade400
                          : AppColors.outline,
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(18),
                    borderSide: BorderSide(
                      color: feedback == _PinFeedback.error
                          ? Colors.red.shade400
                          : AppColors.blue,
                      width: 2,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              _PinFeedbackMessage(feedback: feedback),
              const SizedBox(height: 12),
              SizedBox(
                height: 56,
                child: FilledButton.icon(
                  key: const ValueKey('profile-pin-submit'),
                  onPressed: canSubmit ? onSubmit : null,
                  icon: isChecking
                      ? const SizedBox.square(
                          dimension: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.lock_open_rounded),
                  label: const Text('Acessar perfil'),
                  style: FilledButton.styleFrom(
                    textStyle: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _PinFeedbackMessage extends StatelessWidget {
  const _PinFeedbackMessage({required this.feedback});

  final _PinFeedback feedback;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    return SizedBox(
      height: 30,
      child: AnimatedSwitcher(
        duration: reduceMotion
            ? Duration.zero
            : const Duration(milliseconds: 240),
        transitionBuilder: (child, animation) => ScaleTransition(
          scale: CurvedAnimation(parent: animation, curve: Curves.easeOutBack),
          child: FadeTransition(opacity: animation, child: child),
        ),
        child: switch (feedback) {
          _PinFeedback.idle => const SizedBox(
            key: ValueKey('pin-feedback-idle'),
          ),
          _PinFeedback.success => Semantics(
            key: const ValueKey('profile-access-granted'),
            liveRegion: true,
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.check_circle_rounded, color: Colors.green),
                SizedBox(width: 8),
                Text(
                  'Acesso permitido',
                  style: TextStyle(
                    color: Colors.green,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          _PinFeedback.error => Semantics(
            key: const ValueKey('profile-pin-error'),
            liveRegion: true,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.error_rounded, color: Colors.red.shade600),
                const SizedBox(width: 8),
                Text(
                  'PIN incorreto',
                  style: TextStyle(
                    color: Colors.red.shade700,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        },
      ),
    );
  }
}

class _UnlockedProfile extends StatelessWidget {
  const _UnlockedProfile({
    required this.profile,
    required this.onOpenChildReport,
    required this.onOpenHistory,
    required this.onLogout,
    super.key,
  });

  final UserProfile profile;
  final VoidCallback onOpenChildReport;
  final VoidCallback onOpenHistory;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Align(child: LumiMascot(size: 94)),
        const SizedBox(height: 10),
        Text(
          'Perfil',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.headlineLarge,
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(26),
            border: Border.all(color: AppColors.outline),
            boxShadow: const [
              BoxShadow(
                color: Color(0x0D213A5C),
                blurRadius: 18,
                offset: Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: const BoxDecoration(
                  color: AppColors.sky,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Text(
                  profile.name.substring(0, 1).toUpperCase(),
                  style: const TextStyle(
                    color: AppColors.navy,
                    fontSize: 32,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                profile.name,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 20),
              _ProfileDetail(
                icon: Icons.cake_rounded,
                label: 'Idade',
                value: '${profile.age} anos',
              ),
              const Divider(height: 28),
              _ProfileDetail(
                key: const ValueKey('profile-gender-detail'),
                icon: Icons.person_outline_rounded,
                label: 'Gênero',
                value: profile.gender.label,
              ),
              const Divider(height: 28),
              _ProfileDetail(
                icon: Icons.family_restroom_rounded,
                label: 'Nome do responsável',
                value: profile.guardianName,
              ),
              const Divider(height: 28),
              _ProfileDetail(
                icon: Icons.email_rounded,
                label: 'E-mail',
                value: profile.email,
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        FilledButton.tonalIcon(
          key: const ValueKey('profile-child-report-button'),
          onPressed: onOpenChildReport,
          icon: const Icon(Icons.analytics_rounded),
          label: const Text('Relatório da criança'),
          style: FilledButton.styleFrom(
            foregroundColor: AppColors.navy,
            backgroundColor: AppColors.lavender,
            minimumSize: const Size.fromHeight(54),
            textStyle: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
          ),
        ),
        const SizedBox(height: 10),
        FilledButton.tonalIcon(
          key: const ValueKey('profile-diary-history-button'),
          onPressed: onOpenHistory,
          icon: const Icon(Icons.history_rounded),
          label: const Text('Ver histórico do diário'),
          style: FilledButton.styleFrom(
            foregroundColor: AppColors.navy,
            backgroundColor: AppColors.sky,
            minimumSize: const Size.fromHeight(54),
            textStyle: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
          ),
        ),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          key: const ValueKey('profile-logout-button'),
          onPressed: onLogout,
          icon: const Icon(Icons.logout_rounded),
          label: const Text('Sair da conta'),
          style: OutlinedButton.styleFrom(
            foregroundColor: Colors.red.shade700,
            minimumSize: const Size.fromHeight(52),
            textStyle: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
          ),
        ),
      ],
    );
  }
}

class _ProfileDetail extends StatelessWidget {
  const _ProfileDetail({
    required this.icon,
    required this.label,
    required this.value,
    super.key,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: AppColors.sky,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(icon, color: AppColors.navy, size: 23),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: Theme.of(context).textTheme.bodyMedium),
              const SizedBox(height: 2),
              SelectableText(
                value,
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: AppColors.ink,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
