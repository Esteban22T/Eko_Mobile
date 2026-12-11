import 'package:flutter/material.dart';
import '../../../core/theme/eko_colors.dart';
import '../../../core/theme/eko_theme.dart';
import '../../../core/utils/eko_date_format.dart';
import '../../../core/widgets/eko_widgets.dart';
import '../data/sales_mock_data.dart';

/// Resultado del formulario de registro de pago o abono.
class PaymentFormResult {
  const PaymentFormResult({
    required this.appointment,
    required this.payMethod,
    required this.amount,
  });

  final EkoPayableAppointmentOption appointment;
  final String payMethod;
  final int amount;
}

/// Hoja modal de Registrar pago o abono en una sola columna para móvil.
class PaymentFormSheet extends StatefulWidget {
  const PaymentFormSheet({
    super.key,
    required this.sales,
    required this.paymentMethods,
    required this.appointments,
    this.initialAppointmentId,
    this.onSubmit,
  });

  final List<EkoSaleModel> sales;
  final List<String> paymentMethods;
  final List<EkoPayableAppointmentOption> appointments;
  final String? initialAppointmentId;
  final EkoFormSubmit<PaymentFormResult>? onSubmit;

  static Future<PaymentFormResult?> show(
    BuildContext context, {
    required List<EkoSaleModel> sales,
    required List<String> paymentMethods,
    required List<EkoPayableAppointmentOption> appointments,
    String? initialAppointmentId,
    EkoFormSubmit<PaymentFormResult>? onSubmit,
  }) {
    return showModalBottomSheet<PaymentFormResult>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => PaymentFormSheet(
        sales: sales,
        paymentMethods: paymentMethods,
        appointments: appointments,
        initialAppointmentId: initialAppointmentId,
        onSubmit: onSubmit,
      ),
    );
  }

  @override
  State<PaymentFormSheet> createState() => _PaymentFormSheetState();
}

class _PaymentFormSheetState extends State<PaymentFormSheet> {
  final _amountController = TextEditingController(text: '0');
  late String _selectedAppointmentId;
  late String _selectedPayMethod;
  String? _amountError;
  String? _appointmentError;
  String? _methodError;
  String? _formError;
  bool _isSubmitting = false;

  List<EkoPayableAppointmentOption> get _availableAppointments {
    return widget.appointments.where((option) {
      final existing = _findSaleForAppointment(option.appointmentId);
      if (existing == null) return true;
      if (existing.status == 'Anulada') return false;
      return existing.balance > 0;
    }).toList();
  }

  EkoSaleModel? _findSaleForAppointment(String appointmentId) {
    return widget.sales
        .where((sale) => sale.appointmentId == appointmentId)
        .firstOrNull;
  }

  EkoPayableAppointmentOption? get _currentAppointment {
    return _availableAppointments
        .where((a) => a.appointmentId == _selectedAppointmentId)
        .firstOrNull;
  }

  int _balanceFor(EkoPayableAppointmentOption option) {
    final existing = _findSaleForAppointment(option.appointmentId);
    if (existing == null) return option.totalAmount;
    return existing.balance;
  }

  @override
  void initState() {
    super.initState();
    final available = _availableAppointments;
    if (widget.initialAppointmentId != null &&
        available.any((a) => a.appointmentId == widget.initialAppointmentId)) {
      _selectedAppointmentId = widget.initialAppointmentId!;
    } else {
      _selectedAppointmentId =
          available.isNotEmpty ? available.first.appointmentId : '';
    }
    _selectedPayMethod = widget.paymentMethods.isNotEmpty
        ? widget.paymentMethods.first
        : 'Efectivo';
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  int get _parsedAmount {
    final cleaned =
        _amountController.text.trim().replaceAll('.', '').replaceAll(',', '');
    return int.tryParse(cleaned) ?? 0;
  }

  Future<void> _submit() async {
    final appointment = _currentAppointment;
    if (appointment == null) {
      setState(() {
        _appointmentError = 'Selecciona una cita disponible para el pago.';
      });
      return;
    }

    final pending = _balanceFor(appointment);
    final amount = _parsedAmount;
    if (amount <= 0) {
      setState(() => _amountError = 'Ingresa un valor mayor a cero');
      return;
    }
    if (amount > pending) {
      setState(
        () => _amountError =
            'El abono no puede superar el saldo pendiente (${formatCop(pending)})',
      );
      return;
    }

    final result = PaymentFormResult(
      appointment: appointment,
      payMethod: _selectedPayMethod,
      amount: amount,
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
      setState(() {
        _amountError = submitErrors!['amount'];
        _appointmentError = submitErrors['appointment'];
        _methodError = submitErrors['method'];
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
    final secondaryText =
        isDark ? EkoColors.darkTextSecondary : EkoColors.textSecondary;
    final accentBg = isDark ? EkoColors.darkPrimarySoft : EkoColors.primarySoft;
    final accentFg = isDark ? EkoColors.darkPrimaryText : EkoColors.primary;

    final available = _availableAppointments;
    final current = _currentAppointment;
    final existingSale =
        current != null ? _findSaleForAppointment(current.appointmentId) : null;
    final isAdditionalAbono = existingSale?.status == 'Abono';
    final currentBalance = current != null ? _balanceFor(current) : 0;
    final remainingAfterInput =
        (currentBalance - _parsedAmount).clamp(0, currentBalance);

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
                        isAdditionalAbono
                            ? 'Registrar otro abono'
                            : 'Registrar pago o abono',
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
                      if (_formError != null) ...[
                        EkoBanner(
                          kind: EkoBannerKind.error,
                          message: _formError!,
                        ),
                        const SizedBox(height: 12),
                      ],
                      if (available.isEmpty)
                        const EkoBanner(
                          kind: EkoBannerKind.warning,
                          message:
                              'No hay citas con saldo pendiente disponibles para registrar un pago.',
                        )
                      else ...[
                        // Cita *
                        _RequiredLabel(label: 'Cita', color: primaryText),
                        const SizedBox(height: 6),
                        DropdownButtonFormField<String>(
                          initialValue: _selectedAppointmentId,
                          isExpanded: true,
                          decoration: _dropdownDecoration(isDark),
                          items: available.map((option) {
                            final balance = _balanceFor(option);
                            return DropdownMenuItem(
                              value: option.appointmentId,
                              child: Text(
                                '${option.clientName} · ${formatEkoDate(option.date)} ${formatEkoTime(option.time)} · Saldo: ${formatCop(balance)}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            );
                          }).toList(),
                          onChanged: (value) {
                            if (value == null) return;
                            setState(() {
                              _selectedAppointmentId = value;
                              _amountError = null;
                              _appointmentError = null;
                              _formError = null;
                            });
                          },
                        ),
                        if (_appointmentError != null) ...[
                          const SizedBox(height: 6),
                          EkoBanner(
                            kind: EkoBannerKind.error,
                            message: _appointmentError!,
                          ),
                        ],
                        const SizedBox(height: 14),

                        EkoResponsiveFormRow(
                          spacing: 10,
                          first: _ReadOnlyField(
                            label: 'Cliente',
                            value: current?.clientName ?? '',
                          ),
                          second: _ReadOnlyField(
                            label: 'Empleado',
                            value: current?.employeeName ?? '',
                          ),
                        ),
                        const SizedBox(height: 10),
                        EkoResponsiveFormRow(
                          spacing: 10,
                          first: _ReadOnlyField(
                            label: 'Servicio',
                            value: current?.serviceName ?? '',
                          ),
                          second: _ReadOnlyField(
                            label: 'Fecha',
                            value: current == null
                                ? ''
                                : formatEkoDate(current.date),
                          ),
                        ),
                        const SizedBox(height: 12),
                        _ReadOnlyField(
                          label: 'Monto (COP)',
                          value: formatCop(current?.totalAmount ?? 0),
                        ),
                        const SizedBox(height: 12),

                        Text(
                          'Puedes registrar varios abonos antes de la cita. Ingresa el valor recibido; esta cita seguirá disponible mientras quede saldo pendiente.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: secondaryText,
                          ),
                        ),
                        const SizedBox(height: 14),
                        EkoResponsiveFormRow(
                          first: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _RequiredLabel(
                                label: 'Método de pago',
                                color: primaryText,
                              ),
                              const SizedBox(height: 6),
                              DropdownButtonFormField<String>(
                                initialValue: widget.paymentMethods
                                        .contains(_selectedPayMethod)
                                    ? _selectedPayMethod
                                    : (widget.paymentMethods.isNotEmpty
                                        ? widget.paymentMethods.first
                                        : null),
                                isExpanded: true,
                                decoration: _dropdownDecoration(isDark),
                                items: widget.paymentMethods
                                    .map(
                                      (method) => DropdownMenuItem(
                                        value: method,
                                        child: Text(method),
                                      ),
                                    )
                                    .toList(),
                                onChanged: (value) {
                                  if (value != null) {
                                    setState(() {
                                      _selectedPayMethod = value;
                                      _methodError = null;
                                      _formError = null;
                                    });
                                  }
                                },
                              ),
                              if (_methodError != null) ...[
                                const SizedBox(height: 6),
                                Text(
                                  _methodError!,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: EkoColors.errorFg,
                                  ),
                                ),
                              ],
                            ],
                          ),
                          second: EkoFormField(
                            label: isAdditionalAbono
                                ? 'Valor de este abono (COP)'
                                : 'Pago o abono (COP)',
                            controller: _amountController,
                            placeholder: '0',
                            required: true,
                            keyboardType: TextInputType.number,
                            errorText: _amountError,
                            onChanged: (_) {
                              setState(() => _amountError = null);
                            },
                          ),
                        ),
                        const SizedBox(height: 14),

                        // Recuadro de Saldo a deber
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 13,
                          ),
                          decoration: BoxDecoration(
                            color: accentBg,
                            borderRadius: BorderRadius.circular(EkoRadius.sm),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Saldo a deber',
                                style: theme.textTheme.labelLarge?.copyWith(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                  color: accentFg,
                                ),
                              ),
                              Text(
                                formatCop(remainingAfterInput),
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: accentFg,
                                ),
                              ),
                            ],
                          ),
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
                        label: isAdditionalAbono
                            ? 'Registrar abono'
                            : 'Registrar pago',
                        compact: true,
                        isLoading: _isSubmitting,
                        loadingLabel: 'Registrando…',
                        onPressed: available.isEmpty ||
                                widget.paymentMethods.isEmpty ||
                                _isSubmitting
                            ? null
                            : _submit,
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

  InputDecoration _dropdownDecoration(bool isDark) {
    return InputDecoration(
      filled: true,
      fillColor: isDark ? EkoColors.darkSurface : EkoColors.background,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 12,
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
    );
  }
}

class _RequiredLabel extends StatelessWidget {
  const _RequiredLabel({
    required this.label,
    required this.color,
  });

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return RichText(
      text: TextSpan(
        text: label,
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: color,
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
    );
  }
}

class _ReadOnlyField extends StatelessWidget {
  const _ReadOnlyField({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final fillColor =
        isDark ? EkoColors.darkSurfaceSecondary : EkoColors.surfaceSecondary;
    final borderColor = isDark ? EkoColors.darkBorder : EkoColors.border;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: theme.textTheme.labelMedium?.copyWith(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: isDark ? EkoColors.darkTextPrimary : EkoColors.textPrimary,
          ),
        ),
        const SizedBox(height: 6),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: fillColor,
            borderRadius: BorderRadius.circular(EkoRadius.sm),
            border: Border.all(color: borderColor),
          ),
          child: Text(
            value,
            style: theme.textTheme.bodyLarge?.copyWith(
              fontSize: 14,
              color: isDark ? EkoColors.darkTextPrimary : EkoColors.textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}
