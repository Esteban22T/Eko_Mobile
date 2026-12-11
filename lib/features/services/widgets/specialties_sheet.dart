import 'package:flutter/material.dart';
import '../../../core/theme/eko_colors.dart';
import '../../../core/theme/eko_theme.dart';
import '../../../core/widgets/eko_widgets.dart';
import '../data/services_mock_data.dart';

/// Hoja modal para gestionar especialidades reutilizables del catálogo.
class SpecialtiesSheet extends StatefulWidget {
  const SpecialtiesSheet({
    super.key,
    required this.initialSpecialties,
    required this.canAdd,
    required this.canChangeStatus,
    required this.canDelete,
    this.onSubmit,
  });

  final List<EkoSpecialtyModel> initialSpecialties;
  final bool canAdd;
  final bool canChangeStatus;
  final bool canDelete;
  final EkoFormSubmit<List<EkoSpecialtyModel>>? onSubmit;

  static Future<List<EkoSpecialtyModel>?> show(
    BuildContext context, {
    required List<EkoSpecialtyModel> specialties,
    required bool canAdd,
    required bool canChangeStatus,
    required bool canDelete,
    EkoFormSubmit<List<EkoSpecialtyModel>>? onSubmit,
  }) {
    return showModalBottomSheet<List<EkoSpecialtyModel>>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => SpecialtiesSheet(
        initialSpecialties: specialties,
        canAdd: canAdd,
        canChangeStatus: canChangeStatus,
        canDelete: canDelete,
        onSubmit: onSubmit,
      ),
    );
  }

  @override
  State<SpecialtiesSheet> createState() => _SpecialtiesSheetState();
}

class _SpecialtiesSheetState extends State<SpecialtiesSheet> {
  final _newController = TextEditingController();
  late List<EkoSpecialtyModel> _specialties;
  String? _errorText;
  String? _formError;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _specialties = List<EkoSpecialtyModel>.from(widget.initialSpecialties);
  }

  @override
  void dispose() {
    _newController.dispose();
    super.dispose();
  }

  void _addSpecialty() {
    final name = _newController.text.trim();
    if (name.isEmpty) {
      setState(() => _errorText = 'Ingresa el nombre de la especialidad');
      return;
    }
    final duplicate = _specialties.any(
      (s) => s.name.toLowerCase() == name.toLowerCase(),
    );
    if (duplicate) {
      setState(() => _errorText = 'Ya existe una especialidad con ese nombre');
      return;
    }

    setState(() {
      _specialties = [
        ..._specialties,
        EkoSpecialtyModel(
          id: 'ESP-${_specialties.length + 1}',
          name: name,
          active: true,
        ),
      ];
      _newController.clear();
      _errorText = null;
    });
  }

  void _toggleStatus(EkoSpecialtyModel specialty) {
    setState(() {
      _specialties = _specialties
          .map(
            (s) => s.id == specialty.id ? s.copyWith(active: !s.active) : s,
          )
          .toList();
    });
  }

  void _deleteSpecialty(EkoSpecialtyModel specialty) {
    setState(() {
      _specialties =
          _specialties.where((item) => item.id != specialty.id).toList();
    });
  }

  Future<void> _submit() async {
    final onSubmit = widget.onSubmit;
    if (onSubmit == null) {
      Navigator.of(context).pop(_specialties);
      return;
    }

    setState(() => _isSubmitting = true);
    Map<String, String>? errors;
    try {
      errors = await onSubmit(_specialties);
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
    if (!mounted) return;
    final submitErrors = errors;
    if (submitErrors != null && submitErrors.isNotEmpty) {
      setState(() {
        _errorText = submitErrors['name'];
        _formError = submitErrors['form'];
      });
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

    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final screenHeight = MediaQuery.sizeOf(context).height;
    final availableHeight =
        (screenHeight - bottomInset).clamp(280.0, screenHeight);

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Container(
        constraints: BoxConstraints(maxHeight: availableHeight * 0.9),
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
                      Expanded(
                        child: Text(
                          'Gestionar especialidades',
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
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_formError != null) ...[
                      EkoBanner(
                        kind: EkoBannerKind.error,
                        message: _formError!,
                      ),
                      const SizedBox(height: 12),
                    ],
                    Text(
                      'Las especialidades son categorías reutilizables para servicios y empleados. Inactiva las que ya no uses.',
                      style: theme.textTheme.bodySmall,
                    ),
                    const SizedBox(height: 14),
                    if (widget.canAdd)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Expanded(
                            child: EkoFormField(
                              label: 'Nueva especialidad',
                              controller: _newController,
                              placeholder: 'Ej. Diseño de cejas',
                              errorText: _errorText,
                              onChanged: (_) {
                                if (_errorText != null || _formError != null) {
                                  setState(() {
                                    _errorText = null;
                                    _formError = null;
                                  });
                                }
                              },
                            ),
                          ),
                          const SizedBox(width: 10),
                          Padding(
                            padding: EdgeInsets.only(
                              bottom: _errorText != null ? 24 : 0,
                            ),
                            child: EkoPrimaryButton(
                              label: 'Agregar',
                              icon: Icons.add_rounded,
                              compact: true,
                              fullWidth: false,
                              onPressed: _addSpecialty,
                            ),
                          ),
                        ],
                      ),
                    const SizedBox(height: 16),
                    ..._specialties.map((specialty) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            color: isDark
                                ? EkoColors.darkSurfaceSecondary
                                : EkoColors.surfaceSecondary,
                            borderRadius: BorderRadius.circular(EkoRadius.sm),
                            border: Border.all(color: borderColor),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Wrap(
                                spacing: 8,
                                runSpacing: 6,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Text(
                                    specialty.name,
                                    style: theme.textTheme.titleSmall?.copyWith(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  EkoStatusBadge(
                                    label: specialty.active
                                        ? 'Activo'
                                        : 'Inactivo',
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              if (widget.canChangeStatus || widget.canDelete)
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.end,
                                  children: [
                                    if (widget.canChangeStatus)
                                      EkoGhostButton(
                                        label: specialty.active
                                            ? 'Inactivar'
                                            : 'Activar',
                                        onPressed: () =>
                                            _toggleStatus(specialty),
                                      ),
                                    if (widget.canDelete) ...[
                                      if (widget.canChangeStatus)
                                        const SizedBox(width: 8),
                                      EkoIconButton(
                                        icon: Icons.delete_outline_rounded,
                                        tooltip: 'Eliminar especialidad',
                                        variant: EkoIconButtonVariant.danger,
                                        onPressed: () =>
                                            _deleteSpecialty(specialty),
                                      ),
                                    ],
                                  ],
                                ),
                            ],
                          ),
                        ),
                      );
                    }),
                  ],
                ),
              ),
            ),
            Divider(height: 1, color: borderColor),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
              child: SafeArea(
                top: false,
                child: SizedBox(
                  width: double.infinity,
                  child: EkoPrimaryButton(
                    label: 'Guardar cambios',
                    compact: true,
                    isLoading: _isSubmitting,
                    loadingLabel: 'Guardando…',
                    onPressed: _isSubmitting ? null : _submit,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
