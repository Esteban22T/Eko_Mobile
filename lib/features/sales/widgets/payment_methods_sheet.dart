import 'package:flutter/material.dart';
import '../../../core/theme/eko_colors.dart';
import '../../../core/theme/eko_theme.dart';
import '../../../core/widgets/eko_widgets.dart';

/// Hoja modal de Métodos de pago adaptada a móvil.
class PaymentMethodsSheet extends StatefulWidget {
  const PaymentMethodsSheet({
    super.key,
    required this.initialMethods,
    required this.canEdit,
    this.onSubmit,
  });

  final List<String> initialMethods;
  final bool canEdit;
  final EkoFormSubmit<List<String>>? onSubmit;

  static Future<List<String>?> show(
    BuildContext context, {
    required List<String> methods,
    required bool canEdit,
    EkoFormSubmit<List<String>>? onSubmit,
  }) {
    return showModalBottomSheet<List<String>>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => PaymentMethodsSheet(
        initialMethods: methods,
        canEdit: canEdit,
        onSubmit: onSubmit,
      ),
    );
  }

  @override
  State<PaymentMethodsSheet> createState() => _PaymentMethodsSheetState();
}

class _PaymentMethodsSheetState extends State<PaymentMethodsSheet> {
  final _newMethodController = TextEditingController();
  late List<String> _methods;
  String? _errorText;
  String? _formError;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _methods = List<String>.from(widget.initialMethods);
  }

  @override
  void dispose() {
    _newMethodController.dispose();
    super.dispose();
  }

  void _addMethod() {
    final name = _newMethodController.text.trim();
    if (name.isEmpty) {
      setState(() => _errorText = 'Ingresa el nombre del método de pago');
      return;
    }
    final duplicate = _methods.any(
      (item) => item.toLowerCase() == name.toLowerCase(),
    );
    if (duplicate) {
      setState(() => _errorText = 'Ese método de pago ya existe');
      return;
    }
    setState(() {
      _methods = [..._methods, name];
      _newMethodController.clear();
      _errorText = null;
    });
  }

  void _removeMethod(String method) {
    setState(() {
      _methods = _methods.where((item) => item != method).toList();
    });
  }

  Future<void> _submit() async {
    final onSubmit = widget.onSubmit;
    if (onSubmit == null) {
      Navigator.of(context).pop(_methods);
      return;
    }

    setState(() => _isSubmitting = true);
    Map<String, String>? errors;
    try {
      errors = await onSubmit(_methods);
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
    if (!mounted) return;
    final submitErrors = errors;
    if (submitErrors != null && submitErrors.isNotEmpty) {
      setState(() {
        _errorText = submitErrors['method'];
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
    final primaryText =
        isDark ? EkoColors.darkTextPrimary : EkoColors.textPrimary;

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
                      Text(
                        'Métodos de pago',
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
                      'Crea y administra los métodos de pago disponibles al registrar pagos o abonos.',
                      style: theme.textTheme.bodySmall,
                    ),
                    const SizedBox(height: 14),
                    if (widget.canEdit)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Expanded(
                            child: EkoFormField(
                              label: 'Nuevo método de pago',
                              controller: _newMethodController,
                              placeholder: 'Ej. Efectivo, Nequi, Tarjeta',
                              errorText: _errorText,
                              onChanged: (_) {
                                if (_errorText != null) {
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
                              onPressed: _addMethod,
                            ),
                          ),
                        ],
                      ),
                    const SizedBox(height: 16),
                    if (_methods.isEmpty)
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: isDark
                              ? EkoColors.darkSurfaceSecondary
                              : EkoColors.surfaceSecondary,
                          borderRadius: BorderRadius.circular(EkoRadius.sm),
                          border: Border.all(color: borderColor),
                        ),
                        child: Text(
                          'Aún no hay métodos de pago registrados.',
                          style: theme.textTheme.bodySmall,
                        ),
                      )
                    else
                      ..._methods.map((method) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? EkoColors.darkSurfaceSecondary
                                  : EkoColors.background,
                              borderRadius: BorderRadius.circular(EkoRadius.sm),
                              border: Border.all(color: borderColor),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    method,
                                    style: theme.textTheme.titleSmall?.copyWith(
                                      fontWeight: FontWeight.w600,
                                      color: primaryText,
                                    ),
                                  ),
                                ),
                                if (widget.canEdit)
                                  EkoIconButton(
                                    icon: Icons.delete_outline_rounded,
                                    tooltip: 'Eliminar método de pago',
                                    variant: EkoIconButtonVariant.danger,
                                    onPressed: () => _removeMethod(method),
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
                      child: EkoPrimaryButton(
                        label: 'Guardar cambios',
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
