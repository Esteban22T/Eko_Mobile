import 'package:flutter/material.dart';
import '../../../core/theme/eko_colors.dart';
import '../../../core/theme/eko_theme.dart';

/// Pestañas internas del módulo Servicios para alternar fácilmente entre
/// Agenda / Horarios, Catálogo de Servicios y Gestión de Citas.
enum ServicesSubTab {
  agenda,
  catalog,
  appointments,
}

class ServicesModuleTabs extends StatelessWidget {
  const ServicesModuleTabs({
    super.key,
    required this.activeTab,
    required this.onSelectTab,
  });

  final ServicesSubTab activeTab;
  final ValueChanged<ServicesSubTab> onSelectTab;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final containerBg =
        isDark ? EkoColors.darkSurfaceSecondary : EkoColors.surfaceSecondary;
    final borderColor = isDark ? EkoColors.darkBorder : EkoColors.border;

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: containerBg,
        borderRadius: BorderRadius.circular(EkoRadius.md),
        border: Border.all(color: borderColor, width: 1),
      ),
      child: Row(
        children: [
          _TabPill(
            label: 'Agenda',
            icon: Icons.calendar_today_outlined,
            active: activeTab == ServicesSubTab.agenda,
            onTap: () => onSelectTab(ServicesSubTab.agenda),
          ),
          const SizedBox(width: 4),
          _TabPill(
            label: 'Catálogo',
            icon: Icons.layers_outlined,
            active: activeTab == ServicesSubTab.catalog,
            onTap: () => onSelectTab(ServicesSubTab.catalog),
          ),
          const SizedBox(width: 4),
          _TabPill(
            label: 'Citas',
            icon: Icons.event_note_outlined,
            active: activeTab == ServicesSubTab.appointments,
            onTap: () => onSelectTab(ServicesSubTab.appointments),
          ),
        ],
      ),
    );
  }
}

class _TabPill extends StatelessWidget {
  const _TabPill({
    required this.label,
    required this.icon,
    required this.active,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final activeBg = isDark ? EkoColors.darkPrimarySoft : EkoColors.primarySoft;
    final activeFg = isDark ? EkoColors.darkPrimaryText : EkoColors.primary;
    final inactiveFg =
        isDark ? EkoColors.darkTextSecondary : EkoColors.textSecondary;

    return Expanded(
      child: Material(
        color: active ? activeBg : Colors.transparent,
        borderRadius: BorderRadius.circular(EkoRadius.sm),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(EkoRadius.sm),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(EkoRadius.sm),
              border: active
                  ? Border.all(color: EkoColors.primaryAccent, width: 1)
                  : null,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  icon,
                  size: 14,
                  color: active ? activeFg : inactiveFg,
                ),
                const SizedBox(width: 5),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelMedium?.copyWith(
                      fontSize: 12,
                      fontWeight: active ? FontWeight.w600 : FontWeight.w500,
                      color: active ? activeFg : inactiveFg,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
