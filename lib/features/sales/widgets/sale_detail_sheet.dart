import 'package:flutter/material.dart';
import '../../../core/theme/eko_colors.dart';
import '../../../core/theme/eko_theme.dart';
import '../../../core/utils/eko_date_format.dart';
import '../../../core/widgets/eko_widgets.dart';
import '../data/sales_mock_data.dart';

/// Badge de estado para Pagos de Citas (Pagada, Abono, Pendiente, Anulada).
class SaleStatusBadge extends StatelessWidget {
  const SaleStatusBadge({
    super.key,
    required this.status,
  });

  final String status;

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (status) {
      'Pagada' => (EkoColors.successBg, EkoColors.successFg),
      'Abono' || 'Pendiente' => (EkoColors.warningBg, EkoColors.warningFg),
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
        status,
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

/// Hoja modal de Detalle de Venta adaptada a móvil.
class SaleDetailSheet extends StatelessWidget {
  const SaleDetailSheet({
    super.key,
    required this.sale,
  });

  final EkoSaleModel sale;

  static Future<void> show(BuildContext context, EkoSaleModel sale) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => SaleDetailSheet(sale: sale),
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
    final accentColor = isDark ? EkoColors.darkPrimaryText : EkoColors.primary;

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
                      'Detalle de Venta',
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
                  EkoDetailRow(label: 'Cliente', value: sale.clientName),
                  EkoDetailRow(label: 'Servicio', value: sale.serviceName),
                  EkoDetailRow(label: 'Empleado', value: sale.employeeName),
                  EkoDetailRow(
                    label: 'Fecha',
                    value:
                        '${formatEkoDate(sale.date)} ${formatEkoTime(sale.time)}',
                  ),
                  EkoDetailRow(
                    label: 'Monto',
                    value: formatCop(sale.totalAmount),
                  ),
                  EkoDetailRow(
                    label: 'Abono',
                    valueWidget: Text(
                      formatCop(sale.paidAmount),
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: accentColor,
                      ),
                    ),
                  ),
                  EkoDetailRow(
                    label: 'Saldo a deber',
                    value: formatCop(sale.balance),
                  ),
                  EkoDetailRow(
                    label: 'Método de pago',
                    value: sale.latestPayMethod,
                  ),
                  EkoDetailRow(
                    label: 'Estado',
                    showDivider: false,
                    valueWidget: SaleStatusBadge(status: sale.status),
                  ),
                  const SizedBox(height: 10),
                  Divider(height: 1, color: borderColor),
                  const SizedBox(height: 12),
                  Text(
                    'Historial de pagos',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: primaryText,
                    ),
                  ),
                  const SizedBox(height: 6),
                  if (sale.payments.isEmpty)
                    Text(
                      'No hay abonos registrados.',
                      style: theme.textTheme.bodySmall,
                    )
                  else
                    ...List.generate(sale.payments.length, (index) {
                      final entry = sale.payments[index];
                      return EkoDetailRow(
                        label:
                            '${formatEkoDateTime(entry.dateLabel)} · ${entry.payMethod}',
                        value: formatCop(entry.amount),
                        showDivider: index < sale.payments.length - 1,
                      );
                    }),
                  const SizedBox(height: 16),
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
