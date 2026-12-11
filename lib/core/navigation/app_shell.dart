import 'package:flutter/material.dart';
import '../../features/auth/presentation/screens/login_screen.dart';
import '../../features/dashboard/dashboard_screen.dart';
import '../../features/roles/presentation/screens/roles_screen.dart';
import '../../features/sales/clients_screen.dart';
import '../../features/sales/sales_screen.dart';
import '../../features/services/appointments_screen.dart';
import '../../features/services/schedules_screen.dart';
import '../../features/services/services_catalog_screen.dart';
import '../../features/users/presentation/screens/access_management_screen.dart';
import '../../features/users/presentation/screens/users_screen.dart';
import '../theme/eko_colors.dart';
import '../theme/eko_theme.dart';
import '../state/eko_app_state.dart';
import '../utils/eko_date_format.dart';
import '../widgets/eko_widgets.dart';

/// Destinos disponibles en el menú lateral de EKO+.
enum EkoSection {
  dashboard,
  profile,
  configRoles,
  usersGestion,
  servicesCatalogo,
  servicesAgenda,
  servicesCitas,
  ventasClientes,
  ventasRegistro,
}

class _DrawerGroup {
  const _DrawerGroup({
    required this.key,
    required this.label,
    required this.icon,
    required this.children,
  });

  final String key;
  final String label;
  final IconData icon;
  final List<_DrawerChild> children;
}

class _DrawerChild {
  const _DrawerChild({
    required this.section,
    required this.label,
    required this.icon,
  });

  final EkoSection section;
  final String label;
  final IconData icon;
}

const List<_DrawerGroup> _kNavGroups = [
  _DrawerGroup(
    key: 'config',
    label: 'Configuración',
    icon: Icons.settings_outlined,
    children: [
      _DrawerChild(
        section: EkoSection.configRoles,
        label: 'Roles y Permisos',
        icon: Icons.shield_outlined,
      ),
    ],
  ),
  _DrawerGroup(
    key: 'users',
    label: 'Usuarios',
    icon: Icons.group_outlined,
    children: [
      _DrawerChild(
        section: EkoSection.usersGestion,
        label: 'Gestión de Usuarios',
        icon: Icons.person_outline_rounded,
      ),
    ],
  ),
  _DrawerGroup(
    key: 'services',
    label: 'Servicios',
    icon: Icons.content_cut_rounded,
    children: [
      _DrawerChild(
        section: EkoSection.servicesCatalogo,
        label: 'Catálogo de Servicios',
        icon: Icons.layers_outlined,
      ),
      _DrawerChild(
        section: EkoSection.servicesAgenda,
        label: 'Agenda / Horarios',
        icon: Icons.calendar_today_outlined,
      ),
      _DrawerChild(
        section: EkoSection.servicesCitas,
        label: 'Gestión de Citas',
        icon: Icons.event_note_outlined,
      ),
    ],
  ),
  _DrawerGroup(
    key: 'ventas',
    label: 'Ventas',
    icon: Icons.attach_money_rounded,
    children: [
      _DrawerChild(
        section: EkoSection.ventasClientes,
        label: 'Clientes',
        icon: Icons.people_outline_rounded,
      ),
      _DrawerChild(
        section: EkoSection.ventasRegistro,
        label: 'Registro de Ventas',
        icon: Icons.receipt_long_outlined,
      ),
    ],
  ),
];

/// Contenedor principal con barra superior, menú lateral desplegable (Drawer)
/// y navegación entre las pantallas de la aplicación.
class AppShellScreen extends StatefulWidget {
  const AppShellScreen({
    super.key,
    required this.appState,
    required this.isDarkMode,
    required this.onToggleTheme,
  });

  final EkoAppState appState;
  final bool isDarkMode;
  final VoidCallback onToggleTheme;

  @override
  State<AppShellScreen> createState() => _AppShellScreenState();
}

class _AppShellScreenState extends State<AppShellScreen> {
  final _scaffoldKey = GlobalKey<ScaffoldState>();
  late EkoSection _activeSection;
  bool _navigatingToLogin = false;

  final Map<String, bool> _expandedGroups = {
    'config': true,
    'users': true,
    'services': true,
    'ventas': true,
  };

  @override
  void initState() {
    super.initState();
    widget.appState.addListener(_handleAppStateChanged);
    _activeSection = _canViewSection(EkoSection.dashboard)
        ? EkoSection.dashboard
        : EkoSection.profile;
  }

  @override
  void dispose() {
    widget.appState.removeListener(_handleAppStateChanged);
    super.dispose();
  }

  void _handleAppStateChanged() {
    if (!mounted) return;
    if (widget.appState.currentUserId == null && !_navigatingToLogin) {
      _logout(message: 'La sesión expiró. Inicia sesión nuevamente.');
      return;
    }
    setState(() {
      if (!_canViewSection(_activeSection)) {
        _activeSection = EkoSection.profile;
      }
    });
  }

  bool _canViewSection(EkoSection section) {
    if (section == EkoSection.profile) return true;
    final permission = switch (section) {
      EkoSection.dashboard => 'Ver dashboard',
      EkoSection.configRoles => 'Ver roles',
      EkoSection.usersGestion => 'Ver usuarios',
      EkoSection.servicesCatalogo => 'Ver servicios',
      EkoSection.servicesAgenda => null,
      EkoSection.servicesCitas => 'Ver citas',
      EkoSection.ventasClientes => 'Ver clientes',
      EkoSection.ventasRegistro => 'Ver ventas',
      EkoSection.profile => null,
    };
    if (section == EkoSection.servicesAgenda) {
      return widget.appState.hasPermission('Ver empleados') ||
          widget.appState.hasPermission('Ver disponibilidad');
    }
    return permission != null && widget.appState.hasPermission(permission);
  }

  void _showAccessDenied() {
    if (_scaffoldKey.currentState?.isDrawerOpen ?? false) {
      Navigator.of(context).pop();
    }
    showEkoToast(
      context,
      'No tienes permiso para acceder a esta sección.',
      kind: EkoToastKind.warning,
    );
  }

  String get _currentTitle => switch (_activeSection) {
        EkoSection.dashboard => 'Dashboard',
        EkoSection.profile => 'Mi perfil',
        EkoSection.configRoles => 'Roles y Permisos',
        EkoSection.usersGestion => 'Gestión de Usuarios',
        EkoSection.servicesCatalogo => 'Catálogo de Servicios',
        EkoSection.servicesAgenda => 'Agenda / Horarios',
        EkoSection.servicesCitas => 'Gestión de Citas',
        EkoSection.ventasClientes => 'Clientes',
        EkoSection.ventasRegistro => 'Registro de Ventas',
      };

  void _navigateTo(EkoSection section, {bool closeDrawer = true}) {
    if (!_canViewSection(section)) {
      _showAccessDenied();
      return;
    }
    setState(() => _activeSection = section);
    if (closeDrawer && (_scaffoldKey.currentState?.isDrawerOpen ?? false)) {
      Navigator.of(context).pop();
    }
  }

  void _logout({String? message}) {
    if (_navigatingToLogin) return;
    _navigatingToLogin = true;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(
        builder: (_) => LoginScreen(
          appState: widget.appState,
          isDarkMode: widget.isDarkMode,
          onToggleTheme: widget.onToggleTheme,
          initialMessage: message,
        ),
      ),
      (_) => false,
    );
    widget.appState.clearCurrentUser();
  }

  void _openNotifications() {
    widget.appState.markNotificationsRead();
    showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Cerrar notificaciones',
      barrierColor: Colors.transparent,
      transitionDuration: const Duration(milliseconds: 260),
      pageBuilder: (dialogContext, _, __) {
        final theme = Theme.of(dialogContext);
        final isDark = theme.brightness == Brightness.dark;
        final background = isDark ? EkoColors.darkSurface : Colors.white;
        final borderColor = isDark ? EkoColors.darkBorder : EkoColors.border;
        final screenHeight = MediaQuery.sizeOf(dialogContext).height;
        final maxHeight = (screenHeight * 0.64).clamp(160.0, 520.0).toDouble();

        return SafeArea(
          child: Align(
            alignment: Alignment.topRight,
            child: Padding(
              padding: const EdgeInsets.only(top: 62, left: 12, right: 12),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: 380,
                  maxHeight: maxHeight,
                ),
                child: Material(
                  color: background,
                  elevation: 16,
                  shadowColor: Colors.black.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(15),
                  clipBehavior: Clip.antiAlias,
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(15),
                      border: Border.all(color: borderColor),
                    ),
                    padding: const EdgeInsets.fromLTRB(14, 8, 10, 10),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Notificaciones',
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            if (widget.appState.notifications.isNotEmpty)
                              TextButton(
                                onPressed: widget.appState.clearNotifications,
                                child: const Text('Limpiar'),
                              ),
                            EkoIconButton(
                              icon: Icons.close_rounded,
                              tooltip: 'Cerrar notificaciones',
                              size: 30,
                              onPressed: () =>
                                  Navigator.of(dialogContext).pop(),
                            ),
                          ],
                        ),
                        Divider(height: 1, color: borderColor),
                        const SizedBox(height: 8),
                        AnimatedBuilder(
                          animation: widget.appState,
                          builder: (context, _) {
                            final notifications = widget.appState.notifications;
                            final listHeight = notifications.isEmpty
                                ? 54.0
                                : (notifications.length * 96.0)
                                    .clamp(110.0, 330.0)
                                    .toDouble();
                            return AnimatedSize(
                              duration: const Duration(milliseconds: 180),
                              curve: Curves.easeOutCubic,
                              child: SizedBox(
                                height: listHeight,
                                child: notifications.isEmpty
                                    ? Center(
                                        child: Text(
                                          'No tienes notificaciones por ahora.',
                                          style: theme.textTheme.bodySmall
                                              ?.copyWith(
                                            color: isDark
                                                ? EkoColors.darkTextSecondary
                                                : EkoColors.textSecondary,
                                          ),
                                        ),
                                      )
                                    : ListView.separated(
                                        padding:
                                            const EdgeInsets.only(bottom: 2),
                                        itemCount: notifications.length,
                                        separatorBuilder: (_, __) =>
                                            const SizedBox(height: 8),
                                        itemBuilder: (context, index) {
                                          final notification =
                                              notifications[index];
                                          return Dismissible(
                                            key: ValueKey(notification.id),
                                            direction:
                                                DismissDirection.horizontal,
                                            onDismissed: (_) => widget.appState
                                                .dismissNotification(
                                              notification.id,
                                            ),
                                            background:
                                                _notificationDismissBackground(
                                              isDark,
                                              alignment: Alignment.centerLeft,
                                            ),
                                            secondaryBackground:
                                                _notificationDismissBackground(
                                              isDark,
                                              alignment: Alignment.centerRight,
                                            ),
                                            child: EkoCard(
                                              padding: const EdgeInsets.all(11),
                                              child: Row(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Container(
                                                    width: 34,
                                                    height: 34,
                                                    decoration: BoxDecoration(
                                                      color: isDark
                                                          ? EkoColors
                                                              .darkPrimarySoft
                                                          : EkoColors
                                                              .primarySoft,
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                        EkoRadius.sm,
                                                      ),
                                                    ),
                                                    alignment: Alignment.center,
                                                    child: Icon(
                                                      _notificationIcon(
                                                        notification.category,
                                                      ),
                                                      size: 17,
                                                      color: isDark
                                                          ? EkoColors
                                                              .darkPrimaryText
                                                          : EkoColors.primary,
                                                    ),
                                                  ),
                                                  const SizedBox(width: 9),
                                                  Expanded(
                                                    child: Column(
                                                      crossAxisAlignment:
                                                          CrossAxisAlignment
                                                              .start,
                                                      children: [
                                                        Text(
                                                          notification.title,
                                                          maxLines: 1,
                                                          overflow: TextOverflow
                                                              .ellipsis,
                                                          style: theme.textTheme
                                                              .labelLarge
                                                              ?.copyWith(
                                                            fontWeight:
                                                                FontWeight.w700,
                                                          ),
                                                        ),
                                                        const SizedBox(
                                                          height: 2,
                                                        ),
                                                        Text(
                                                          notification
                                                              .description,
                                                          maxLines: 2,
                                                          overflow: TextOverflow
                                                              .ellipsis,
                                                          style: theme.textTheme
                                                              .bodySmall,
                                                        ),
                                                        const SizedBox(
                                                          height: 3,
                                                        ),
                                                        Text(
                                                          formatEkoRelativeTime(
                                                            notification
                                                                .createdAt,
                                                          ),
                                                          style: theme.textTheme
                                                              .labelSmall
                                                              ?.copyWith(
                                                            color: isDark
                                                                ? EkoColors
                                                                    .darkTextSecondary
                                                                : EkoColors
                                                                    .textSecondary,
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                  IconButton(
                                                    tooltip:
                                                        'Descartar notificación',
                                                    visualDensity:
                                                        VisualDensity.compact,
                                                    onPressed: () => widget
                                                        .appState
                                                        .dismissNotification(
                                                      notification.id,
                                                    ),
                                                    icon: const Icon(
                                                      Icons.close_rounded,
                                                      size: 18,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          );
                                        },
                                      ),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
      transitionBuilder: (context, animation, _, child) {
        final curve = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutBack,
          reverseCurve: Curves.easeInCubic,
        );
        return FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0.06, -0.04),
              end: Offset.zero,
            ).animate(curve),
            child: child,
          ),
        );
      },
    );
  }

  IconData _notificationIcon(String category) => switch (category) {
        'appointment' => Icons.event_available_outlined,
        'payment' => Icons.payments_outlined,
        'user' => Icons.person_outline_rounded,
        'role' => Icons.shield_outlined,
        'service' => Icons.design_services_outlined,
        'profile' => Icons.manage_accounts_outlined,
        _ => Icons.notifications_active_outlined,
      };

  Widget _notificationDismissBackground(
    bool isDark, {
    required Alignment alignment,
  }) {
    return Container(
      alignment: alignment,
      padding: const EdgeInsets.symmetric(horizontal: 18),
      decoration: BoxDecoration(
        color: isDark ? EkoColors.darkPrimarySoft : EkoColors.primarySoft,
        borderRadius: BorderRadius.circular(EkoRadius.card),
      ),
      child: const Icon(
        Icons.delete_outline_rounded,
        color: EkoColors.primary,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final topBarBg = isDark ? EkoColors.darkSurface : EkoColors.background;
    final borderColor = isDark ? EkoColors.darkBorder : EkoColors.border;
    final secondaryText =
        isDark ? EkoColors.darkTextSecondary : EkoColors.textSecondary;

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: isDark ? EkoColors.darkBackground : EkoColors.background,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: topBarBg,
        toolbarHeight: 58,
        titleSpacing: 12,
        shape: Border(
          bottom: BorderSide(color: borderColor, width: 1),
        ),
        title: Row(
          children: [
            EkoIconButton(
              icon: Icons.menu_rounded,
              tooltip: 'Abrir menú',
              size: 34,
              onPressed: () => _scaffoldKey.currentState?.openDrawer(),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                _currentTitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: secondaryText,
                ),
              ),
            ),
          ],
        ),
        actions: [
          EkoIconButton(
            icon: isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
            tooltip: isDark ? 'Modo claro' : 'Modo oscuro',
            size: 34,
            onPressed: widget.onToggleTheme,
          ),
          const SizedBox(width: 8),
          Stack(
            clipBehavior: Clip.none,
            children: [
              EkoIconButton(
                icon: Icons.notifications_none_rounded,
                tooltip: 'Notificaciones',
                size: 34,
                onPressed: _openNotifications,
              ),
              if (widget.appState.unreadNotificationCount > 0)
                Positioned(
                  top: 0,
                  right: 0,
                  child: Container(
                    constraints: const BoxConstraints(
                      minWidth: 17,
                      minHeight: 17,
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    decoration: BoxDecoration(
                      color: EkoColors.primary,
                      borderRadius: BorderRadius.circular(EkoRadius.pill),
                      border: Border.all(color: topBarBg, width: 1.5),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      widget.appState.unreadNotificationCount > 9
                          ? '9+'
                          : '${widget.appState.unreadNotificationCount}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 9,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(width: 8),
          MouseRegion(
            cursor: SystemMouseCursors.click,
            child: GestureDetector(
              onTap: () => _navigateTo(EkoSection.profile),
              child: Tooltip(
                message: 'Mi perfil',
                child: EkoAvatar(
                  name: widget.appState.currentUserName,
                  size: 32,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
        ],
      ),
      drawer: _EkoDrawer(
        activeSection: _activeSection,
        expandedGroups: _expandedGroups,
        userName: widget.appState.currentUserName,
        userRole: widget.appState.currentUserRole,
        allowedSections: EkoSection.values.where(_canViewSection).toSet(),
        onToggleGroup: (key) {
          setState(() {
            _expandedGroups[key] = !(_expandedGroups[key] ?? false);
          });
        },
        onSelectSection: _navigateTo,
        onLogout: _logout,
      ),
      body: SafeArea(
        top: false,
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 220),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          transitionBuilder: (child, animation) => FadeTransition(
            opacity: animation,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0.015, 0),
                end: Offset.zero,
              ).animate(animation),
              child: child,
            ),
          ),
          child: KeyedSubtree(
            key: ValueKey(_activeSection),
            child: _buildBody(),
          ),
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (!_canViewSection(_activeSection)) {
      return AccessManagementScreen(appState: widget.appState);
    }
    switch (_activeSection) {
      case EkoSection.profile:
        return AccessManagementScreen(appState: widget.appState);
      case EkoSection.dashboard:
        return DashboardScreen(appState: widget.appState);
      case EkoSection.configRoles:
        return RolesScreen(appState: widget.appState);
      case EkoSection.usersGestion:
        return UsersScreen(appState: widget.appState);
      case EkoSection.servicesCatalogo:
        return ServicesCatalogScreen(appState: widget.appState);
      case EkoSection.servicesAgenda:
        return SchedulesScreen(appState: widget.appState);
      case EkoSection.servicesCitas:
        return AppointmentsScreen(appState: widget.appState);
      case EkoSection.ventasClientes:
        return ClientsScreen(appState: widget.appState);
      case EkoSection.ventasRegistro:
        return SalesScreen(appState: widget.appState);
    }
  }
}

class _EkoDrawer extends StatelessWidget {
  const _EkoDrawer({
    required this.activeSection,
    required this.expandedGroups,
    required this.userName,
    required this.userRole,
    required this.allowedSections,
    required this.onToggleGroup,
    required this.onSelectSection,
    required this.onLogout,
  });

  final EkoSection activeSection;
  final Map<String, bool> expandedGroups;
  final String userName;
  final String userRole;
  final Set<EkoSection> allowedSections;
  final ValueChanged<String> onToggleGroup;
  final ValueChanged<EkoSection> onSelectSection;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final drawerBg =
        isDark ? EkoColors.darkSidebar : EkoColors.surfaceSecondary;
    final borderColor = isDark ? EkoColors.darkBorder : EkoColors.border;
    final activeBg = isDark ? EkoColors.darkPrimarySoft : EkoColors.primarySoft;
    final activeFg = isDark ? EkoColors.darkPrimaryText : EkoColors.primary;
    final inactiveFg =
        isDark ? EkoColors.darkTextSecondary : EkoColors.textSecondary;
    final primaryText =
        isDark ? EkoColors.darkTextPrimary : EkoColors.textPrimary;

    return Drawer(
      width: 286,
      backgroundColor: drawerBg,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
      child: SafeArea(
        child: Column(
          children: [
            // Cabecera con logo EKO+
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 18),
              decoration: BoxDecoration(
                border: Border(bottom: BorderSide(color: borderColor)),
              ),
              child: const Center(
                child: EkoLogo(size: 78),
              ),
            ),

            // Secciones navegables
            Expanded(
              child: ListView(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                children: [
                  _DrawerNavItem(
                    label: 'Mi perfil',
                    icon: Icons.person_outline_rounded,
                    active: activeSection == EkoSection.profile,
                    activeBg: activeBg,
                    activeFg: activeFg,
                    inactiveFg: inactiveFg,
                    onTap: () => onSelectSection(EkoSection.profile),
                  ),
                  const SizedBox(height: 2),
                  if (allowedSections.contains(EkoSection.dashboard)) ...[
                    _DrawerNavItem(
                      label: 'Dashboard',
                      icon: Icons.dashboard_outlined,
                      active: activeSection == EkoSection.dashboard,
                      activeBg: activeBg,
                      activeFg: activeFg,
                      inactiveFg: inactiveFg,
                      onTap: () => onSelectSection(EkoSection.dashboard),
                    ),
                    const SizedBox(height: 2),
                  ],
                  // Grupos expandibles (Configuración, Usuarios, Servicios, Ventas)
                  ..._kNavGroups
                      .where((group) => group.children.any(
                            (child) => allowedSections.contains(child.section),
                          ))
                      .map((group) {
                    final children = group.children
                        .where(
                            (child) => allowedSections.contains(child.section))
                        .toList();
                    final isExpanded = expandedGroups[group.key] ?? false;
                    final hasActiveChild =
                        children.any((child) => child.section == activeSection);

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _DrawerNavItem(
                          label: group.label,
                          icon: group.icon,
                          active: hasActiveChild,
                          activeBg: activeBg,
                          activeFg: activeFg,
                          inactiveFg: inactiveFg,
                          trailing: Icon(
                            isExpanded
                                ? Icons.keyboard_arrow_up_rounded
                                : Icons.keyboard_arrow_down_rounded,
                            size: 18,
                            color: hasActiveChild ? activeFg : inactiveFg,
                          ),
                          onTap: () => onToggleGroup(group.key),
                        ),
                        if (isExpanded)
                          Container(
                            margin: const EdgeInsets.only(
                              left: 14,
                              top: 1,
                              bottom: 2,
                            ),
                            padding: const EdgeInsets.only(left: 12),
                            decoration: BoxDecoration(
                              border: Border(
                                left: BorderSide(
                                  color: borderColor,
                                  width: 1.5,
                                ),
                              ),
                            ),
                            child: Column(
                              children: children.map((child) {
                                final isChildActive =
                                    child.section == activeSection;
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 1),
                                  child: _DrawerNavItem(
                                    label: child.label,
                                    icon: child.icon,
                                    active: isChildActive,
                                    activeBg: activeBg,
                                    activeFg: activeFg,
                                    inactiveFg: inactiveFg,
                                    compact: true,
                                    onTap: () => onSelectSection(child.section),
                                  ),
                                );
                              }).toList(),
                            ),
                          ),
                      ],
                    );
                  }),
                ],
              ),
            ),

            // Pie de usuario con botón Salir
            Container(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: borderColor)),
              ),
              child: Row(
                children: [
                  EkoAvatar(name: userName, size: 34),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          userName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelMedium?.copyWith(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: primaryText,
                          ),
                        ),
                        Text(
                          userRole,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontSize: 11,
                            color: inactiveFg,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Material(
                    color:
                        isDark ? EkoColors.darkSurface : EkoColors.background,
                    borderRadius: BorderRadius.circular(EkoRadius.sm),
                    child: InkWell(
                      onTap: onLogout,
                      borderRadius: BorderRadius.circular(EkoRadius.sm),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 11,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(EkoRadius.sm),
                          border: Border.all(color: borderColor),
                        ),
                        child: Text(
                          'Salir',
                          style: theme.textTheme.labelMedium?.copyWith(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: activeFg,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DrawerNavItem extends StatelessWidget {
  const _DrawerNavItem({
    required this.label,
    required this.icon,
    required this.active,
    required this.activeBg,
    required this.activeFg,
    required this.inactiveFg,
    required this.onTap,
    this.trailing,
    this.compact = false,
  });

  final String label;
  final IconData icon;
  final bool active;
  final Color activeBg;
  final Color activeFg;
  final Color inactiveFg;
  final VoidCallback onTap;
  final Widget? trailing;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final fg = active ? activeFg : inactiveFg;

    return Material(
      color: active ? activeBg : Colors.transparent,
      borderRadius: BorderRadius.circular(compact ? EkoRadius.sm : 9),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(compact ? EkoRadius.sm : 9),
        child: Container(
          constraints: BoxConstraints(minHeight: compact ? 38 : 42),
          padding: EdgeInsets.symmetric(
            horizontal: 10,
            vertical: compact ? 7 : 9,
          ),
          child: Row(
            children: [
              Icon(icon, size: compact ? 17 : 18, color: fg),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontSize: compact ? 12.5 : 13,
                        fontWeight: active ? FontWeight.w600 : FontWeight.w400,
                        color: fg,
                      ),
                ),
              ),
              if (trailing != null) ...[
                const SizedBox(width: 4),
                trailing!,
              ],
            ],
          ),
        ),
      ),
    );
  }
}
