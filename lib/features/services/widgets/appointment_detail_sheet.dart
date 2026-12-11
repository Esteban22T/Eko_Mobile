import 'package:flutter/material.dart';
import '../../../core/theme/eko_colors.dart';
import '../../../core/theme/eko_theme.dart';
import '../../../core/utils/eko_date_format.dart';
import '../../../core/widgets/eko_widgets.dart';
import '../data/services_mock_data.dart';

/// Badge de estado de pago compatible con Pagada, Abono y Sin pago.
class AppointmentPaymentBadge extends StatelessWidget {
  const AppointmentPaymentBadge({
    super.key,
    required this.paymentStatus,
  });

  final String paymentStatus;

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (paymentStatus) {
      'Pagada' => (EkoColors.successBg, EkoColors.successFg),
      'Abono' || 'Parcial' => (EkoColors.warningBg, EkoColors.warningFg),
      'Anulada' => (EkoColors.errorBg, EkoColors.errorFg),
      _ => (EkoColors.surfaceInactive, EkoColors.textSecondary),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(EkoRadius.pill),
      ),
      child: Text(
        paymentStatus,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: fg,
              letterSpacing: 0.2,
            ),
      ),
    );
  }
}

/// Hoja modal de Detalle de Cita adaptada a móvil.
class AppointmentDetailSheet extends StatelessWidget {
  const AppointmentDetailSheet({
    super.key,
    required this.appointment,
  });

  final EkoAppointmentModel appointment;

  static Future<void> show(
    BuildContext context,
    EkoAppointmentModel appointment,
  ) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => AppointmentDetailSheet(appointment: appointment),
    );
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

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.9,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(EkoRadius.modal),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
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
                      'Detalle de Cita',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    EkoIconButton(
                      icon: Icons.close_rounded,
                      tooltip: 'Cerrar',
                      size: 32,
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Divider(height: 1, color: borderColor),
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  EkoDetailRow(
                    label: 'Cliente',
                    value: appointment.clientName,
                  ),
                  EkoDetailRow(
                    label: 'Teléfono',
                    value: appointment.clientPhone,
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    decoration: BoxDecoration(
                      border: Border(
                        bottom: BorderSide(color: borderColor, width: 1),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Servicios y empleados',
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w500,
                            color: secondaryText,
                          ),
                        ),
                        const SizedBox(height: 8),
                        ...List.generate(appointment.services.length, (index) {
                          final item = appointment.services[index];
                          return Padding(
                            padding: EdgeInsets.only(
                              bottom: index < appointment.services.length - 1
                                  ? 8
                                  : 0,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${index + 1}. ${item.serviceName} — ${item.employeeName}',
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w600,
                                    color: primaryText,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Inicio planificado: ${item.startTime} · Fin planificado: ${item.endTime}',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    fontSize: 11.5,
                                    color: secondaryText,
                                  ),
                                ),
                              ],
                            ),
                          );
                        }),
                      ],
                    ),
                  ),
                  EkoDetailRow(
                    label: 'Fecha',
                    value: formatEkoDate(appointment.date),
                  ),
                  EkoDetailRow(
                    label: 'Hora',
                    value: formatEkoTime(appointment.time),
                  ),
                  EkoDetailRow(
                    label: 'Estado',
                    valueWidget: EkoStatusBadge(label: appointment.status),
                  ),
                  EkoDetailRow(
                    label: 'Estado del pago',
                    valueWidget: AppointmentPaymentBadge(
                      paymentStatus: appointment.paymentStatus,
                    ),
                  ),
                  EkoDetailRow(
                    label: 'Abonado',
                    showDivider: false,
                    value: formatCop(appointment.paidAmount),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: isDark
                          ? EkoColors.darkSurfaceSecondary
                          : EkoColors.surfaceSecondary,
                      borderRadius: BorderRadius.circular(EkoRadius.sm),
                      border: Border.all(color: borderColor),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'OBSERVACIONES',
                          style: theme.textTheme.labelSmall?.copyWith(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: secondaryText,
                            letterSpacing: 0.4,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          appointment.notes.isEmpty
                              ? 'Sin observaciones registradas.'
                              : appointment.notes,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontSize: 13,
                            color: primaryText,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  Align(
                    alignment: Alignment.centerRight,
                    child: EkoGhostButton(
                      label: 'Cerrar',
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
