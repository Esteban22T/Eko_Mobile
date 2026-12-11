import 'package:flutter/material.dart';
import '../../../../core/utils/eko_labels.dart';
import '../../../../core/theme/eko_colors.dart';
import '../../../../core/theme/eko_theme.dart';
import '../../../../core/widgets/eko_widgets.dart';
import '../../data/users_mock_data.dart';

class UserFormResult {
  const UserFormResult({
    required this.firstName,
    required this.secondName,
    required this.firstSurname,
    required this.secondSurname,
    required this.phone,
    required this.email,
    required this.role,
    required this.active,
    required this.password,
    required this.documentType,
    required this.document,
    required this.position,
    required this.specialties,
  });

  final String firstName;
  final String secondName;
  final String firstSurname;
  final String secondSurname;
  final String phone;
  final String email;
  final String role;
  final bool active;
  final String password;
  final String documentType;
  final String document;
  final String position;
  final List<String> specialties;
}

class UserFormSheet extends StatefulWidget {
  const UserFormSheet({
    super.key,
    required this.roleOptions,
    required this.specialtyOptions,
    this.initialUser,
    this.canAssignRole = true,
    this.canChangeStatus = true,
    this.existingEmails = const [],
    this.onSubmit,
  });

  final EkoUserModel? initialUser;
  final List<String> roleOptions;
  final List<String> specialtyOptions;
  final bool canAssignRole;
  final bool canChangeStatus;
  final List<String> existingEmails;
  final EkoFormSubmit<UserFormResult>? onSubmit;

  static Future<UserFormResult?> show(
    BuildContext context, {
    required List<String> roleOptions,
    required List<String> specialtyOptions,
    EkoUserModel? initialUser,
    bool canAssignRole = true,
    bool canChangeStatus = true,
    List<String> existingEmails = const [],
    EkoFormSubmit<UserFormResult>? onSubmit,
  }) {
    return showModalBottomSheet<UserFormResult>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => UserFormSheet(
        roleOptions: roleOptions,
        specialtyOptions: specialtyOptions,
        initialUser: initialUser,
        canAssignRole: canAssignRole,
        canChangeStatus: canChangeStatus,
        existingEmails: existingEmails,
        onSubmit: onSubmit,
      ),
    );
  }

  @override
  State<UserFormSheet> createState() => _UserFormSheetState();
}

class _UserFormSheetState extends State<UserFormSheet> {
  late final TextEditingController _firstNameController;
  late final TextEditingController _secondNameController;
  late final TextEditingController _firstSurnameController;
  late final TextEditingController _secondSurnameController;
  late final TextEditingController _phoneController;
  late final TextEditingController _emailController;
  late final TextEditingController _passwordController;
  late final TextEditingController _documentController;
  late final TextEditingController _positionController;

  late String _role;
  late String _documentType;
  late bool _active;
  late Set<String> _selectedSpecialties;
  Map<String, String> _errors = {};
  bool _isSubmitting = false;

  bool get _isEditing => widget.initialUser != null;
  bool get _isEmployee => isEmployeeRole(_role);

  @override
  void initState() {
    super.initState();
    final user = widget.initialUser;
    _firstNameController = TextEditingController(text: user?.firstName ?? '');
    _secondNameController = TextEditingController(text: user?.secondName ?? '');
    _firstSurnameController =
        TextEditingController(text: user?.firstSurname ?? '');
    _secondSurnameController =
        TextEditingController(text: user?.secondSurname ?? '');
    _phoneController = TextEditingController(text: user?.phone ?? '');
    _emailController = TextEditingController(text: user?.email ?? '');
    _passwordController = TextEditingController();
    _documentController = TextEditingController(text: user?.document ?? '');
    _positionController = TextEditingController(text: user?.position ?? '');
    _role = user?.role ??
        widget.roleOptions.where(isEmployeeRole).firstOrNull ??
        widget.roleOptions.firstOrNull ??
        '';
    _documentType = user?.documentType ?? 'CC';
    _active = user?.active ?? true;
    _selectedSpecialties = Set<String>.from(user?.specialties ?? const []);
  }

  @override
  void dispose() {
    _firstNameController.dispose();
    _secondNameController.dispose();
    _firstSurnameController.dispose();
    _secondSurnameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _documentController.dispose();
    _positionController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final errors = <String, String>{};
    if (_firstNameController.text.trim().isEmpty) {
      errors['firstName'] = 'Ingresa el primer nombre';
    }
    if (_firstSurnameController.text.trim().isEmpty) {
      errors['firstSurname'] = 'Ingresa el primer apellido';
    }
    final phoneDigits = _phoneController.text.replaceAll(RegExp(r'\D'), '');
    if (phoneDigits.isEmpty) {
      errors['phone'] = 'Ingresa el teléfono';
    } else if (phoneDigits.length < 7 || phoneDigits.length > 15) {
      errors['phone'] = 'El teléfono debe tener entre 7 y 15 dígitos.';
    }
    final email = _emailController.text.trim().toLowerCase();
    if (email.isNotEmpty &&
        widget.existingEmails
            .any((existing) => existing.toLowerCase() == email)) {
      errors['email'] = 'Este correo ya está registrado.';
    }
    if (email.isEmpty) {
      errors['email'] = 'Ingresa el correo electrónico.';
    } else if (!RegExp(r'^\S+@\S+\.\S+$')
        .hasMatch(_emailController.text.trim())) {
      errors['email'] = 'Ingresa un correo electrónico válido.';
    }
    if (_role.isEmpty) errors['role'] = 'Selecciona un rol';
    if (!_isEditing && _passwordController.text.length < 6) {
      errors['password'] = 'La contraseña debe tener al menos 6 caracteres';
    }
    if (_isEmployee && _selectedSpecialties.isEmpty) {
      errors['specialties'] = 'Selecciona al menos una especialidad';
    }

    setState(() => _errors = errors);
    if (errors.isNotEmpty) return;

    final result = UserFormResult(
      firstName: _firstNameController.text.trim(),
      secondName: _secondNameController.text.trim(),
      firstSurname: _firstSurnameController.text.trim(),
      secondSurname: _secondSurnameController.text.trim(),
      phone: _phoneController.text.trim(),
      email: _emailController.text.trim(),
      role: !widget.canAssignRole && widget.initialUser != null
          ? widget.initialUser!.role
          : _role,
      active: _active,
      password: _passwordController.text,
      documentType: _documentType,
      document: _documentController.text.trim(),
      position: _isEmployee ? _positionController.text.trim() : '',
      specialties: _isEmployee ? _selectedSpecialties.toList() : const [],
    );
    final onSubmit = widget.onSubmit;
    if (onSubmit == null) {
      Navigator.of(context).pop(result);
      return;
    }

    setState(() => _isSubmitting = true);
    Map<String, String>? submitErrors;
    try {
      submitErrors = await onSubmit(result);
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
    if (!mounted) return;
    if (submitErrors != null && submitErrors.isNotEmpty) {
      setState(() => _errors = {..._errors, ...submitErrors!});
      return;
    }
    Navigator.of(context).pop();
  }

  void _toggleSpecialty(String specialty) {
    setState(() {
      if (_selectedSpecialties.contains(specialty)) {
        _selectedSpecialties.remove(specialty);
      } else {
        _selectedSpecialties.add(specialty);
      }
      _errors.remove('specialties');
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final background = isDark ? EkoColors.darkSurface : EkoColors.background;
    final borderColor = isDark ? EkoColors.darkBorder : EkoColors.border;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final height = MediaQuery.sizeOf(context).height;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: (height - bottomInset).clamp(280.0, height) * 0.94,
        ),
        decoration: BoxDecoration(
          color: background,
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(EkoRadius.modal),
          ),
        ),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 16, 14),
              child: Column(
                children: [
                  Container(
                    width: 38,
                    height: 4,
                    decoration: BoxDecoration(
                      color: borderColor,
                      borderRadius: BorderRadius.circular(EkoRadius.pill),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          _isEditing ? 'Editar Usuario' : 'Nuevo Usuario',
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      EkoIconButton(
                        icon: Icons.close_rounded,
                        tooltip: 'Cerrar',
                        size: 32,
                        onPressed: _isSubmitting
                            ? null
                            : () => Navigator.of(context).pop(),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Divider(height: 1, color: borderColor),
            Expanded(
              child: FocusTraversalGroup(
                policy: WidgetOrderTraversalPolicy(),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (_errors.containsKey('form')) ...[
                        EkoBanner(
                          kind: EkoBannerKind.error,
                          message: _errors['form']!,
                        ),
                        const SizedBox(height: 12),
                      ],
                      EkoResponsiveFormRow(
                        first: _UserSelectField(
                          label: 'Tipo de documento',
                          value: _documentType,
                          options: const ['CC', 'CE', 'Pasaporte', 'NIT'],
                          onChanged: (value) {
                            if (value != null) {
                              setState(() => _documentType = value);
                            }
                          },
                        ),
                        second: EkoFormField(
                          label: 'Número de documento',
                          controller: _documentController,
                          placeholder: 'Número de documento',
                          keyboardType: TextInputType.number,
                          errorText: _errors['document'],
                          onChanged: (_) {
                            if (_errors.containsKey('document')) {
                              setState(() => _errors.remove('document'));
                            }
                          },
                          textInputAction: TextInputAction.next,
                        ),
                      ),
                      const SizedBox(height: 14),
                      EkoResponsiveFormRow(
                        first: EkoFormField(
                          label: 'Primer nombre',
                          required: true,
                          controller: _firstNameController,
                          placeholder: 'Ej. María',
                          errorText: _errors['firstName'],
                          textInputAction: TextInputAction.next,
                        ),
                        second: EkoFormField(
                          label: 'Segundo nombre',
                          controller: _secondNameController,
                          placeholder: 'Ej. Fernanda',
                          textInputAction: TextInputAction.next,
                        ),
                      ),
                      const SizedBox(height: 14),
                      EkoResponsiveFormRow(
                        first: EkoFormField(
                          label: 'Primer apellido',
                          required: true,
                          controller: _firstSurnameController,
                          placeholder: 'Ej. Ruiz',
                          errorText: _errors['firstSurname'],
                          textInputAction: TextInputAction.next,
                        ),
                        second: EkoFormField(
                          label: 'Segundo apellido',
                          controller: _secondSurnameController,
                          placeholder: 'Ej. Gómez',
                          textInputAction: TextInputAction.next,
                        ),
                      ),
                      const SizedBox(height: 14),
                      EkoResponsiveFormRow(
                        first: EkoFormField(
                          label: 'Teléfono',
                          required: true,
                          controller: _phoneController,
                          placeholder: '3000000000',
                          errorText: _errors['phone'],
                          keyboardType: TextInputType.phone,
                          textInputAction: TextInputAction.next,
                          onChanged: (value) {
                            if (_errors.containsKey('phone')) {
                              setState(() => _errors.remove('phone'));
                            }
                            if (value.replaceAll(RegExp(r'\D'), '').length >
                                10) {
                              setState(() {
                                _errors['phone'] =
                                    'El teléfono no puede superar 10 dígitos';
                              });
                            }
                          },
                        ),
                        second: EkoFormField(
                          label: 'Correo electrónico',
                          required: true,
                          controller: _emailController,
                          placeholder: 'correo@ekoplus.co',
                          errorText: _errors['email'],
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.next,
                          onChanged: (_) {
                            if (_errors.containsKey('email')) {
                              setState(() => _errors.remove('email'));
                            }
                          },
                        ),
                      ),
                      const SizedBox(height: 14),
                      if (widget.canChangeStatus)
                        EkoResponsiveFormRow(
                          first: _UserSelectField(
                            label: 'Rol',
                            required: true,
                            value: _role,
                            options: widget.roleOptions,
                            enabled: widget.canAssignRole,
                            displayLabel: displayEkoRoleName,
                            errorText: _errors['role'],
                            onChanged: (value) {
                              if (value == null) return;
                              setState(() {
                                _role = value;
                                _errors.remove('role');
                              });
                            },
                          ),
                          second: _UserSelectField(
                            label: 'Estado',
                            required: true,
                            value: _active ? 'Activo' : 'Inactivo',
                            options: const ['Activo', 'Inactivo'],
                            enabled: widget.canChangeStatus,
                            onChanged: (value) {
                              if (value != null) {
                                setState(() => _active = value == 'Activo');
                              }
                            },
                          ),
                        )
                      else
                        _UserSelectField(
                          label: 'Rol',
                          required: true,
                          value: _role,
                          options: widget.roleOptions,
                          enabled: widget.canAssignRole,
                          displayLabel: displayEkoRoleName,
                          errorText: _errors['role'],
                          onChanged: (value) {
                            if (value == null) return;
                            setState(() {
                              _role = value;
                              _errors.remove('role');
                            });
                          },
                        ),
                      const SizedBox(height: 14),
                      if (!_isEditing) ...[
                        const SizedBox(height: 14),
                        EkoPasswordField(
                          label: 'Contraseña',
                          required: true,
                          controller: _passwordController,
                          placeholder: 'Mínimo 6 caracteres',
                          errorText: _errors['password'],
                          textInputAction: TextInputAction.next,
                        ),
                      ],
                      if (_isEmployee) ...[
                        const SizedBox(height: 14),
                        EkoFormField(
                          label: 'Cargo',
                          controller: _positionController,
                          placeholder: 'Cargo del empleado',
                          textInputAction: TextInputAction.next,
                        ),
                        const SizedBox(height: 16),
                        _SpecialtySelector(
                          selected: _selectedSpecialties,
                          options: widget.specialtyOptions,
                          errorText: _errors['specialties'],
                          onToggle: _toggleSpecialty,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
            Divider(height: 1, color: borderColor),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
                child: Row(
                  children: [
                    Expanded(
                      child: EkoGhostButton(
                        label: 'Cancelar',
                        onPressed: _isSubmitting
                            ? null
                            : () => Navigator.of(context).pop(),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: EkoPrimaryButton(
                        label: _isEditing ? 'Guardar' : 'Crear',
                        compact: true,
                        isLoading: _isSubmitting,
                        loadingLabel: 'Guardando…',
                        onPressed: _isSubmitting ? null : _submit,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _UserSelectField extends StatelessWidget {
  const _UserSelectField({
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
    this.required = false,
    this.errorText,
    this.enabled = true,
    this.displayLabel,
  });

  final String label;
  final String value;
  final List<String> options;
  final ValueChanged<String?> onChanged;
  final bool required;
  final String? errorText;
  final bool enabled;
  final String Function(String value)? displayLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        RichText(
          text: TextSpan(
            text: label,
            style: theme.textTheme.labelMedium?.copyWith(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: isDark ? EkoColors.darkTextPrimary : EkoColors.textPrimary,
            ),
            children: required
                ? const [
                    TextSpan(
                      text: ' *',
                      style: TextStyle(color: EkoColors.primary),
                    ),
                  ]
                : null,
          ),
        ),
        const SizedBox(height: 6),
        DropdownButtonFormField<String>(
          initialValue: value,
          isExpanded: true,
          items: options
              .map(
                (option) => DropdownMenuItem<String>(
                  value: option,
                  child: Text(
                    displayLabel?.call(option) ?? option,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              )
              .toList(),
          onChanged: enabled ? onChanged : null,
          decoration: InputDecoration(
            filled: true,
            fillColor: isDark ? EkoColors.darkSurface : EkoColors.background,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            errorText: errorText,
          ),
        ),
      ],
    );
  }
}

class _SpecialtySelector extends StatelessWidget {
  const _SpecialtySelector({
    required this.selected,
    required this.options,
    required this.onToggle,
    this.errorText,
  });

  final Set<String> selected;
  final List<String> options;
  final ValueChanged<String> onToggle;
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final borderColor = isDark ? EkoColors.darkBorder : EkoColors.border;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        RichText(
          text: TextSpan(
            text: 'Especialidad',
            style: theme.textTheme.labelMedium?.copyWith(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: isDark ? EkoColors.darkTextPrimary : EkoColors.textPrimary,
            ),
            children: const [
              TextSpan(
                text: ' *',
                style: TextStyle(color: EkoColors.primary),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        ...options.map((specialty) {
          final checked = selected.contains(specialty);
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Material(
              color: isDark ? EkoColors.darkSurface : EkoColors.background,
              borderRadius: BorderRadius.circular(EkoRadius.sm),
              child: InkWell(
                onTap: () => onToggle(specialty),
                borderRadius: BorderRadius.circular(EkoRadius.sm),
                child: Container(
                  constraints: const BoxConstraints(minHeight: 46),
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(EkoRadius.sm),
                    border: Border.all(color: borderColor),
                  ),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 24,
                        height: 24,
                        child: Checkbox(
                          value: checked,
                          onChanged: (_) => onToggle(specialty),
                          activeColor: EkoColors.primary,
                          materialTapTargetSize:
                              MaterialTapTargetSize.shrinkWrap,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          specialty,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: isDark
                                ? EkoColors.darkTextPrimary
                                : EkoColors.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }),
        if (errorText != null) ...[
          const SizedBox(height: 2),
          Text(
            errorText!,
            style: theme.textTheme.bodySmall?.copyWith(
              color: isDark ? EkoColors.errorBorder : EkoColors.errorFg,
            ),
          ),
        ],
      ],
    );
  }
}
