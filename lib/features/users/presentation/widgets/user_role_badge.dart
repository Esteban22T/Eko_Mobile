import 'package:flutter/material.dart';
import '../../../../core/utils/eko_labels.dart';
import '../../../../core/theme/eko_colors.dart';
import '../../../../core/theme/eko_theme.dart';

class UserRoleBadge extends StatelessWidget {
  const UserRoleBadge({
    super.key,
    required this.role,
  });

  final String role;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isAdmin = isEkoAdministratorRole(role);
    final background = isAdmin
        ? (isDark ? EkoColors.darkPrimarySoft : EkoColors.primarySoft)
        : (isDark ? EkoColors.darkSurfaceSecondary : EkoColors.surfaceMuted);
    final foreground = isAdmin
        ? (isDark ? EkoColors.darkPrimaryText : EkoColors.primary)
        : (isDark ? EkoColors.darkTextSecondary : EkoColors.textBodyMuted);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(EkoRadius.pill),
      ),
      child: Text(
        displayEkoRoleName(role),
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: foreground,
              fontWeight: FontWeight.w600,
              letterSpacing: 0,
            ),
      ),
    );
  }
}
