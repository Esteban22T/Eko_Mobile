import 'package:flutter/material.dart';
import '../../../../core/utils/eko_labels.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/theme/eko_colors.dart';
import '../../../../core/theme/eko_theme.dart';
import '../../../../core/state/eko_app_state.dart';
import '../../../../core/widgets/eko_widgets.dart';
import '../../data/roles_mock_data.dart';
import '../widgets/role_detail_sheet.dart';
import '../widgets/role_form_sheet.dart';

/// Vista principal del módulo Roles y Permisos adaptada a móvil.
class RolesScreen extends StatefulWidget {
  const RolesScreen({super.key, required this.appState});

  final EkoAppState appState;

  @override
  State<RolesScreen> createState() => _RolesScreenState();
}

class _RolesScreenState extends State<RolesScreen> {
  final _searchController = TextEditingController();
  late List<EkoRoleModel> _roles;
  String _searchQuery = '';
  String _statusFilter = 'Todos';
  bool _isLoading = false;
  bool _isSaving = false;
  List<PermissionGroup> _permissionGroups = kPermissionGroups;

  bool _hasPermission(String permission) =>
      widget.appState.hasPermission(permission);

  bool get _canAssignPermissions => _hasPermission('Asignar permisos');

  @override
  void initState() {
    super.initState();
    _roles = widget.appState.roles;
    if (!widget.appState.useMockData) _loadRoles();
  }

  Future<void> _loadRoles() async {
    setState(() => _isLoading = true);
    try {
      final response = await widget.appState.api.get('/api/roles');
      final roles = (response['roles'] as List? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(_roleFromJson)
          .toList();
      if (_canAssignPermissions) {
        final permissions = await widget.appState.api.get('/api/permisos');
        final entries = (permissions['permisos'] as List? ?? const [])
            .whereType<Map<String, dynamic>>()
            .toList();
        widget.appState.permissionRecords = entries;
        final grouped = <String, List<String>>{};
        for (final permission in entries) {
          final module = permission['modulo']?.toString() ?? 'Otros';
          grouped.putIfAbsent(module, () => []);
          grouped[module]!.add(permission['nombre']?.toString() ?? '');
        }
        _permissionGroups = grouped.entries
            .map((entry) => PermissionGroup(
                  name: entry.key,
                  items: entry.value.where((name) => name.isNotEmpty).toList(),
                ))
            .toList();
      }
      if (!mounted) return;
      setState(() {
        _roles = roles;
        widget.appState.roles = roles;
        _isLoading = false;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      _showFeedback(error.message);
    }
  }

  EkoRoleModel _roleFromJson(Map<String, dynamic> role) {
    return EkoRoleModel(
      id: role['id'].toString(),
      name: role['nombre']?.toString() ?? '',
      usersCount: (role['usuariosCount'] as num?)?.toInt() ?? 0,
      active: role['activo'] == true,
      permissions: (role['permisos'] as List? ?? const [])
          .map((item) => item.toString())
          .toList(),
    );
  }

  List<int> _permissionIds(List<String> names) {
    final ids = <int>[];
    for (final name in names) {
      final permission = widget.appState.permissionRecords
          .where((item) => item['nombre'] == name)
          .firstOrNull;
      final id = int.tryParse(permission?['id']?.toString() ?? '');
      if (id == null) {
        throw ApiException(
          statusCode: 0,
          message:
              'No se encontró el permiso "$name" en el catálogo de la API.',
        );
      }
      ids.add(id);
    }
    return ids;
  }

  Future<Map<String, String>?> _saveRole(
    RoleFormResult result, {
    EkoRoleModel? existing,
  }) async {
    if (_isSaving) return {'form': 'El guardado ya está en curso.'};
    setState(() => _isSaving = true);
    try {
      final body = {
        'nombre': result.name,
        'permisoIds': _permissionIds(result.permissions),
      };
      final response = existing == null
          ? await widget.appState.api.post('/api/roles', body)
          : await widget.appState.api.put(
              '/api/roles/${existing.id}',
              body,
            );
      final data = response['rol'];
      if (data is! Map<String, dynamic>) {
        throw ApiException(
          statusCode: 0,
          message: existing == null
              ? 'El servidor no devolvió el rol creado.'
              : 'El servidor no devolvió el rol actualizado.',
        );
      }
      final saved = _roleFromJson(data);
      setState(() {
        _roles = existing == null
            ? [..._roles, saved]
            : _roles
                .map((item) => item.id == existing.id ? saved : item)
                .toList();
        widget.appState.roles = _roles;
      });
      _showFeedback(
        existing == null
            ? 'Rol "${displayEkoRoleName(saved.name)}" creado correctamente.'
            : 'Rol "${displayEkoRoleName(saved.name)}" actualizado.',
      );
      return null;
    } on ApiException catch (error) {
      return apiExceptionFieldErrors(
        error,
        fieldKeywords: const {
          'name': ['nombre', 'rol'],
          'form': ['permiso', 'privilegio'],
        },
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<EkoRoleModel> get _filteredRoles {
    final q = _searchQuery.trim().toLowerCase();
    return _roles.where((role) {
      final matchesSearch =
          q.isEmpty || displayEkoRoleName(role.name).toLowerCase().contains(q);
      final matchesStatus = _statusFilter == 'Todos' ||
          (_statusFilter == 'Activo' ? role.active : !role.active);
      return matchesSearch && matchesStatus;
    }).toList();
  }

  void _showFeedback(String message) {
    showEkoToast(context, message);
    widget.appState.recordSuccessfulAction(message);
  }

  Future<void> _openCreateRole() async {
    if (!_hasPermission('Crear roles') || !_canAssignPermissions) {
      _showFeedback('No tienes permiso para crear roles o asignar permisos');
      return;
    }
    final result = await RoleFormSheet.show(
      context,
      permissionGroups: _permissionGroups,
      onSubmit: widget.appState.useMockData ? null : _saveRole,
    );
    if (!mounted || result == null) return;
    if (!widget.appState.useMockData) return;
    if (!_hasPermission('Crear roles') || !_canAssignPermissions) {
      _showFeedback('No tienes permiso para crear roles o asignar permisos');
      return;
    }

    setState(() {
      _roles = [
        ..._roles,
        EkoRoleModel(
          id: 'R-${(_roles.length + 1).toString().padLeft(3, '0')}',
          name: result.name,
          usersCount: 0,
          active: true,
          permissions: result.permissions,
        ),
      ];
      widget.appState.roles = _roles;
      widget.appState.update();
    });
    _showFeedback('Rol "${result.name}" creado correctamente.');
  }

  Future<void> _openEditRole(EkoRoleModel role) async {
    if (!_hasPermission('Editar roles') || !_canAssignPermissions) {
      _showFeedback('No tienes permiso para editar roles o asignar permisos');
      return;
    }
    final result = await RoleFormSheet.show(
      context,
      initialRole: role,
      permissionGroups: _permissionGroups,
      onSubmit: widget.appState.useMockData
          ? null
          : (result) => _saveRole(result, existing: role),
    );
    if (!mounted || result == null) return;
    if (!widget.appState.useMockData) return;
    if (!_hasPermission('Editar roles') || !_canAssignPermissions) {
      _showFeedback('No tienes permiso para editar roles o asignar permisos');
      return;
    }

    setState(() {
      _roles = _roles
          .map((item) => item.id == role.id
              ? item.copyWith(
                  name: result.name,
                  permissions: result.permissions,
                )
              : item)
          .toList();
      widget.appState.roles = _roles;
      widget.appState.update();
    });
    _showFeedback('Rol "${result.name}" actualizado');
  }

  Future<void> _toggleRoleStatus(EkoRoleModel role) async {
    if (!_hasPermission('Cambiar estado rol')) {
      _showFeedback('No tienes permiso para cambiar el estado de roles');
      return;
    }
    if (!widget.appState.useMockData) {
      if (_isSaving) return;
      setState(() => _isSaving = true);
      try {
        await widget.appState.api.patch('/api/roles/${role.id}/estado', {
          'activo': !role.active,
        });
        await _loadRoles();
      } on ApiException catch (error) {
        _showFeedback(error.message);
      } finally {
        if (mounted) setState(() => _isSaving = false);
      }
      return;
    }
    setState(() {
      _roles = _roles
          .map((item) =>
              item.id == role.id ? item.copyWith(active: !item.active) : item)
          .toList();
      widget.appState.roles = _roles;
      widget.appState.update();
    });
    _showFeedback(!role.active ? 'Rol activado' : 'Rol inactivado');
  }

  Future<void> _confirmDeleteRole(EkoRoleModel role) async {
    if (!_hasPermission('Eliminar roles')) {
      _showFeedback('No tienes permiso para eliminar roles');
      return;
    }
    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        final theme = Theme.of(sheetContext);
        final isDark = theme.brightness == Brightness.dark;
        final bg = isDark ? EkoColors.darkSurface : EkoColors.background;
        final borderColor = isDark ? EkoColors.darkBorder : EkoColors.border;

        return Container(
          decoration: BoxDecoration(
            color: bg,
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(EkoRadius.modal),
            ),
          ),
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: borderColor,
                    borderRadius: BorderRadius.circular(EkoRadius.pill),
                  ),
                ),
                const SizedBox(height: 18),
                Container(
                  width: 52,
                  height: 52,
                  decoration: const BoxDecoration(
                    color: EkoColors.errorBg,
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: const Icon(
                    Icons.delete_outline_rounded,
                    color: EkoColors.errorFg,
                    size: 24,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  '¿Eliminar el rol "${displayEkoRoleName(role.name)}"?',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Esta acción no se puede deshacer. Asegúrate de que no haya usuarios activos con este rol.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontSize: 13,
                    color: isDark
                        ? EkoColors.darkTextSecondary
                        : EkoColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 22),
                Row(
                  children: [
                    Expanded(
                      child: EkoGhostButton(
                        label: 'Cancelar',
                        onPressed: () => Navigator.of(sheetContext).pop(false),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: EkoGhostButton(
                        label: 'Sí, eliminar',
                        danger: true,
                        onPressed: () => Navigator.of(sheetContext).pop(true),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
    if (!mounted || confirmed != true) return;
    if (!_hasPermission('Eliminar roles')) {
      _showFeedback('No tienes permiso para eliminar roles');
      return;
    }
    if (!widget.appState.useMockData) {
      if (_isSaving) return;
      setState(() => _isSaving = true);
      try {
        await widget.appState.api.delete('/api/roles/${role.id}');
        setState(() {
          _roles = _roles.where((item) => item.id != role.id).toList();
          widget.appState.roles = _roles;
        });
        _showFeedback('Rol "${displayEkoRoleName(role.name)}" eliminado.');
      } on ApiException catch (error) {
        _showFeedback(error.message);
      } finally {
        if (mounted) setState(() => _isSaving = false);
      }
      return;
    }
    setState(() {
      _roles = _roles.where((item) => item.id != role.id).toList();
      widget.appState.roles = _roles;
      widget.appState.update();
    });
    _showFeedback('Rol "${displayEkoRoleName(role.name)}" eliminado.');
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filteredRoles;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final canCreateRole =
        _hasPermission('Crear roles') && _canAssignPermissions;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 108),
        children: [
          if (_isLoading) const LinearProgressIndicator(),
          // Encabezado + Botón Nuevo Rol
          const EkoPageHeader(
            title: 'Roles y Permisos',
            description:
                'Administra los roles del sistema y sus permisos de acceso',
          ),
          const SizedBox(height: 18),

          // Buscador + Filtros de estado
          EkoSearchInput(
            controller: _searchController,
            placeholder: 'Buscar por nombre...',
            onChanged: (value) => setState(() => _searchQuery = value),
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: ['Todos', 'Activo', 'Inactivo'].map((status) {
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: EkoFilterPill(
                    label: status,
                    active: _statusFilter == status,
                    onTap: () => setState(() => _statusFilter = status),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 18),

          // Listado de roles adaptado a tarjetas móviles
          if (filtered.isEmpty)
            EkoCard(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
              child: Column(
                children: [
                  Icon(
                    Icons.shield_outlined,
                    size: 36,
                    color: isDark
                        ? EkoColors.darkTextSecondary
                        : EkoColors.textSecondary,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'No se encontraron roles',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Ajusta los filtros o busca otro nombre.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            )
          else
            ...filtered.map((role) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _RoleMobileCard(
                  role: role,
                  canChangeStatus: _hasPermission('Cambiar estado rol'),
                  canEdit:
                      _hasPermission('Editar roles') && _canAssignPermissions,
                  canDelete: _hasPermission('Eliminar roles'),
                  onViewDetail: () => RoleDetailSheet.show(context, role),
                  onToggleStatus: () => _toggleRoleStatus(role),
                  onEdit: () => _openEditRole(role),
                  onDelete: () => _confirmDeleteRole(role),
                ),
              );
            }),
        ],
      ),
      floatingActionButton: canCreateRole
          ? EkoPrimaryFloatingActionButton(
              label: 'Nuevo Rol',
              onPressed: _openCreateRole,
            )
          : null,
    );
  }
}

class _RoleMobileCard extends StatelessWidget {
  const _RoleMobileCard({
    required this.role,
    required this.canChangeStatus,
    required this.canEdit,
    required this.canDelete,
    required this.onViewDetail,
    required this.onToggleStatus,
    required this.onEdit,
    required this.onDelete,
  });

  final EkoRoleModel role;
  final bool canChangeStatus;
  final bool canEdit;
  final bool canDelete;
  final VoidCallback onViewDetail;
  final VoidCallback onToggleStatus;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final borderColor = isDark ? EkoColors.darkBorder : EkoColors.border;
    final shieldBg = isDark ? EkoColors.darkPrimarySoft : EkoColors.primarySoft;
    final shieldFg = isDark ? EkoColors.darkPrimaryText : EkoColors.primary;
    final secondaryText =
        isDark ? EkoColors.darkTextSecondary : EkoColors.textSecondary;
    final primaryText =
        isDark ? EkoColors.darkTextPrimary : EkoColors.textPrimary;

    return EkoCard(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Fila superior: ícono escudo + nombre del rol + badge de estado
            Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: shieldBg,
                    borderRadius: BorderRadius.circular(EkoRadius.sm),
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    Icons.shield_outlined,
                    size: 18,
                    color: shieldFg,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    displayEkoRoleName(role.name),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: primaryText,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                EkoStatusBadge(label: role.active ? 'Activo' : 'Inactivo'),
              ],
            ),
            const SizedBox(height: 14),

            // Fila intermedia: métricas de usuarios y permisos
            Row(
              children: [
                Expanded(
                  child: Wrap(
                    spacing: 14,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      RichText(
                        text: TextSpan(
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontSize: 13,
                            color: secondaryText,
                          ),
                          children: [
                            TextSpan(
                              text: '${role.usersCount} ',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: shieldFg,
                              ),
                            ),
                            const TextSpan(text: 'usuarios'),
                          ],
                        ),
                      ),
                      RichText(
                        text: TextSpan(
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontSize: 13,
                            color: secondaryText,
                          ),
                          children: [
                            TextSpan(
                              text: '${role.permissions.length} ',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: primaryText,
                              ),
                            ),
                            const TextSpan(text: 'permisos'),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 14),
            Divider(height: 1, color: borderColor),
            const SizedBox(height: 12),

            // Fila de acciones
            Row(
              children: [
                EkoIconButton(
                  icon: Icons.visibility_outlined,
                  tooltip: 'Ver detalle',
                  onPressed: onViewDetail,
                ),
                if (canEdit) const SizedBox(width: 8),
                if (canEdit)
                  EkoIconButton(
                    icon: Icons.edit_outlined,
                    variant: EkoIconButtonVariant.primary,
                    tooltip: 'Editar rol',
                    onPressed: onEdit,
                  ),
                if (canDelete) ...[
                  const SizedBox(width: 8),
                  EkoIconButton(
                    icon: Icons.delete_outline_rounded,
                    variant: EkoIconButtonVariant.danger,
                    tooltip: 'Eliminar rol',
                    onPressed: onDelete,
                  ),
                ],
                const Spacer(),
                if (canChangeStatus)
                  EkoStatusSwitch(
                    value: role.active,
                    entityLabel: 'rol',
                    onChanged: (_) => onToggleStatus(),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
