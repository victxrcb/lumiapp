import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/auth_session.dart';
import '../models/user_profile.dart';
import '../services/auth_storage_service.dart';
import '../theme/app_theme.dart';
import '../widgets/lumi_mascot.dart';
import '../widgets/lumi/lumi_controller.dart';
import '../widgets/lumi/lumi_state.dart';

enum _AuthMode { login, signup }

class LoginScreen extends StatefulWidget {
  const LoginScreen({
    required this.authStorageService,
    required this.onAuthenticated,
    super.key,
  });

  final AuthStorageService authStorageService;
  final ValueChanged<AuthSession> onAuthenticated;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _loginFormKey = GlobalKey<FormState>();
  final _signupFormKey = GlobalKey<FormState>();

  final _loginEmailController = TextEditingController();
  final _loginPasswordController = TextEditingController();

  final _guardianNameController = TextEditingController();
  final _childNameController = TextEditingController();
  final _childAgeController = TextEditingController();
  final _signupPinController = TextEditingController();
  final _signupPinConfirmationController = TextEditingController();
  final _signupEmailController = TextEditingController();
  final _signupPasswordController = TextEditingController();
  final _signupPasswordConfirmationController = TextEditingController();

  _AuthMode _mode = _AuthMode.login;
  ChildGender? _selectedGender;
  String? _errorMessage;
  bool _isLoading = false;
  bool _hasGreeted = false;
  bool _obscureLoginPassword = true;
  bool _obscureSignupPin = true;
  bool _obscureSignupPinConfirmation = true;
  bool _obscureSignupPassword = true;
  bool _obscureSignupPasswordConfirmation = true;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_hasGreeted) return;
    _hasGreeted = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _react(LumiState.hello);
    });
  }

  @override
  void dispose() {
    _loginEmailController.dispose();
    _loginPasswordController.dispose();
    _guardianNameController.dispose();
    _childNameController.dispose();
    _childAgeController.dispose();
    _signupPinController.dispose();
    _signupPinConfirmationController.dispose();
    _signupEmailController.dispose();
    _signupPasswordController.dispose();
    _signupPasswordConfirmationController.dispose();
    super.dispose();
  }

  void _react(LumiState state) {
    LumiControllerScope.maybeOf(context)?.react(state);
  }

  void _selectMode(_AuthMode mode) {
    if (_isLoading || mode == _mode) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _mode = mode;
      _errorMessage = null;
    });
    _react(LumiState.hello);
  }

  void _clearError(String _) {
    if (_errorMessage == null) return;
    setState(() => _errorMessage = null);
  }

  void _showValidationError() {
    setState(() {
      _errorMessage = 'Confira os campos destacados e tente novamente.';
    });
    _react(LumiState.no);
  }

  void _showAuthError(String message) {
    if (!mounted) return;
    setState(() {
      _isLoading = false;
      _errorMessage = message;
    });
    _react(LumiState.no);
  }

  void _completeAuthentication(AuthSession session) {
    if (!mounted) return;
    setState(() {
      _isLoading = false;
      _errorMessage = null;
    });
    _react(LumiState.yes);
    widget.onAuthenticated(session);
  }

  Future<void> _submitLogin() async {
    if (_isLoading) return;
    final isValid = _loginFormKey.currentState?.validate() ?? false;
    if (!isValid) {
      _showValidationError();
      return;
    }

    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final session = await widget.authStorageService.login(
        email: _loginEmailController.text.trim(),
        password: _loginPasswordController.text,
      );
      _completeAuthentication(session);
    } on AuthStorageException catch (error) {
      _showAuthError(error.message);
    } on Object {
      _showAuthError('Não foi possível entrar agora. Tente novamente.');
    }
  }

  Future<void> _submitSignup() async {
    if (_isLoading) return;
    final isValid = _signupFormKey.currentState?.validate() ?? false;
    if (!isValid) {
      _showValidationError();
      return;
    }

    final gender = _selectedGender;
    final age = int.tryParse(_childAgeController.text);
    if (gender == null || age == null) {
      _showValidationError();
      return;
    }

    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final session = await widget.authStorageService.register(
        AuthRegistration(
          guardianName: _guardianNameController.text.trim(),
          childName: _childNameController.text.trim(),
          age: age,
          gender: gender,
          email: _signupEmailController.text.trim(),
          password: _signupPasswordController.text,
          pin: _signupPinController.text,
        ),
      );
      _completeAuthentication(session);
    } on AuthStorageException catch (error) {
      _showAuthError(error.message);
    } on Object {
      _showAuthError('Não foi possível criar a conta. Tente novamente.');
    }
  }

  String? _requiredNameValidator(String? value, String fieldName) {
    final name = value?.trim() ?? '';
    if (name.isEmpty) return 'Informe $fieldName.';
    if (name.length < 2) return 'Digite pelo menos 2 caracteres.';
    return null;
  }

  String? _emailValidator(String? value) {
    final email = value?.trim() ?? '';
    if (email.isEmpty) return 'Informe o e-mail.';
    final emailPattern = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');
    if (!emailPattern.hasMatch(email)) return 'Digite um e-mail válido.';
    return null;
  }

  String? _loginPasswordValidator(String? value) {
    if (value == null || value.isEmpty) return 'Informe a senha.';
    return null;
  }

  String? _ageValidator(String? value) {
    final age = int.tryParse(value ?? '');
    if (age == null) return 'Informe a idade da criança.';
    if (age < 1 || age > 17) return 'A idade deve estar entre 1 e 17 anos.';
    return null;
  }

  String? _pinValidator(String? value) {
    if (value == null || !RegExp(r'^\d{4}$').hasMatch(value)) {
      return 'O PIN deve ter 4 números.';
    }
    return null;
  }

  String? _pinConfirmationValidator(String? value) {
    final formatError = _pinValidator(value);
    if (formatError != null) return formatError;
    if (value != _signupPinController.text) return 'Os PINs não coincidem.';
    return null;
  }

  String? _signupPasswordValidator(String? value) {
    if (value == null || value.isEmpty) return 'Informe a senha.';
    if (value.length < 8) return 'Use pelo menos 8 caracteres.';
    return null;
  }

  String? _passwordConfirmationValidator(String? value) {
    final formatError = _signupPasswordValidator(value);
    if (formatError != null) return formatError;
    if (value != _signupPasswordController.text) {
      return 'As senhas não coincidem.';
    }
    return null;
  }

  InputDecoration _fieldDecoration({
    required String label,
    required IconData icon,
    Widget? suffixIcon,
    String? helperText,
  }) {
    return InputDecoration(
      labelText: label,
      helperText: helperText,
      helperMaxLines: 2,
      errorMaxLines: 2,
      prefixIcon: Icon(icon),
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: AppColors.background,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: AppColors.outline),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: AppColors.outline),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: AppColors.blue, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: BorderSide(color: Colors.red.shade400),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: BorderSide(color: Colors.red.shade500, width: 2),
      ),
    );
  }

  Widget _passwordVisibilityButton({
    required bool obscureText,
    required VoidCallback onPressed,
    required Key key,
  }) {
    return IconButton(
      key: key,
      onPressed: _isLoading ? null : onPressed,
      tooltip: obscureText ? 'Mostrar senha' : 'Ocultar senha',
      icon: Icon(
        obscureText ? Icons.visibility_rounded : Icons.visibility_off_rounded,
      ),
    );
  }

  Widget _pinVisibilityButton({
    required bool obscureText,
    required VoidCallback onPressed,
    required Key key,
  }) {
    return IconButton(
      key: key,
      onPressed: _isLoading ? null : onPressed,
      tooltip: obscureText ? 'Mostrar PIN' : 'Ocultar PIN',
      icon: Icon(
        obscureText ? Icons.visibility_rounded : Icons.visibility_off_rounded,
      ),
    );
  }

  Widget _buildLoginForm() {
    return KeyedSubtree(
      key: const ValueKey('login-form'),
      child: AutofillGroup(
        child: Form(
          key: _loginFormKey,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Acesse sua conta',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 4),
              Text(
                'Entre para acompanhar a criança com carinho e segurança.',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 20),
              TextFormField(
                key: const ValueKey('login-email-field'),
                controller: _loginEmailController,
                enabled: !_isLoading,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autofillHints: const [
                  AutofillHints.username,
                  AutofillHints.email,
                ],
                autocorrect: false,
                enableSuggestions: false,
                scrollPadding: const EdgeInsets.only(bottom: 160),
                onChanged: _clearError,
                validator: _emailValidator,
                decoration: _fieldDecoration(
                  label: 'E-mail',
                  icon: Icons.email_rounded,
                ),
              ),
              const SizedBox(height: 14),
              TextFormField(
                key: const ValueKey('login-password-field'),
                controller: _loginPasswordController,
                enabled: !_isLoading,
                obscureText: _obscureLoginPassword,
                obscuringCharacter: '●',
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.password],
                autocorrect: false,
                enableSuggestions: false,
                scrollPadding: const EdgeInsets.only(bottom: 160),
                onChanged: _clearError,
                onFieldSubmitted: (_) {
                  if (!_isLoading) _submitLogin();
                },
                validator: _loginPasswordValidator,
                decoration: _fieldDecoration(
                  label: 'Senha',
                  icon: Icons.lock_rounded,
                  suffixIcon: _passwordVisibilityButton(
                    key: const ValueKey('login-password-visibility'),
                    obscureText: _obscureLoginPassword,
                    onPressed: () {
                      setState(() {
                        _obscureLoginPassword = !_obscureLoginPassword;
                      });
                    },
                  ),
                ),
              ),
              const SizedBox(height: 16),
              _AuthError(message: _errorMessage),
              if (_errorMessage != null) const SizedBox(height: 16),
              _SubmitButton(
                buttonKey: const ValueKey('login-submit'),
                isLoading: _isLoading,
                idleLabel: 'Entrar',
                loadingLabel: 'Entrando...',
                icon: Icons.login_rounded,
                onPressed: _submitLogin,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSignupForm() {
    return KeyedSubtree(
      key: const ValueKey('signup-form'),
      child: AutofillGroup(
        child: Form(
          key: _signupFormKey,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Crie sua conta',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 4),
              const SizedBox(height: 22),
              const _FormSectionTitle(
                icon: Icons.family_restroom_rounded,
                title: 'Dados da família',
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const ValueKey('signup-guardian-name-field'),
                controller: _guardianNameController,
                enabled: !_isLoading,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.name],
                scrollPadding: const EdgeInsets.only(bottom: 160),
                onChanged: _clearError,
                validator: (value) =>
                    _requiredNameValidator(value, 'o nome do responsável'),
                decoration: _fieldDecoration(
                  label: 'Nome do responsável',
                  icon: Icons.person_rounded,
                ),
              ),
              const SizedBox(height: 14),
              TextFormField(
                key: const ValueKey('signup-child-name-field'),
                controller: _childNameController,
                enabled: !_isLoading,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                scrollPadding: const EdgeInsets.only(bottom: 160),
                onChanged: _clearError,
                validator: (value) =>
                    _requiredNameValidator(value, 'o nome da criança'),
                decoration: _fieldDecoration(
                  label: 'Nome da criança',
                  icon: Icons.child_care_rounded,
                ),
              ),
              const SizedBox(height: 14),
              TextFormField(
                key: const ValueKey('signup-child-age-field'),
                controller: _childAgeController,
                enabled: !_isLoading,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.next,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(2),
                ],
                scrollPadding: const EdgeInsets.only(bottom: 160),
                onChanged: _clearError,
                validator: _ageValidator,
                decoration: _fieldDecoration(
                  label: 'Idade da criança',
                  icon: Icons.cake_rounded,
                ),
              ),
              const SizedBox(height: 14),
              FormField<ChildGender>(
                key: const ValueKey('signup-gender-field'),
                initialValue: _selectedGender,
                validator: (gender) =>
                    gender == null ? 'Escolha Menino ou Menina.' : null,
                builder: (field) {
                  void selectGender(ChildGender gender) {
                    if (_isLoading) return;
                    HapticFeedback.selectionClick();
                    field.didChange(gender);
                    if (_selectedGender != gender || _errorMessage != null) {
                      setState(() {
                        _selectedGender = gender;
                        _errorMessage = null;
                      });
                    }
                  }

                  return Semantics(
                    container: true,
                    label: 'Gênero da criança',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Gênero da criança',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Escolha uma opção:',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: _GenderOption(
                                key: const ValueKey('signup-gender-boy'),
                                label: 'Menino',
                                icon: Icons.boy_rounded,
                                selected: field.value == ChildGender.male,
                                backgroundColor: AppColors.sky,
                                selectedColor: AppColors.blue,
                                enabled: !_isLoading,
                                onTap: () => selectGender(ChildGender.male),
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: _GenderOption(
                                key: const ValueKey('signup-gender-girl'),
                                label: 'Menina',
                                icon: Icons.girl_rounded,
                                selected: field.value == ChildGender.female,
                                backgroundColor: AppColors.pinkSoft,
                                selectedColor: AppColors.pink,
                                enabled: !_isLoading,
                                onTap: () => selectGender(ChildGender.female),
                              ),
                            ),
                          ],
                        ),
                        if (field.errorText != null) ...[
                          const SizedBox(height: 8),
                          Text(
                            field.errorText!,
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.error,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ],
                    ),
                  );
                },
              ),
              const SizedBox(height: 22),
              const _FormSectionTitle(
                icon: Icons.shield_rounded,
                title: 'Proteção do perfil',
              ),
              const SizedBox(height: 4),
              Text(
                'O PIN de 4 números protege os relatórios e dados do responsável.',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const ValueKey('signup-pin-field'),
                controller: _signupPinController,
                enabled: !_isLoading,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.next,
                obscureText: _obscureSignupPin,
                obscuringCharacter: '●',
                maxLength: 4,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(4),
                ],
                autocorrect: false,
                enableSuggestions: false,
                scrollPadding: const EdgeInsets.only(bottom: 160),
                onChanged: _clearError,
                validator: _pinValidator,
                decoration: _fieldDecoration(
                  label: 'PIN do perfil',
                  icon: Icons.pin_rounded,
                  suffixIcon: _pinVisibilityButton(
                    key: const ValueKey('signup-pin-visibility'),
                    obscureText: _obscureSignupPin,
                    onPressed: () {
                      setState(() {
                        _obscureSignupPin = !_obscureSignupPin;
                      });
                    },
                  ),
                ).copyWith(counterText: ''),
              ),
              const SizedBox(height: 14),
              TextFormField(
                key: const ValueKey('signup-pin-confirmation-field'),
                controller: _signupPinConfirmationController,
                enabled: !_isLoading,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.next,
                obscureText: _obscureSignupPinConfirmation,
                obscuringCharacter: '●',
                maxLength: 4,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(4),
                ],
                autocorrect: false,
                enableSuggestions: false,
                scrollPadding: const EdgeInsets.only(bottom: 160),
                onChanged: _clearError,
                validator: _pinConfirmationValidator,
                decoration: _fieldDecoration(
                  label: 'Confirmar PIN',
                  icon: Icons.lock_outline_rounded,
                  suffixIcon: _pinVisibilityButton(
                    key: const ValueKey('signup-pin-confirmation-visibility'),
                    obscureText: _obscureSignupPinConfirmation,
                    onPressed: () {
                      setState(() {
                        _obscureSignupPinConfirmation =
                            !_obscureSignupPinConfirmation;
                      });
                    },
                  ),
                ).copyWith(counterText: ''),
              ),
              const SizedBox(height: 22),
              const _FormSectionTitle(
                icon: Icons.key_rounded,
                title: 'Dados de acesso',
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const ValueKey('signup-email-field'),
                controller: _signupEmailController,
                enabled: !_isLoading,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autofillHints: const [
                  AutofillHints.newUsername,
                  AutofillHints.email,
                ],
                autocorrect: false,
                enableSuggestions: false,
                scrollPadding: const EdgeInsets.only(bottom: 160),
                onChanged: _clearError,
                validator: _emailValidator,
                decoration: _fieldDecoration(
                  label: 'E-mail',
                  icon: Icons.email_rounded,
                ),
              ),
              const SizedBox(height: 14),
              TextFormField(
                key: const ValueKey('signup-password-field'),
                controller: _signupPasswordController,
                enabled: !_isLoading,
                obscureText: _obscureSignupPassword,
                obscuringCharacter: '●',
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.newPassword],
                autocorrect: false,
                enableSuggestions: false,
                scrollPadding: const EdgeInsets.only(bottom: 160),
                onChanged: _clearError,
                validator: _signupPasswordValidator,
                decoration: _fieldDecoration(
                  label: 'Senha',
                  icon: Icons.lock_rounded,
                  helperText: 'Use pelo menos 8 caracteres.',
                  suffixIcon: _passwordVisibilityButton(
                    key: const ValueKey('signup-password-visibility'),
                    obscureText: _obscureSignupPassword,
                    onPressed: () {
                      setState(() {
                        _obscureSignupPassword = !_obscureSignupPassword;
                      });
                    },
                  ),
                ),
              ),
              const SizedBox(height: 14),
              TextFormField(
                key: const ValueKey('signup-password-confirmation-field'),
                controller: _signupPasswordConfirmationController,
                enabled: !_isLoading,
                obscureText: _obscureSignupPasswordConfirmation,
                obscuringCharacter: '●',
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.newPassword],
                autocorrect: false,
                enableSuggestions: false,
                scrollPadding: const EdgeInsets.only(bottom: 160),
                onChanged: _clearError,
                onFieldSubmitted: (_) {
                  if (!_isLoading) _submitSignup();
                },
                validator: _passwordConfirmationValidator,
                decoration: _fieldDecoration(
                  label: 'Confirmar senha',
                  icon: Icons.lock_outline_rounded,
                  suffixIcon: _passwordVisibilityButton(
                    key: const ValueKey(
                      'signup-password-confirmation-visibility',
                    ),
                    obscureText: _obscureSignupPasswordConfirmation,
                    onPressed: () {
                      setState(() {
                        _obscureSignupPasswordConfirmation =
                            !_obscureSignupPasswordConfirmation;
                      });
                    },
                  ),
                ),
              ),
              const SizedBox(height: 16),
              _AuthError(message: _errorMessage),
              if (_errorMessage != null) const SizedBox(height: 16),
              _SubmitButton(
                buttonKey: const ValueKey('signup-submit'),
                isLoading: _isLoading,
                idleLabel: 'Criar conta',
                loadingLabel: 'Criando conta...',
                icon: Icons.person_add_rounded,
                onPressed: _submitSignup,
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final screenWidth = MediaQuery.sizeOf(context).width;
    final compact = screenWidth < 360;
    final animationDuration = reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 320);

    return Scaffold(
      key: const ValueKey('auth-screen'),
      body: SafeArea(
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: EdgeInsets.fromLTRB(
            compact ? 16 : 20,
            18,
            compact ? 16 : 20,
            32,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Align(
                    child: Container(
                      width: compact ? 112 : 128,
                      height: compact ? 112 : 128,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: AppColors.sky,
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColors.cyan, width: 2),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x16213A5C),
                            blurRadius: 24,
                            offset: Offset(0, 8),
                          ),
                        ],
                      ),
                      child: LumiMascot(size: compact ? 88 : 102),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Bem-vindo ao LUMI',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineLarge,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Um espaço seguro para comunicar, cuidar e acompanhar.',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 22),
                  _AuthModeSelector(
                    mode: _mode,
                    duration: animationDuration,
                    onLoginTap: () => _selectMode(_AuthMode.login),
                    onSignupTap: () => _selectMode(_AuthMode.signup),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: EdgeInsets.all(compact ? 16 : 20),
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
                    child: ClipRect(
                      child: TweenAnimationBuilder<double>(
                        key: ValueKey('auth-panel-${_mode.name}'),
                        duration: animationDuration,
                        curve: Curves.easeInOutCubic,
                        tween: Tween(begin: 0, end: 1),
                        child: _mode == _AuthMode.login
                            ? Container(
                                key: const ValueKey('login-panel'),
                                child: _buildLoginForm(),
                              )
                            : Container(
                                key: const ValueKey('signup-panel'),
                                child: _buildSignupForm(),
                              ),
                        builder: (context, value, child) {
                          final horizontalOffset =
                              (_mode == _AuthMode.login ? -28.0 : 28.0) *
                              (1 - value);
                          return Transform.translate(
                            offset: Offset(horizontalOffset, 0),
                            child: child,
                          );
                        },
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AuthModeSelector extends StatelessWidget {
  const _AuthModeSelector({
    required this.mode,
    required this.duration,
    required this.onLoginTap,
    required this.onSignupTap,
  });

  final _AuthMode mode;
  final Duration duration;
  final VoidCallback onLoginTap;
  final VoidCallback onSignupTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 56,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.outline),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          AnimatedAlign(
            key: const ValueKey('auth-tab-indicator'),
            duration: duration,
            curve: Curves.easeInOutCubic,
            alignment: mode == _AuthMode.login
                ? Alignment.centerLeft
                : Alignment.centerRight,
            child: FractionallySizedBox(
              widthFactor: 0.5,
              heightFactor: 1,
              child: DecoratedBox(
                key: const ValueKey('auth-tab-indicator-pill'),
                decoration: BoxDecoration(
                  color: AppColors.blue,
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x303B82C4),
                      blurRadius: 10,
                      offset: Offset(0, 3),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Row(
            children: [
              Expanded(
                child: _AuthTab(
                  key: const ValueKey('auth-login-tab'),
                  label: 'Entrar',
                  selected: mode == _AuthMode.login,
                  duration: duration,
                  onTap: onLoginTap,
                ),
              ),
              Expanded(
                child: _AuthTab(
                  key: const ValueKey('auth-signup-tab'),
                  label: 'Cadastrar',
                  selected: mode == _AuthMode.signup,
                  duration: duration,
                  onTap: onSignupTap,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AuthTab extends StatelessWidget {
  const _AuthTab({
    required this.label,
    required this.selected,
    required this.duration,
    required this.onTap,
    super.key,
  });

  final String label;
  final bool selected;
  final Duration duration;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            constraints: const BoxConstraints(minHeight: 48),
            alignment: Alignment.center,
            child: AnimatedDefaultTextStyle(
              duration: duration,
              curve: Curves.easeInOutCubic,
              style: TextStyle(
                color: selected ? Colors.white : AppColors.muted,
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
              child: Text(label),
            ),
          ),
        ),
      ),
    );
  }
}

class _GenderOption extends StatelessWidget {
  const _GenderOption({
    required this.label,
    required this.icon,
    required this.selected,
    required this.backgroundColor,
    required this.selectedColor,
    required this.enabled,
    required this.onTap,
    super.key,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final Color backgroundColor;
  final Color selectedColor;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final duration = reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 220);

    return Semantics(
      button: true,
      selected: selected,
      enabled: enabled,
      label: label,
      excludeSemantics: true,
      child: AnimatedOpacity(
        duration: duration,
        opacity: enabled ? 1 : 0.55,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: enabled ? onTap : null,
            borderRadius: BorderRadius.circular(18),
            child: Padding(
              padding: const EdgeInsets.all(2),
              child: Column(
                children: [
                  AnimatedContainer(
                    duration: duration,
                    curve: Curves.easeOutCubic,
                    width: double.infinity,
                    height: 64,
                    decoration: BoxDecoration(
                      color: selected ? selectedColor : backgroundColor,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: selected ? selectedColor : AppColors.outline,
                        width: selected ? 2 : 1,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: selected
                              ? selectedColor.withValues(alpha: 0.24)
                              : AppColors.navy.withValues(alpha: 0.08),
                          blurRadius: selected ? 14 : 8,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: AnimatedScale(
                      duration: duration,
                      scale: selected ? 1.12 : 1,
                      child: Icon(
                        icon,
                        color: selected ? Colors.white : AppColors.navy,
                        size: 34,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  AnimatedDefaultTextStyle(
                    duration: duration,
                    style: TextStyle(
                      color: selected ? selectedColor : AppColors.ink,
                      fontSize: 15,
                      fontWeight: selected ? FontWeight.w800 : FontWeight.w700,
                    ),
                    child: Text(label),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FormSectionTitle extends StatelessWidget {
  const _FormSectionTitle({required this.icon, required this.title});

  final IconData icon;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: AppColors.sky,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: AppColors.navy, size: 20),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(title, style: Theme.of(context).textTheme.titleMedium),
        ),
      ],
    );
  }
}

class _AuthError extends StatelessWidget {
  const _AuthError({required this.message});

  final String? message;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return AnimatedSwitcher(
      duration: reduceMotion
          ? Duration.zero
          : const Duration(milliseconds: 220),
      child: message == null
          ? const SizedBox.shrink(key: ValueKey('auth-error-empty'))
          : Semantics(
              key: const ValueKey('auth-error'),
              liveRegion: true,
              container: true,
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.red.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.red.shade200),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.error_outline_rounded,
                      color: Colors.red.shade700,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        message!,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Colors.red.shade800,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}

class _SubmitButton extends StatelessWidget {
  const _SubmitButton({
    required this.buttonKey,
    required this.isLoading,
    required this.idleLabel,
    required this.loadingLabel,
    required this.icon,
    required this.onPressed,
  });

  final Key buttonKey;
  final bool isLoading;
  final String idleLabel;
  final String loadingLabel;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 56,
      child: FilledButton.icon(
        key: buttonKey,
        onPressed: isLoading ? null : onPressed,
        icon: isLoading
            ? const SizedBox.square(
                dimension: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: Colors.white,
                ),
              )
            : Icon(icon),
        label: Text(isLoading ? loadingLabel : idleLabel),
        style: FilledButton.styleFrom(
          textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
        ),
      ),
    );
  }
}
