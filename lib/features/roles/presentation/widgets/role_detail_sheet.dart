import 'package:flutter/material.dart';
import '../../../../core/utils/eko_labels.dart';
import '../../../../core/theme/eko_colors.dart';
import '../../../../core/theme/eko_theme.dart';
import '../../../../core/widgets/eko_widgets.dart';
import '../../data/roles_mock_data.dart';

/// Hoja modal de Detalle del Rol adaptada a móvil.
class RoleDetailSheet extends StatelessWidget {
  const RoleDetailSheet({
    super.key,
    required this.role,
  });

  final EkoRoleModel role;

  static Future<void> show(BuildContext context, EkoRoleModel role) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => RoleDetailSheet(role: role),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final bg = isDark ? EkoColors.darkSurface : EkoColors.background;
    final borderColor = isDark ? EkoColors.darkBorder : EkoColors.border;
    final chipBg = isDark ? EkoColors.darkPrimarySoft : EkoColors.primarySoft;
    final chipFg = isDark ? EkoColors.darkPrimaryText : EkoColors.primary;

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
          // Handle + Encabezado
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
                      'Detalle del Rol',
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

          // Cuerpo scrollable
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  EkoDetailRow(
                    label: 'Nombre',
                    value: displayEkoRoleName(role.name),
                  ),
                  EkoDetailRow(
                    label: 'Usuarios asignados',
                    value: '${role.usersCount} usuarios',
                  ),
                  EkoDetailRow(
                    label: 'Estado',
                    showDivider: false,
                    valueWidget: EkoStatusBadge(
                      label: role.active ? 'Activo' : 'Inactivo',
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'Permisos asignados (${role.permissions.length})',
                    style: theme.textTheme.labelMedium?.copyWith(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: isDark
                          ? EkoColors.darkTextPrimary
                          : EkoColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (role.permissions.isEmpty)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: isDark
                            ? EkoColors.darkSurfaceSecondary
                            : EkoColors.surfaceSecondary,
                        borderRadius: BorderRadius.circular(EkoRadius.sm),
                        border: Border.all(color: borderColor),
                      ),
                      child: Text(
                        'Este rol no tiene permisos asignados actualmente.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: isDark
                              ? EkoColors.darkTextSecondary
                              : EkoColors.textSecondary,
                        ),
                      ),
                    )
                  else
                    Wrap(
                      spacing: 7,
                      runSpacing: 7,
                      children: role.permissions.map((perm) {
                        return Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: chipBg,
                            borderRadius: BorderRadius.circular(EkoRadius.pill),
                          ),
                          child: Text(
                            perm,
                            style: theme.textTheme.labelSmall?.copyWith(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w500,
                              color: chipFg,
                              letterSpacing: 0,
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                ],
              ),
            ),
          ),

          // Pie con botón Cerrar
          Divider(height: 1, color: borderColor),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  EkoGhostButton(
                    label: 'Cerrar',
                    onPressed: () => Navigator.of(context).pop(),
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
