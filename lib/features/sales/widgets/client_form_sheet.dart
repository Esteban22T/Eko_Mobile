import 'package:flutter/material.dart';
import '../../../core/theme/eko_colors.dart';
import '../../../core/theme/eko_theme.dart';
import '../../../core/widgets/eko_widgets.dart';
import '../data/sales_mock_data.dart';

/// Resultado del formulario de creación o edición de un cliente.
class ClientFormResult {
  const ClientFormResult({
    required this.firstName,
    required this.secondName,
    required this.firstSurname,
    required this.secondSurname,
    required this.phone,
    required this.email,
    required this.documentType,
    required this.document,
    required this.notes,
    required this.active,
  });

  final String firstName;
  final String secondName;
  final String firstSurname;
  final String secondSurname;
  final String phone;
  final String email;
  final String documentType;
  final String document;
  final String notes;
  final bool active;
}

/// Hoja modal de Nuevo / Editar Cliente en una sola columna para móvil.
class ClientFormSheet extends StatefulWidget {
  const ClientFormSheet({
    super.key,
    this.initialClient,
    this.canChangeStatus = true,
    this.onSubmit,
  });

  final EkoClientModel? initialClient;
  final bool canChangeStatus;
  final EkoFormSubmit<ClientFormResult>? onSubmit;

  static Future<ClientFormResult?> show(
    BuildContext context, {
    EkoClientModel? initialClient,
    bool canChangeStatus = true,
    EkoFormSubmit<ClientFormResult>? onSubmit,
  }) {
    return showModalBottomSheet<ClientFormResult>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ClientFormSheet(
        initialClient: initialClient,
        canChangeStatus: canChangeStatus,
        onSubmit: onSubmit,
      ),
    );
  }

  @override
  State<ClientFormSheet> createState() => _ClientFormSheetState();
}

class _ClientFormSheetState extends State<ClientFormSheet> {
  late final TextEditingController _firstNameController;
  late final TextEditingController _secondNameController;
  late final TextEditingController _firstSurnameController;
  late final TextEditingController _secondSurnameController;
  late final TextEditingController _phoneController;
  late final TextEditingController _emailController;
  late final TextEditingController _documentController;
  late final TextEditingController _notesController;

  late String _status;
  late String _documentType;
  Map<String, String> _errors = {};
  bool _isSubmitting = false;

  bool get _isEditing => widget.initialClient != null;

  @override
  void initState() {
    super.initState();
    final client = widget.initialClient;
    _firstNameController = TextEditingController(text: client?.firstName ?? '');
    _secondNameController =
        TextEditingController(text: client?.secondName ?? '');
    _firstSurnameController =
        TextEditingController(text: client?.firstSurname ?? '');
    _secondSurnameController =
        TextEditingController(text: client?.secondSurname ?? '');
    _phoneController = TextEditingController(text: client?.phone ?? '');
    _emailController = TextEditingController(text: client?.email ?? '');
    _documentController = TextEditingController(text: client?.document ?? '');
    _notesController = TextEditingController(text: client?.notes ?? '');
    _status = (client?.active ?? true) ? 'Activo' : 'Inactivo';
    _documentType = client?.documentType ?? 'CC';
  }

  @override
  void dispose() {
    _firstNameController.dispose();
    _secondNameController.dispose();
    _firstSurnameController.dispose();
    _secondSurnameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _documentController.dispose();
    _notesController.dispose();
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
    final email = _emailController.text.trim();
    if (email.isNotEmpty && !RegExp(r'^\S+@\S+\.\S+$').hasMatch(email)) {
      errors['email'] = 'Ingresa un correo electrónico válido';
    }

    setState(() => _errors = errors);
    if (errors.isNotEmpty) return;

    final result = ClientFormResult(
      firstName: _firstNameController.text.trim(),
      secondName: _secondNameController.text.trim(),
      firstSurname: _firstSurnameController.text.trim(),
      secondSurname: _secondSurnameController.text.trim(),
      phone: _phoneController.text.trim(),
      email: email,
      documentType: _documentType,
      document: _documentController.text.trim(),
      notes: _notesController.text.trim(),
      active: _status == 'Activo',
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final bg = isDark ? EkoColors.darkSurface : EkoColors.background;
    final borderColor = isDark ? EkoColors.darkBorder : EkoColors.border;
    final primaryText =
        isDark ? EkoColors.darkTextPrimary : EkoColors.textPrimary;

    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final screenHeight = MediaQuery.sizeOf(context).height;
    final availableHeight =
        (screenHeight - bottomInset).clamp(280.0, screenHeight);

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Container(
        constraints: BoxConstraints(maxHeight: availableHeight * 0.94),
        decoration: BoxDecoration(
          color: bg,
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
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        _isEditing ? 'Editar Cliente' : 'Nuevo Cliente',
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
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
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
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
                        first: _ClientDocumentTypeField(
                          value: _documentType,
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
                        ),
                      ),
                      const SizedBox(height: 14),
                      EkoResponsiveFormRow(
                        first: EkoFormField(
                          label: 'Primer nombre',
                          controller: _firstNameController,
                          placeholder: 'Ej. María',
                          required: true,
                          errorText: _errors['firstName'],
                          onChanged: (_) {
                            if (_errors.containsKey('firstName')) {
                              setState(() => _errors.remove('firstName'));
                            }
                          },
                        ),
                        second: EkoFormField(
                          label: 'Segundo nombre',
                          controller: _secondNameController,
                          placeholder: 'Ej. Alejandra',
                        ),
                      ),
                      const SizedBox(height: 14),
                      EkoResponsiveFormRow(
                        first: EkoFormField(
                          label: 'Primer apellido',
                          controller: _firstSurnameController,
                          placeholder: 'Ej. López',
                          required: true,
                          errorText: _errors['firstSurname'],
                          onChanged: (_) {
                            if (_errors.containsKey('firstSurname')) {
                              setState(() => _errors.remove('firstSurname'));
                            }
                          },
                        ),
                        second: EkoFormField(
                          label: 'Segundo apellido',
                          controller: _secondSurnameController,
                          placeholder: 'Ej. Castro',
                        ),
                      ),
                      const SizedBox(height: 14),
                      EkoResponsiveFormRow(
                        first: EkoFormField(
                          label: 'Teléfono',
                          controller: _phoneController,
                          placeholder: '3000000000',
                          required: true,
                          keyboardType: TextInputType.phone,
                          errorText: _errors['phone'],
                          onChanged: (_) {
                            if (_errors.containsKey('phone')) {
                              setState(() => _errors.remove('phone'));
                            }
                            if (_phoneController.text
                                    .replaceAll(RegExp(r'\D'), '')
                                    .length >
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
                          controller: _emailController,
                          placeholder: 'correo@gmail.com',
                          keyboardType: TextInputType.emailAddress,
                          errorText: _errors['email'],
                          onChanged: (_) {
                            if (_errors.containsKey('email')) {
                              setState(() => _errors.remove('email'));
                            }
                          },
                        ),
                      ),
                      const SizedBox(height: 14),
                      EkoFormField(
                        label: 'Observaciones',
                        controller: _notesController,
                        placeholder: 'Notas del cliente',
                      ),
                      const SizedBox(height: 14),
                      if (widget.canChangeStatus) ...[
                        RichText(
                          text: TextSpan(
                            text: 'Estado',
                            style: theme.textTheme.labelMedium?.copyWith(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: primaryText,
                            ),
                            children: const [
                              TextSpan(
                                text: ' *',
                                style: TextStyle(
                                  color: EkoColors.primary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 6),
                        DropdownButtonFormField<String>(
                          initialValue: _status,
                          isExpanded: true,
                          decoration: InputDecoration(
                            filled: true,
                            fillColor: bg,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(EkoRadius.sm),
                              borderSide: BorderSide(
                                color: isDark
                                    ? EkoColors.darkBorder
                                    : EkoColors.inputBorder,
                              ),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(EkoRadius.sm),
                              borderSide: BorderSide(
                                color: isDark
                                    ? EkoColors.darkPrimaryText
                                    : EkoColors.primary,
                                width: 1.5,
                              ),
                            ),
                          ),
                          items: const [
                            DropdownMenuItem(
                              value: 'Activo',
                              child: Text('Activo'),
                            ),
                            DropdownMenuItem(
                              value: 'Inactivo',
                              child: Text('Inactivo'),
                            ),
                          ],
                          onChanged: (value) {
                            if (value != null) {
                              setState(() => _status = value);
                            }
                          },
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
            Divider(height: 1, color: borderColor),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
              child: SafeArea(
                top: false,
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

class _ClientDocumentTypeField extends StatelessWidget {
  const _ClientDocumentTypeField({
    required this.value,
    required this.onChanged,
  });

  final String value;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Tipo de documento',
          style: theme.textTheme.labelMedium?.copyWith(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: isDark ? EkoColors.darkTextPrimary : EkoColors.textPrimary,
          ),
        ),
        const SizedBox(height: 6),
        DropdownButtonFormField<String>(
          initialValue: value,
          isExpanded: true,
          items: const ['CC', 'CE', 'Pasaporte', 'NIT']
              .map((type) =>
                  DropdownMenuItem<String>(value: type, child: Text(type)))
              .toList(),
          onChanged: onChanged,
          decoration: InputDecoration(
            filled: true,
            fillColor: isDark ? EkoColors.darkSurface : EkoColors.background,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(EkoRadius.sm),
              borderSide: BorderSide(
                color: isDark ? EkoColors.darkBorder : EkoColors.inputBorder,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
