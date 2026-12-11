import 'package:flutter/material.dart';
import '../../../core/theme/eko_colors.dart';
import '../../../core/theme/eko_theme.dart';
import '../../../core/utils/eko_date_format.dart';
import '../../../core/widgets/eko_widgets.dart';
import '../data/services_mock_data.dart';

/// Hoja modal de Detalle del Servicio adaptada a móvil.
class ServiceDetailSheet extends StatelessWidget {
  const ServiceDetailSheet({
    super.key,
    required this.service,
  });

  final EkoServiceModel service;

  static Future<void> show(BuildContext context, EkoServiceModel service) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ServiceDetailSheet(service: service),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final bg = isDark ? EkoColors.darkSurface : EkoColors.background;
    final borderColor = isDark ? EkoColors.darkBorder : EkoColors.border;
    final priceColor = isDark ? EkoColors.darkPrimaryText : EkoColors.primary;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.88,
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
                      'Detalle del Servicio',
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
                  EkoDetailRow(label: 'Nombre', value: service.name),
                  EkoDetailRow(
                    label: 'Descripción',
                    value: service.description.isEmpty
                        ? 'Sin descripción'
                        : service.description,
                  ),
                  EkoDetailRow(
                    label: 'Especialidad',
                    value: service.specialty,
                  ),
                  EkoDetailRow(
                    label: 'Duración',
                    value: '${service.durationMinutes} minutos',
                  ),
                  EkoDetailRow(
                    label: 'Precio',
                    valueWidget: Text(
                      formatCop(service.price),
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: priceColor,
                      ),
                    ),
                  ),
                  EkoDetailRow(
                    label: 'Fecha de actualización',
                    value: service.updatedAt == null
                        ? 'Sin registrar'
                        : formatEkoDateTime(service.updatedAt),
                  ),
                  EkoDetailRow(
                    label: 'Estado',
                    showDivider: false,
                    valueWidget: EkoStatusBadge(
                      label: service.active ? 'Activo' : 'Inactivo',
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
