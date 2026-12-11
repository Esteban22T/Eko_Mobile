import 'package:flutter/material.dart';
import '../../../core/theme/eko_colors.dart';
import '../../../core/theme/eko_theme.dart';
import '../../../core/widgets/eko_widgets.dart';
import '../data/services_mock_data.dart';

/// Hoja modal de Detalle del Horario adaptada a móvil.
class ScheduleDetailSheet extends StatelessWidget {
  const ScheduleDetailSheet({
    super.key,
    required this.schedule,
  });

  final EkoEmployeeScheduleModel schedule;

  static Future<void> show(
    BuildContext context,
    EkoEmployeeScheduleModel schedule,
  ) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ScheduleDetailSheet(schedule: schedule),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final bg = isDark ? EkoColors.darkSurface : EkoColors.background;
    final borderColor = isDark ? EkoColors.darkBorder : EkoColors.border;

    final enabledDays = schedule.shifts.entries
        .where((entry) => entry.value.enabled)
        .toList()
      ..sort((a, b) => a.key.compareTo(b.key));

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
                      'Detalle del Horario',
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
                    label: 'Empleado',
                    value: schedule.employeeName,
                  ),
                  EkoDetailRow(
                    label: 'Estado',
                    showDivider: enabledDays.isNotEmpty,
                    valueWidget: EkoStatusBadge(
                      label: schedule.active ? 'Activo' : 'Inactivo',
                    ),
                  ),
                  if (enabledDays.isEmpty)
                    const Padding(
                      padding: EdgeInsets.only(top: 14),
                      child: EkoBanner(
                        kind: EkoBannerKind.info,
                        message: 'No tiene días laborales asignados todavía.',
                      ),
                    )
                  else
                    ...List.generate(enabledDays.length, (index) {
                      final entry = enabledDays[index];
                      final dayName = kWeekDayNames[entry.key - 1];
                      final shift = entry.value;
                      final statusSuffix = shift.active ? '' : ' · Inactivo';
                      return EkoDetailRow(
                        label: dayName,
                        showDivider: index < enabledDays.length - 1,
                        value:
                            '${shift.startTime}–${shift.endTime}$statusSuffix',
                      );
                    }),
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
