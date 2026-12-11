import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/navigation/app_shell.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/state/eko_app_state.dart';
import '../../../../core/theme/eko_colors.dart';
import '../../../../core/theme/eko_theme.dart';
import '../../../../core/widgets/eko_widgets.dart';

/// Pantalla de inicio de sesión de EKO+.
/// Replica fielmente la estética limpia de la vista web móvil (`LoginView.tsx`).
class LoginScreen extends StatefulWidget {
  const LoginScreen({
    super.key,
    required this.appState,
    this.isDarkMode = false,
    this.onToggleTheme,
    this.initialMessage,
  });

  final EkoAppState appState;
  final bool isDarkMode;
  final VoidCallback? onToggleTheme;
  final String? initialMessage;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  String? _emailError;
  String? _passwordError;
  EkoBannerKind? _bannerKind;
  String? _bannerMessage;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    if (widget.initialMessage != null) {
      _bannerKind = EkoBannerKind.info;
      _bannerMessage = widget.initialMessage;
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    String? nextEmailError;
    String? nextPasswordError;

    if (email.isEmpty) {
      nextEmailError = 'Ingresa tu correo';
    }
    if (password.isEmpty) {
      nextPasswordError = 'Ingresa tu contraseña';
    }

    if (nextEmailError != null || nextPasswordError != null) {
      setState(() {
        _emailError = nextEmailError;
        _passwordError = nextPasswordError;
        _bannerKind = null;
        _bannerMessage = null;
      });
      return;
    }

    final validEmail = RegExp(r'^\S+@\S+\.\S+$').hasMatch(email);
    if (!validEmail) {
      setState(() {
        _emailError = null;
        _passwordError = null;
        _bannerKind = EkoBannerKind.error;
        _bannerMessage = 'Correo o contraseña incorrectos';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _emailError = null;
      _passwordError = null;
      _bannerKind = null;
      _bannerMessage = null;
    });
    try {
      await widget.appState.signIn(email, password);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _bannerKind = EkoBannerKind.error;
        _bannerMessage = error.message;
        _isLoading = false;
      });
      return;
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _bannerKind = EkoBannerKind.error;
        _bannerMessage = 'No se pudo iniciar sesión: $error';
        _isLoading = false;
      });
      return;
    }

    if (!mounted) return;

    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => AppShellScreen(
          appState: widget.appState,
          isDarkMode: widget.isDarkMode,
          onToggleTheme: widget.onToggleTheme ?? () {},
        ),
      ),
    );
  }

  Future<void> _openForgotPasswordSheet() async {
    final resetCodeController = TextEditingController();
    final newPasswordController = TextEditingController();
    final confirmPasswordController = TextEditingController();
    var isBusy = false;
    var step = 1;
    String? emailError;
    String? codeError;
    String? newPasswordError;
    String? confirmPasswordError;
    String? feedback;

    Future<void> requestCode(
      StateSetter setSheetState,
      BuildContext sheetContext,
    ) async {
      final email = _emailController.text.trim();
      final validEmail = RegExp(r'^\S+@\S+\.\S+$').hasMatch(email);
      if (!validEmail) {
        setSheetState(() {
          emailError = 'Ingresa un correo válido';
          feedback = null;
        });
        return;
      }

      setSheetState(() {
        isBusy = true;
        emailError = null;
        feedback = null;
      });
      try {
        final result = await widget.appState.requestPasswordReset(email);
        setSheetState(() {
          step = 2;
          feedback = result['message']?.toString() ??
              'Si el correo está registrado, recibirás un código de 6 dígitos.';
        });
      } on ApiException catch (error) {
        if (sheetContext.mounted) {
          setSheetState(() => feedback = error.message);
        }
      } finally {
        if (sheetContext.mounted) {
          setSheetState(() => isBusy = false);
        }
      }
    }

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(EkoRadius.modal),
        ),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            final theme = Theme.of(sheetContext);
            return SafeArea(
              top: false,
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  24,
                  16,
                  24,
                  24 + MediaQuery.viewInsetsOf(sheetContext).bottom,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: theme.colorScheme.outline,
                          borderRadius: BorderRadius.circular(EkoRadius.pill),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            'Recuperar contraseña',
                            style: theme.textTheme.titleLarge,
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.of(sheetContext).pop(),
                          icon: const Icon(Icons.close_rounded, size: 20),
                          color: theme.colorScheme.onSurfaceVariant,
                          style: IconButton.styleFrom(
                            backgroundColor:
                                theme.colorScheme.surfaceContainerHighest,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(EkoRadius.sm),
                              side:
                                  BorderSide(color: theme.colorScheme.outline),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      step == 1
                          ? 'Ingresa tu correo para recibir un código de 6 dígitos.'
                          : 'Revisa tu correo y completa la información para cambiar tu contraseña.',
                      style: theme.textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        _PasswordStepIndicator(
                          number: 1,
                          label: 'Correo',
                          active: step == 1,
                          completed: step > 1,
                        ),
                        Expanded(
                          child: Container(
                            height: 1,
                            color: step > 1
                                ? EkoColors.primary
                                : theme.colorScheme.outlineVariant,
                          ),
                        ),
                        _PasswordStepIndicator(
                          number: 2,
                          label: 'Código',
                          active: step == 2,
                          completed: false,
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 220),
                      child: step == 1
                          ? _PasswordRequestStep(
                              emailController: _emailController,
                              emailError: emailError,
                              isBusy: isBusy,
                              onSubmit: () =>
                                  requestCode(setSheetState, sheetContext),
                              onEmailChanged: () {
                                if (emailError != null) {
                                  setSheetState(() => emailError = null);
                                }
                              },
                            )
                          : _PasswordResetStep(
                              email: _emailController.text.trim(),
                              codeController: resetCodeController,
                              newPasswordController: newPasswordController,
                              confirmPasswordController:
                                  confirmPasswordController,
                              codeError: codeError,
                              newPasswordError: newPasswordError,
                              confirmPasswordError: confirmPasswordError,
                              isBusy: isBusy,
                              onCodeChanged: () {
                                if (codeError != null) {
                                  setSheetState(() => codeError = null);
                                }
                              },
                              onNewPasswordChanged: () {
                                if (newPasswordError != null ||
                                    confirmPasswordError != null) {
                                  setSheetState(() {
                                    newPasswordError = null;
                                    confirmPasswordError = null;
                                  });
                                }
                              },
                              onConfirmPasswordChanged: () {
                                if (confirmPasswordError != null) {
                                  setSheetState(
                                    () => confirmPasswordError = null,
                                  );
                                }
                              },
                              onReset: () async {
                                final code = resetCodeController.text.trim();
                                final password = newPasswordController.text;
                                final confirmation =
                                    confirmPasswordController.text;
                                final nextCodeError =
                                    RegExp(r'^\d{6}$').hasMatch(code)
                                        ? null
                                        : 'Ingresa el código de 6 dígitos';
                                final nextPasswordError = password.length < 6
                                    ? 'La contraseña debe tener al menos 6 caracteres'
                                    : null;
                                final nextConfirmationError =
                                    confirmation != password
                                        ? 'Las contraseñas no coinciden'
                                        : null;

                                if (nextCodeError != null ||
                                    nextPasswordError != null ||
                                    nextConfirmationError != null) {
                                  setSheetState(() {
                                    codeError = nextCodeError;
                                    newPasswordError = nextPasswordError;
                                    confirmPasswordError =
                                        nextConfirmationError;
                                    feedback = null;
                                  });
                                  return;
                                }

                                setSheetState(() {
                                  isBusy = true;
                                  feedback = null;
                                });
                                try {
                                  await widget.appState.resetPassword(
                                    email: _emailController.text.trim(),
                                    token: code,
                                    newPassword: password,
                                    confirmPassword: confirmation,
                                  );
                                  if (sheetContext.mounted) {
                                    Navigator.of(sheetContext).pop();
                                    widget.appState.recordSuccessfulAction(
                                      'Contraseña restablecida correctamente.',
                                    );
                                    showEkoToast(
                                      context,
                                      'Contraseña restablecida correctamente.',
                                      kind: EkoToastKind.success,
                                    );
                                  }
                                } on ApiException catch (error) {
                                  if (sheetContext.mounted) {
                                    setSheetState(
                                      () => feedback = error.message,
                                    );
                                  }
                                } finally {
                                  if (sheetContext.mounted) {
                                    setSheetState(() => isBusy = false);
                                  }
                                }
                              },
                              onResend: () =>
                                  requestCode(setSheetState, sheetContext),
                              onBack: () {
                                setSheetState(() {
                                  step = 1;
                                  feedback = null;
                                  codeError = null;
                                  newPasswordError = null;
                                  confirmPasswordError = null;
                                });
                              },
                            ),
                    ),
                    if (feedback != null) ...[
                      const SizedBox(height: 10),
                      Text(
                        feedback!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.primary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            );
          },
        );
      },
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      resetCodeController.dispose();
      newPasswordController.dispose();
      confirmPasswordController.dispose();
    });
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? EkoColors.darkBackground : EkoColors.background,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight:
                      (constraints.maxHeight - 48).clamp(0, double.infinity),
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 380),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Logo alineado a la izquierda, igual que en la vista móvil web
                        const Align(
                          alignment: Alignment.centerLeft,
                          child: EkoLogo(size: 112),
                        ),
                        const SizedBox(height: 22),

                        // Título principal
                        Text(
                          'Iniciar sesión',
                          style: textTheme.headlineLarge?.copyWith(
                            fontSize: 26,
                            fontWeight: FontWeight.w700,
                            color: isDark
                                ? EkoColors.darkTextPrimary
                                : EkoColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 18),

                        if (_bannerKind != null && _bannerMessage != null) ...[
                          EkoBanner(
                            kind: _bannerKind!,
                            message: _bannerMessage!,
                          ),
                          const SizedBox(height: 16),
                        ],

                        // Campo correo electrónico
                        EkoFormField(
                          label: 'Correo electrónico',
                          controller: _emailController,
                          placeholder: 'correo@ekoplus.co',
                          errorText: _emailError,
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.next,
                          onChanged: (_) {
                            if (_emailError != null || _bannerMessage != null) {
                              setState(() {
                                _emailError = null;
                                _bannerKind = null;
                                _bannerMessage = null;
                              });
                            }
                          },
                        ),
                        const SizedBox(height: 16),

                        // Campo contraseña
                        EkoPasswordField(
                          label: 'Contraseña',
                          controller: _passwordController,
                          placeholder: '••••••••',
                          errorText: _passwordError,
                          textInputAction: TextInputAction.done,
                          onSubmitted: (_) => _handleLogin(),
                          onChanged: (_) {
                            if (_passwordError != null ||
                                _bannerMessage != null) {
                              setState(() {
                                _passwordError = null;
                                _bannerKind = null;
                                _bannerMessage = null;
                              });
                            }
                          },
                        ),
                        const SizedBox(height: 12),

                        // Acciones secundarias (Mostrar contraseña / ¿Olvidaste tu contraseña?)
                        Center(
                          child: _UnderlinedTextAction(
                            label: '¿Olvidaste tu contraseña?',
                            onTap: _openForgotPasswordSheet,
                          ),
                        ),
                        const SizedBox(height: 18),

                        // Botón primario de inicio de sesión
                        EkoPrimaryButton(
                          label: 'Iniciar sesión',
                          onPressed: _isLoading ? null : _handleLogin,
                          isLoading: _isLoading,
                        ),
                        const SizedBox(height: 16),

                        // Nota informativa de modo local / ejemplo
                        Text(
                          'Conéctate con las credenciales de tu cuenta EKO+.',
                          style: textTheme.bodySmall?.copyWith(
                            fontSize: 12,
                            color: isDark
                                ? EkoColors.darkTextSecondary
                                : EkoColors.textBodyMuted,
                            height: 1.45,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _PasswordStepIndicator extends StatelessWidget {
  const _PasswordStepIndicator({
    required this.number,
    required this.label,
    required this.active,
    required this.completed,
  });

  final int number;
  final String label;
  final bool active;
  final bool completed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final highlighted = active || completed;
    final color =
        highlighted ? EkoColors.primary : theme.colorScheme.onSurfaceVariant;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 28,
          height: 28,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: highlighted
                ? EkoColors.primarySoft
                : theme.colorScheme.surfaceContainerHighest,
            shape: BoxShape.circle,
            border: Border.all(color: color),
          ),
          child: completed
              ? Icon(Icons.check_rounded, size: 16, color: color)
              : Text(
                  '$number',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: color,
                    fontWeight: FontWeight.w700,
                  ),
                ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: theme.textTheme.labelMedium?.copyWith(
            color: color,
            fontWeight: highlighted ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

class _PasswordRequestStep extends StatelessWidget {
  const _PasswordRequestStep({
    required this.emailController,
    required this.emailError,
    required this.isBusy,
    required this.onSubmit,
    required this.onEmailChanged,
  });

  final TextEditingController emailController;
  final String? emailError;
  final bool isBusy;
  final VoidCallback onSubmit;
  final VoidCallback onEmailChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      key: const ValueKey('password-request-step'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        EkoFormField(
          label: 'Correo electrónico',
          controller: emailController,
          placeholder: 'nombre@correo.com',
          errorText: emailError,
          required: true,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.done,
          onChanged: (_) => onEmailChanged(),
          onSubmitted: (_) => onSubmit(),
        ),
        const SizedBox(height: 16),
        EkoPrimaryButton(
          label: 'Enviar código al correo',
          loadingLabel: 'Enviando...',
          isLoading: isBusy,
          onPressed: isBusy ? null : onSubmit,
        ),
      ],
    );
  }
}

class _PasswordResetStep extends StatelessWidget {
  const _PasswordResetStep({
    required this.email,
    required this.codeController,
    required this.newPasswordController,
    required this.confirmPasswordController,
    required this.codeError,
    required this.newPasswordError,
    required this.confirmPasswordError,
    required this.isBusy,
    required this.onCodeChanged,
    required this.onNewPasswordChanged,
    required this.onConfirmPasswordChanged,
    required this.onReset,
    required this.onResend,
    required this.onBack,
  });

  final String email;
  final TextEditingController codeController;
  final TextEditingController newPasswordController;
  final TextEditingController confirmPasswordController;
  final String? codeError;
  final String? newPasswordError;
  final String? confirmPasswordError;
  final bool isBusy;
  final VoidCallback onCodeChanged;
  final VoidCallback onNewPasswordChanged;
  final VoidCallback onConfirmPasswordChanged;
  final VoidCallback onReset;
  final VoidCallback onResend;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Column(
      key: const ValueKey('password-reset-step'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: isDark ? EkoColors.darkPrimarySoft : EkoColors.primarySoft,
            borderRadius: BorderRadius.circular(EkoRadius.sm),
            border: Border.all(
              color: isDark ? EkoColors.darkBorder : EkoColors.primaryAccent,
            ),
          ),
          child: Text(
            'Código enviado a $email',
            style: theme.textTheme.bodySmall?.copyWith(
              color: isDark ? EkoColors.darkPrimaryText : EkoColors.primaryDark,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        const SizedBox(height: 14),
        EkoFormField(
          label: 'Código de 6 dígitos',
          controller: codeController,
          placeholder: 'Ingresa el código',
          errorText: codeError,
          required: true,
          keyboardType: TextInputType.number,
          textInputAction: TextInputAction.next,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(6),
          ],
          onChanged: (_) => onCodeChanged(),
        ),
        const SizedBox(height: 10),
        EkoPasswordField(
          label: 'Nueva contraseña',
          controller: newPasswordController,
          placeholder: 'Mínimo 6 caracteres',
          errorText: newPasswordError,
          required: true,
          textInputAction: TextInputAction.next,
          onChanged: (_) => onNewPasswordChanged(),
        ),
        const SizedBox(height: 10),
        EkoPasswordField(
          label: 'Confirmar contraseña',
          controller: confirmPasswordController,
          placeholder: 'Repite la nueva contraseña',
          errorText: confirmPasswordError,
          required: true,
          textInputAction: TextInputAction.done,
          onChanged: (_) => onConfirmPasswordChanged(),
          onSubmitted: (_) => onReset(),
        ),
        const SizedBox(height: 16),
        EkoPrimaryButton(
          label: 'Restablecer contraseña',
          loadingLabel: 'Restableciendo...',
          isLoading: isBusy,
          onPressed: isBusy ? null : onReset,
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _UnderlinedTextAction(
              label: 'Volver',
              onTap: isBusy ? () {} : onBack,
            ),
            _UnderlinedTextAction(
              label: 'Reenviar código',
              onTap: isBusy ? () {} : onResend,
            ),
          ],
        ),
      ],
    );
  }
}

class _UnderlinedTextAction extends StatelessWidget {
  const _UnderlinedTextAction({
    required this.label,
    required this.onTap,
  });

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final actionColor = isDark ? EkoColors.darkPrimaryText : EkoColors.primary;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(4),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Text(
          label,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: actionColor,
                decoration: TextDecoration.underline,
                decorationColor: actionColor,
              ),
        ),
      ),
    );
  }
}
