import 'package:flutter/material.dart';
import '../../../core/theme/eko_colors.dart';
import '../../../core/theme/eko_theme.dart';
import '../../../core/widgets/eko_widgets.dart';
import '../data/services_mock_data.dart';

/// Resultado devuelto al crear o editar un servicio.
class ServiceFormResult {
  const ServiceFormResult({
    required this.name,
    required this.description,
    required this.durationMinutes,
    required this.price,
    required this.specialty,
    required this.active,
  });

  final String name;
  final String description;
  final int durationMinutes;
  final int price;
  final String specialty;
  final bool active;
}

/// Hoja modal de Nuevo / Editar Servicio adaptada a móvil.
class ServiceFormSheet extends StatefulWidget {
  const ServiceFormSheet({
    super.key,
    required this.specialties,
    this.initialService,
    this.canChangeStatus = true,
    this.onSubmit,
  });

  final List<EkoSpecialtyModel> specialties;
  final EkoServiceModel? initialService;
  final bool canChangeStatus;
  final EkoFormSubmit<ServiceFormResult>? onSubmit;

  static Future<ServiceFormResult?> show(
    BuildContext context, {
    required List<EkoSpecialtyModel> specialties,
    EkoServiceModel? initialService,
    bool canChangeStatus = true,
    EkoFormSubmit<ServiceFormResult>? onSubmit,
  }) {
    return showModalBottomSheet<ServiceFormResult>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ServiceFormSheet(
        specialties: specialties,
        initialService: initialService,
        canChangeStatus: canChangeStatus,
        onSubmit: onSubmit,
      ),
    );
  }

  @override
  State<ServiceFormSheet> createState() => _ServiceFormSheetState();
}

class _ServiceFormSheetState extends State<ServiceFormSheet> {
  late final TextEditingController _nameController;
  late final TextEditingController _descController;
  late final TextEditingController _durationController;
  late final TextEditingController _priceController;

  late String _selectedSpecialty;
  late String _selectedStatus;
  Map<String, String> _errors = {};
  bool _isSubmitting = false;
  final _formErrorKey = GlobalKey();
  final _nameFieldKey = GlobalKey();
  final _durationFieldKey = GlobalKey();
  final _priceFieldKey = GlobalKey();
  final _specialtyFieldKey = GlobalKey();
  final _statusFieldKey = GlobalKey();

  bool get _isEditing => widget.initialService != null;

  void _setErrorsAndScroll(Map<String, String> errors, {bool merge = false}) {
    setState(() {
      _errors = merge ? {..._errors, ...errors} : errors;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final key = _firstErrorKey(errors);
      final fieldContext = key?.currentContext;
      if (fieldContext != null) {
        Scrollable.ensureVisible(
          fieldContext,
          duration: const Duration(milliseconds: 300),
          alignment: 0.18,
          curve: Curves.easeInOut,
        );
      }
    });
  }

  GlobalKey? _firstErrorKey(Map<String, String> errors) {
    if (errors.containsKey('name')) return _nameFieldKey;
    if (errors.containsKey('duration')) return _durationFieldKey;
    if (errors.containsKey('price')) return _priceFieldKey;
    if (errors.containsKey('specialty')) return _specialtyFieldKey;
    if (errors.containsKey('status')) return _statusFieldKey;
    if (errors.containsKey('form')) return _formErrorKey;
    return null;
  }

  List<String> get _availableSpecialties {
    final active = widget.specialties
        .where((s) => s.active || s.name == widget.initialService?.specialty)
        .map((s) => s.name)
        .toList();
    if (active.isEmpty) {
      return const ['Manicure'];
    }
    return active;
  }

  @override
  void initState() {
    super.initState();
    final service = widget.initialService;
    _nameController = TextEditingController(text: service?.name ?? '');
    _descController = TextEditingController(text: service?.description ?? '');
    _durationController = TextEditingController(
      text: service != null ? '${service.durationMinutes}' : '',
    );
    _priceController = TextEditingController(
      text: service != null ? '${service.price}' : '',
    );
    _selectedSpecialty = service?.specialty ?? _availableSpecialties.first;
    _selectedStatus = (service?.active ?? true) ? 'Activo' : 'Inactivo';
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descController.dispose();
    _durationController.dispose();
    _priceController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final errors = <String, String>{};
    final name = _nameController.text.trim();
    final duration = int.tryParse(_durationController.text.trim());
    final price = int.tryParse(
      _priceController.text.trim().replaceAll('.', '').replaceAll(',', ''),
    );

    if (name.isEmpty) {
      errors['name'] = 'Ingresa el nombre del servicio';
    }
    if (duration == null || duration <= 0) {
      errors['duration'] = 'Ingresa una duración válida en minutos';
    }
    if (price == null || price <= 0) {
      errors['price'] = 'Ingresa un precio mayor a cero';
    }

    _setErrorsAndScroll(errors);
    if (errors.isNotEmpty) return;

    final result = ServiceFormResult(
      name: name,
      description: _descController.text.trim(),
      durationMinutes: duration!,
      price: price!,
      specialty: _selectedSpecialty,
      active: _selectedStatus == 'Activo',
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
      _setErrorsAndScroll(submitErrors, merge: true);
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
        constraints: BoxConstraints(maxHeight: availableHeight * 0.92),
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
                        _isEditing ? 'Editar Servicio' : 'Nuevo Servicio',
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
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (_errors.containsKey('form')) ...[
                        KeyedSubtree(
                          key: _formErrorKey,
                          child: EkoBanner(
                            kind: EkoBannerKind.error,
                            message: _errors['form']!,
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],
                      KeyedSubtree(
                        key: _nameFieldKey,
                        child: EkoFormField(
                          label: 'Nombre del servicio',
                          controller: _nameController,
                          placeholder: 'Ej. Manicure Express',
                          required: true,
                          errorText: _errors['name'],
                          onChanged: (_) {
                            if (_errors.containsKey('name')) {
                              setState(() => _errors.remove('name'));
                            }
                          },
                        ),
                      ),
                      const SizedBox(height: 14),
                      EkoFormField(
                        label: 'Descripción',
                        controller: _descController,
                        placeholder: 'Describe brevemente el servicio',
                      ),
                      const SizedBox(height: 14),
                      EkoResponsiveFormRow(
                        first: KeyedSubtree(
                          key: _durationFieldKey,
                          child: EkoFormField(
                            label: 'Duración estimada (min)',
                            controller: _durationController,
                            placeholder: '60',
                            required: true,
                            keyboardType: TextInputType.number,
                            errorText: _errors['duration'],
                            onChanged: (_) {
                              if (_errors.containsKey('duration')) {
                                setState(() => _errors.remove('duration'));
                              }
                            },
                          ),
                        ),
                        second: KeyedSubtree(
                          key: _priceFieldKey,
                          child: EkoFormField(
                            label: 'Precio (COP)',
                            controller: _priceController,
                            placeholder: '35000',
                            required: true,
                            keyboardType: TextInputType.number,
                            errorText: _errors['price'],
                            onChanged: (_) {
                              if (_errors.containsKey('price')) {
                                setState(() => _errors.remove('price'));
                              }
                            },
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      if (widget.canChangeStatus)
                        EkoResponsiveFormRow(
                          first: KeyedSubtree(
                            key: _specialtyFieldKey,
                            child: _specialtyField(primaryText),
                          ),
                          second: KeyedSubtree(
                            key: _statusFieldKey,
                            child: _statusField(primaryText),
                          ),
                        )
                      else
                        KeyedSubtree(
                          key: _specialtyFieldKey,
                          child: _specialtyField(primaryText),
                        ),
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
                        label:
                            _isEditing ? 'Guardar Cambios' : 'Crear Servicio',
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

  Widget _specialtyField(Color primaryText) => _FormDropdown(
        label: 'Especialidad',
        value: _selectedSpecialty,
        options: _availableSpecialties,
        labelColor: primaryText,
        onChanged: (value) {
          if (value != null) setState(() => _selectedSpecialty = value);
        },
      );

  Widget _statusField(Color primaryText) => _FormDropdown(
        label: 'Estado',
        value: _selectedStatus,
        options: const ['Activo', 'Inactivo'],
        labelColor: primaryText,
        onChanged: (value) {
          if (value != null) setState(() => _selectedStatus = value);
        },
      );
}

class _FormDropdown extends StatelessWidget {
  const _FormDropdown({
    required this.label,
    required this.value,
    required this.options,
    required this.labelColor,
    required this.onChanged,
  });

  final String label;
  final String value;
  final List<String> options;
  final Color labelColor;
  final ValueChanged<String?> onChanged;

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
              color: labelColor,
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
          initialValue: options.contains(value) ? value : options.first,
          isExpanded: true,
          decoration: InputDecoration(
            filled: true,
            fillColor: isDark ? EkoColors.darkSurface : EkoColors.background,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 11,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(EkoRadius.sm),
              borderSide: BorderSide(
                color: isDark ? EkoColors.darkBorder : EkoColors.inputBorder,
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(EkoRadius.sm),
              borderSide: BorderSide(
                color: isDark ? EkoColors.darkPrimaryText : EkoColors.primary,
                width: 1.5,
              ),
            ),
          ),
          items: options
              .map(
                (item) => DropdownMenuItem(
                  value: item,
                  child: Text(
                    item,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              )
              .toList(),
          onChanged: onChanged,
        ),
      ],
    );
  }
}
