import 'package:flutter/material.dart';
import '../../../../core/theme/eko_colors.dart';
import '../../../../core/theme/eko_theme.dart';
import '../../../../core/widgets/eko_widgets.dart';
import '../../data/users_mock_data.dart';
import 'user_role_badge.dart';

class UserDetailSheet extends StatelessWidget {
  const UserDetailSheet({
    super.key,
    required this.user,
  });

  final EkoUserModel user;

  static Future<void> show(BuildContext context, EkoUserModel user) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => UserDetailSheet(user: user),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final background = isDark ? EkoColors.darkSurface : EkoColors.background;
    final borderColor = isDark ? EkoColors.darkBorder : EkoColors.border;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.88,
      ),
      decoration: BoxDecoration(
        color: background,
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
                  children: [
                    Expanded(
                      child: Text(
                        'Detalle del Usuario',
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
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Row(
                      children: [
                        EkoAvatar(name: user.fullName, size: 48),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                user.fullName,
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                user.email,
                                style: theme.textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  Divider(height: 1, color: borderColor),
                  EkoDetailRow(label: 'Primer nombre', value: user.firstName),
                  EkoDetailRow(
                    label: 'Segundo nombre',
                    value: user.secondName.isEmpty ? '—' : user.secondName,
                  ),
                  EkoDetailRow(
                    label: 'Primer apellido',
                    value: user.firstSurname,
                  ),
                  EkoDetailRow(
                    label: 'Segundo apellido',
                    value:
                        user.secondSurname.isEmpty ? '—' : user.secondSurname,
                  ),
                  EkoDetailRow(
                    label: 'Teléfono',
                    value: user.phone.isEmpty ? '—' : user.phone,
                  ),
                  EkoDetailRow(label: 'Correo electrónico', value: user.email),
                  EkoDetailRow(
                    label: 'Documento',
                    value: user.document.isEmpty
                        ? '—'
                        : '${user.documentType} ${user.document}',
                  ),
                  EkoDetailRow(
                    label: 'Rol',
                    valueWidget: UserRoleBadge(role: user.role),
                  ),
                  if (user.isEmployee) ...[
                    EkoDetailRow(
                      label: 'Cargo',
                      value: user.position.isEmpty ? '—' : user.position,
                    ),
                    EkoDetailRow(
                      label: 'Especialidad',
                      value: user.specialties.isEmpty
                          ? 'No registrada'
                          : user.specialties.join(', '),
                    ),
                  ],
                  EkoDetailRow(
                    label: 'Estado',
                    valueWidget: EkoStatusBadge(
                      label: user.active ? 'Activo' : 'Inactivo',
                    ),
                  ),
                  EkoDetailRow(
                    label: 'Fecha de registro',
                    value: user.createdAt,
                    showDivider: false,
                  ),
                ],
              ),
            ),
          ),
          Divider(height: 1, color: borderColor),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
              child: Align(
                alignment: Alignment.centerRight,
                child: EkoGhostButton(
                  label: 'Cerrar',
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
