import 'package:flutter/material.dart';
import '../../../core/theme/eko_colors.dart';
import '../../../core/theme/eko_theme.dart';

/// Pestañas internas del módulo Ventas para alternar entre Clientes y Pagos de Citas.
enum SalesSubTab {
  clients,
  sales,
}

class SalesModuleTabs extends StatelessWidget {
  const SalesModuleTabs({
    super.key,
    required this.activeTab,
    required this.onSelectTab,
  });

  final SalesSubTab activeTab;
  final ValueChanged<SalesSubTab> onSelectTab;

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
          _SalesTabPill(
            label: 'Clientes',
            icon: Icons.people_outline_rounded,
            active: activeTab == SalesSubTab.clients,
            onTap: () => onSelectTab(SalesSubTab.clients),
          ),
          const SizedBox(width: 4),
          _SalesTabPill(
            label: 'Pagos de Citas',
            icon: Icons.receipt_long_outlined,
            active: activeTab == SalesSubTab.sales,
            onTap: () => onSelectTab(SalesSubTab.sales),
          ),
        ],
      ),
    );
  }
}

class _SalesTabPill extends StatelessWidget {
  const _SalesTabPill({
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
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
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
                  size: 15,
                  color: active ? activeFg : inactiveFg,
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelMedium?.copyWith(
                      fontSize: 12.5,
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
