import 'package:flutter/material.dart';
import '../../../core/theme/eko_colors.dart';
import '../../../core/theme/eko_theme.dart';
import '../../../core/widgets/eko_widgets.dart';
import '../data/sales_mock_data.dart';

/// Hoja modal de Detalle de Cliente adaptada a móvil.
class ClientDetailSheet extends StatelessWidget {
  const ClientDetailSheet({
    super.key,
    required this.client,
  });

  final EkoClientModel client;

  static Future<void> show(BuildContext context, EkoClientModel client) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ClientDetailSheet(client: client),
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
                      'Detalle de Cliente',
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
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: Row(
                      children: [
                        EkoAvatar(name: client.fullName, size: 50),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                client.fullName,
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Registrado el ${client.createdAt}',
                                style: theme.textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  Divider(height: 1, color: borderColor),
                  EkoDetailRow(
                    label: 'Primer nombre',
                    value: client.firstName.isEmpty ? '—' : client.firstName,
                  ),
                  EkoDetailRow(
                    label: 'Segundo nombre',
                    value: client.secondName.isEmpty ? '—' : client.secondName,
                  ),
                  EkoDetailRow(
                    label: 'Primer apellido',
                    value:
                        client.firstSurname.isEmpty ? '—' : client.firstSurname,
                  ),
                  EkoDetailRow(
                    label: 'Segundo apellido',
                    value: client.secondSurname.isEmpty
                        ? '—'
                        : client.secondSurname,
                  ),
                  EkoDetailRow(
                    label: 'Teléfono',
                    value: client.phone.isEmpty ? '—' : client.phone,
                  ),
                  EkoDetailRow(
                    label: 'Email',
                    value: client.email.isEmpty ? '—' : client.email,
                  ),
                  EkoDetailRow(
                    label: 'Documento',
                    value: client.document.isEmpty
                        ? '—'
                        : '${client.documentType} ${client.document}',
                  ),
                  EkoDetailRow(
                    label: 'Observaciones',
                    value: client.notes.isEmpty ? '—' : client.notes,
                  ),
                  EkoDetailRow(
                    label: 'Estado',
                    valueWidget: EkoStatusBadge(
                      label: client.active ? 'Activo' : 'Inactivo',
                    ),
                  ),
                  EkoDetailRow(
                    label: 'Fecha de registro',
                    showDivider: false,
                    value: client.createdAt,
                  ),
                  const SizedBox(height: 10),
                  Divider(height: 1, color: borderColor),
                  const SizedBox(height: 12),
                  Text(
                    'Historial de citas y servicios',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: primaryText,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (client.history.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: isDark
                            ? EkoColors.darkSurfaceSecondary
                            : EkoColors.surfaceSecondary,
                        borderRadius: BorderRadius.circular(EkoRadius.sm),
                        border: Border.all(color: borderColor),
                      ),
                      child: Text(
                        'No hay atenciones registradas.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: secondaryText,
                        ),
                      ),
                    )
                  else
                    ...client.history.map((item) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Container(
                          padding: const EdgeInsets.all(12),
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
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      item.dateTimeLabel,
                                      style: theme.textTheme.labelSmall
                                          ?.copyWith(color: secondaryText),
                                    ),
                                  ),
                                  EkoStatusBadge(label: item.status),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                item.servicesLabel,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  fontWeight: FontWeight.w600,
                                  color: primaryText,
                                ),
                              ),
                              if (item.notes.isNotEmpty) ...[
                                const SizedBox(height: 2),
                                Text(
                                  item.notes,
                                  style: theme.textTheme.bodySmall,
                                ),
                              ],
                            ],
                          ),
                        ),
                      );
                    }),
                  const SizedBox(height: 14),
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
