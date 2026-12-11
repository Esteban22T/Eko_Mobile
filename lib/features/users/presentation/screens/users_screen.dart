import 'package:flutter/material.dart';
import '../../../../core/utils/eko_labels.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/theme/eko_colors.dart';
import '../../../../core/theme/eko_theme.dart';
import '../../../../core/state/eko_app_state.dart';
import '../../../../core/utils/eko_date_format.dart';
import '../../../../core/widgets/eko_widgets.dart';
import '../../../services/data/services_mock_data.dart';
import '../../../roles/data/roles_mock_data.dart';
import '../../data/users_mock_data.dart';
import '../widgets/user_detail_sheet.dart';
import '../widgets/user_form_sheet.dart';
import '../widgets/user_role_badge.dart';

class UsersScreen extends StatefulWidget {
  const UsersScreen({super.key, required this.appState});

  final EkoAppState appState;

  @override
  State<UsersScreen> createState() => _UsersScreenState();
}

class _UsersScreenState extends State<UsersScreen> {
  final _searchController = TextEditingController();
  late List<EkoUserModel> _users;
  String _searchQuery = '';
  String _statusFilter = 'Todos';
  String _roleFilter = 'Todos';
  bool _isLoading = false;
  bool _isSaving = false;

  bool get _canListUsers =>
      widget.appState.hasPermission('Ver usuarios') ||
      widget.appState.hasPermission('Buscar y filtrar Usuarios') ||
      widget.appState.hasPermission('Ver empleados') ||
      widget.appState.hasPermission('Buscar y filtrar Empleado');

  @override
  void initState() {
    super.initState();
    _users = _canListUsers ? widget.appState.users : <EkoUserModel>[];
    if (!widget.appState.useMockData && _canListUsers) _loadUsers();
  }

  Future<void> _loadUsers() async {
    if (!_canListUsers) return;
    setState(() => _isLoading = true);
    try {
      final response = await widget.appState.api.get('/api/usuarios');
      final users = (response['usuarios'] as List? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(_userFromJson)
          .toList();
      if (widget.appState.hasPermission('Asignar rol')) {
        final rolesResponse = await widget.appState.api.get('/api/roles');
        widget.appState.roles = (rolesResponse['roles'] as List? ?? const [])
            .whereType<Map<String, dynamic>>()
            .map((role) => EkoRoleModel(
                  id: role['id'].toString(),
                  name: role['nombre']?.toString() ?? '',
                  usersCount: (role['usuariosCount'] as num?)?.toInt() ?? 0,
                  active: role['activo'] == true,
                  permissions: (role['permisos'] as List? ?? const [])
                      .map((permission) => permission.toString())
                      .toList(),
                ))
            .toList();
      }
      if (widget.appState.hasPermission('Editar usuarios') ||
          widget.appState.hasPermission('Editar empleados')) {
        final specialtiesResponse =
            await widget.appState.api.get('/api/especialidades');
        widget.appState.specialties =
            (specialtiesResponse['especialidades'] as List? ?? const [])
                .whereType<Map<String, dynamic>>()
                .map((specialty) => EkoSpecialtyModel(
                      id: specialty['id'].toString(),
                      name: specialty['nombre']?.toString() ?? '',
                      active: specialty['activo'] == true,
                    ))
                .toList();
      }
      if (!mounted) return;
      setState(() {
        _users = users;
        widget.appState.users = users;
        _isLoading = false;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      _showFeedback(error.message);
    }
  }

  EkoUserModel _userFromJson(Map<String, dynamic> data) {
    final roles = (data['roles'] as List? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map((role) => role['nombre']?.toString() ?? '')
        .where((name) => name.isNotEmpty)
        .toList();
    final specialties = (data['especialidades'] as List? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map((specialty) => specialty['nombre']?.toString() ?? '')
        .where((name) => name.isNotEmpty)
        .toList();
    final services = (data['servicios'] as List? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map((service) => service['nombre']?.toString() ?? '')
        .where((name) => name.isNotEmpty)
        .toList();
    return EkoUserModel(
      id: data['id'].toString(),
      firstName: data['primerNombre']?.toString() ?? '',
      secondName: data['segundoNombre']?.toString() ?? '',
      firstSurname: data['primerApellido']?.toString() ?? '',
      secondSurname: data['segundoApellido']?.toString() ?? '',
      phone: data['telefono']?.toString() ?? '',
      email: data['email']?.toString() ?? '',
      role: roles.firstOrNull ?? '',
      active: data['activo'] == true,
      password: '',
      document: data['documento']?.toString() ?? '',
      documentType: data['tipoDocumento']?.toString() ?? 'CC',
      position: data['cargo']?.toString() ?? '',
      specialties: specialties,
      services: services,
      createdAt: formatEkoDate(
        data['fechaRegistro'],
        fallback: '',
      ),
    );
  }

  int _roleId(String name) {
    final normalizedName = normalizeEkoRoleName(name);
    final role = widget.appState.roles
        .where((item) => normalizeEkoRoleName(item.name) == normalizedName)
        .firstOrNull;
    final id = int.tryParse(role?.id ?? '');
    if (id == null) {
      throw ApiException(
        statusCode: 0,
        message: 'No se encontró el rol "$name" en el catálogo del servidor.',
      );
    }
    return id;
  }

  Future<Map<String, String>?> _saveUser(
    UserFormResult result, {
    EkoUserModel? existing,
  }) async {
    if (_isSaving) return {'form': 'El guardado ya está en curso.'};
    setState(() => _isSaving = true);
    try {
      final body = <String, dynamic>{
        'primerNombre': result.firstName,
        'segundoNombre': result.secondName,
        'primerApellido': result.firstSurname,
        'segundoApellido': result.secondSurname,
        'telefono': result.phone,
        'email': result.email,
        'tipoDocumento': result.documentType,
        'documento': result.document,
        'cargo': result.position,
      };
      if (existing == null) {
        body.addAll({
          'password': result.password,
          'activo': result.active,
          'rolIds': [_roleId(result.role)],
          'especialidadIds': _specialtyIds(result.specialties),
        });
      } else {
        if (result.password.isNotEmpty) body['password'] = result.password;
        if (widget.appState.hasPermission('Cambiar estado usuario') ||
            widget.appState.hasPermission('Cambiar estado empleado')) {
          body['activo'] = result.active;
        }
        if (widget.appState.hasPermission('Editar usuarios') ||
            widget.appState.hasPermission('Editar empleados')) {
          body['especialidadIds'] = _specialtyIds(result.specialties);
        }
        if (result.role != existing.role &&
            widget.appState.hasPermission('Asignar rol')) {
          body['rolIds'] = [_roleId(result.role)];
        }
      }

      final response = existing == null
          ? await widget.appState.api.post('/api/usuarios', body)
          : await widget.appState.api.put(
              '/api/usuarios/${existing.id}',
              body,
            );
      final data = response['usuario'];
      if (data is! Map<String, dynamic>) {
        throw ApiException(
          statusCode: 0,
          message: existing == null
              ? 'El servidor no devolvió el usuario creado.'
              : 'El servidor no devolvió el usuario actualizado.',
        );
      }
      final saved = _userFromJson(data);
      setState(() {
        _users = existing == null
            ? [..._users, saved]
            : _users
                .map((item) => item.id == existing.id ? saved : item)
                .toList();
        widget.appState.users = _users;
        _syncEmployeeSchedules();
      });
      _showFeedback(
        existing == null
            ? 'Usuario "${saved.fullName}" creado correctamente.'
            : 'Usuario "${saved.fullName}" actualizado.',
      );
      return null;
    } on ApiException catch (error) {
      return apiExceptionFieldErrors(
        error,
        fieldKeywords: const {
          'firstName': ['primer nombre', 'primernombre'],
          'firstSurname': ['primer apellido', 'primerapellido'],
          'phone': ['teléfono', 'telefono'],
          'email': ['correo', 'email'],
          'document': ['documento', 'document'],
          'password': ['contraseña', 'password'],
          'role': ['rol'],
          'specialties': ['especialidad'],
          'position': ['cargo'],
          'status': ['estado', 'activo'],
        },
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  List<int> _specialtyIds(List<String> names) {
    return names.map((name) {
      final specialty = widget.appState.specialties
          .where((item) => item.name == name)
          .firstOrNull;
      final id = int.tryParse(specialty?.id ?? '');
      if (id == null) {
        throw ApiException(
          statusCode: 0,
          message:
              'No se encontró la especialidad "$name" en el catálogo del servidor.',
        );
      }
      return id;
    }).toList();
  }

  List<String> _servicesForSpecialties(List<String> names) =>
      widget.appState.services
          .where((service) => names.contains(service.specialty))
          .map((service) => service.name)
          .toList();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<EkoUserModel> get _filteredUsers {
    final query = _searchQuery.trim().toLowerCase();
    return _users.where((user) {
      final matchesSearch = query.isEmpty ||
          user.fullName.toLowerCase().contains(query) ||
          user.document.toLowerCase().contains(query) ||
          user.email.toLowerCase().contains(query) ||
          user.phone.toLowerCase().contains(query);
      final matchesStatus = _statusFilter == 'Todos' ||
          (_statusFilter == 'Activo' ? user.active : !user.active);
      final matchesRole = _roleFilter == 'Todos' || user.role == _roleFilter;
      return matchesSearch && matchesStatus && matchesRole;
    }).toList();
  }

  void _showFeedback(String message) {
    showEkoToast(context, message);
    widget.appState.recordSuccessfulAction(message);
  }

  bool _requirePermission(String permission, String action) {
    if (widget.appState.hasPermission(permission)) return true;
    _showFeedback('No tienes permiso para $action.');
    return false;
  }

  bool _isEmployee(EkoUserModel user) => user.isEmployee;

  bool get _canCreateAnyUser =>
      widget.appState.hasPermission('Crear usuarios') ||
      widget.appState.hasPermission('Crear empleados');

  bool _canEditUser(EkoUserModel user) => widget.appState.hasPermission(
        _isEmployee(user) ? 'Editar empleados' : 'Editar usuarios',
      );

  bool _canChangeUserStatus(EkoUserModel user) => widget.appState.hasPermission(
        _isEmployee(user)
            ? 'Cambiar estado empleado'
            : 'Cambiar estado usuario',
      );

  String _nextUserId() {
    var index = _users.length + 1;
    while (_users
        .any((user) => user.id == 'U-${index.toString().padLeft(3, '0')}')) {
      index++;
    }
    return 'U-${index.toString().padLeft(3, '0')}';
  }

  void _syncEmployeeSchedules() {
    final employeeNames = _users
        .where((user) => user.active && user.isEmployee)
        .map((user) => user.fullName)
        .toSet();
    final schedules = widget.appState.schedules
        .where((schedule) => employeeNames.contains(schedule.employeeName))
        .toList();
    for (final name in employeeNames) {
      if (schedules.any((schedule) => schedule.employeeName == name)) {
        continue;
      }
      schedules.add(
        EkoEmployeeScheduleModel(
          id: 'H-${(schedules.length + 1).toString().padLeft(3, '0')}',
          employeeName: name,
          active: true,
          shifts: {
            for (var day = 1; day <= 7; day++)
              day: EkoDayShift(
                dayOfWeek: day,
                enabled: false,
                startTime: '08:00',
                endTime: '17:00',
              ),
          },
        ),
      );
    }
    widget.appState.schedules = schedules;
    widget.appState.roles = widget.appState.roles
        .map(
          (role) => role.copyWith(
            usersCount: _users.where((user) => user.role == role.name).length,
          ),
        )
        .toList();
  }

  Future<void> _openCreateUser() async {
    if (!_canCreateAnyUser) {
      _showFeedback('No tienes permiso para crear usuarios o empleados.');
      return;
    }
    if (!_requirePermission('Asignar rol', 'asignar un rol al usuario')) return;
    final result = await UserFormSheet.show(
      context,
      roleOptions: {
        ...widget.appState.roles
            .where((role) => role.active)
            .map((role) => role.name),
        ...widget.appState.users.map((user) => user.role),
      }.toList(),
      specialtyOptions: widget.appState.specialties
          .where((specialty) => specialty.active)
          .map((specialty) => specialty.name)
          .toList(),
      canAssignRole: widget.appState.hasPermission('Asignar rol'),
      canChangeStatus:
          widget.appState.hasPermission('Cambiar estado usuario') ||
              widget.appState.hasPermission('Cambiar estado empleado'),
      existingEmails: _users.map((user) => user.email).toList(),
      onSubmit: widget.appState.useMockData ? null : _saveUser,
    );
    if (!mounted || result == null) return;
    if (!widget.appState.useMockData) return;
    final canCreate = isEmployeeRole(result.role)
        ? widget.appState.hasPermission('Crear empleados') ||
            widget.appState.hasPermission('Crear usuarios')
        : widget.appState.hasPermission('Crear usuarios');
    if (!canCreate) {
      _showFeedback('No tienes permiso para crear este tipo de cuenta.');
      return;
    }
    if (!_requirePermission('Asignar rol', 'asignar un rol al usuario')) return;
    setState(() {
      _users = [
        ..._users,
        EkoUserModel(
          id: _nextUserId(),
          firstName: result.firstName,
          secondName: result.secondName,
          firstSurname: result.firstSurname,
          secondSurname: result.secondSurname,
          phone: result.phone,
          email: result.email,
          role: result.role,
          active: result.active,
          password: result.password,
          documentType: result.documentType,
          document: result.document,
          position: result.position,
          specialties: result.specialties,
          services: _servicesForSpecialties(result.specialties),
          createdAt: formatEkoDate(DateTime.now(), fallback: ''),
        ),
      ];
      widget.appState.users = _users;
      _syncEmployeeSchedules();
      widget.appState.update();
    });
    _showFeedback('Usuario "${_users.last.fullName}" creado correctamente.');
  }

  Future<void> _openEditUser(EkoUserModel user) async {
    final editPermission =
        _isEmployee(user) ? 'Editar empleados' : 'Editar usuarios';
    if (!_requirePermission(editPermission, 'editar usuarios')) return;
    final result = await UserFormSheet.show(
      context,
      roleOptions: {
        user.role,
        ...widget.appState.roles
            .where((role) => role.active)
            .map((role) => role.name),
      }.toList(),
      specialtyOptions: {
        ...user.specialties,
        ...widget.appState.specialties
            .where((specialty) => specialty.active)
            .map((specialty) => specialty.name),
      }.toList(),
      initialUser: user,
      canAssignRole: widget.appState.hasPermission('Asignar rol'),
      canChangeStatus:
          widget.appState.hasPermission('Cambiar estado usuario') ||
              widget.appState.hasPermission('Cambiar estado empleado'),
      existingEmails: _users
          .where((item) => item.id != user.id)
          .map((item) => item.email)
          .toList(),
      onSubmit: widget.appState.useMockData
          ? null
          : (result) => _saveUser(result, existing: user),
    );
    if (!mounted || result == null) return;
    if (!widget.appState.useMockData) return;
    if (!_requirePermission(editPermission, 'editar usuarios')) return;
    setState(() {
      _users = _users.map((item) {
        if (item.id != user.id) return item;
        return item.copyWith(
          firstName: result.firstName,
          secondName: result.secondName,
          firstSurname: result.firstSurname,
          secondSurname: result.secondSurname,
          phone: result.phone,
          email: result.email,
          role: result.role,
          active: result.active,
          password: result.password.isEmpty ? item.password : result.password,
          documentType: result.documentType,
          document: result.document,
          position: result.position,
          specialties: result.specialties,
          services: _servicesForSpecialties(result.specialties),
        );
      }).toList();
      widget.appState.users = _users;
      _syncEmployeeSchedules();
      widget.appState.update();
    });
    _showFeedback(
        'Usuario "${result.firstName} ${result.firstSurname}" actualizado');
  }

  Future<void> _toggleUserStatus(EkoUserModel user) async {
    final statusPermission = _isEmployee(user)
        ? 'Cambiar estado empleado'
        : 'Cambiar estado usuario';
    if (!_requirePermission(
      statusPermission,
      'cambiar el estado de usuarios',
    )) {
      return;
    }
    if (user.id == widget.appState.currentUserId) {
      _showFeedback('No puedes cambiar el estado de tu propia cuenta');
      return;
    }
    if (!widget.appState.useMockData) {
      if (_isSaving) return;
      setState(() => _isSaving = true);
      try {
        await widget.appState.api.patch('/api/usuarios/${user.id}/estado', {
          'activo': !user.active,
        });
        setState(() {
          _users = _users
              .map((item) => item.id == user.id
                  ? item.copyWith(active: !user.active)
                  : item)
              .toList();
          widget.appState.users = _users;
        });
        _showFeedback(user.active ? 'Usuario inactivado' : 'Usuario activado');
      } on ApiException catch (error) {
        _showFeedback(error.message);
      } finally {
        if (mounted) setState(() => _isSaving = false);
      }
      return;
    }
    setState(() {
      _users = _users
          .map(
            (item) =>
                item.id == user.id ? item.copyWith(active: !item.active) : item,
          )
          .toList();
      widget.appState.users = _users;
      _syncEmployeeSchedules();
      widget.appState.update();
    });
    _showFeedback(user.active ? 'Usuario inactivado' : 'Usuario activado');
  }

  Future<void> _confirmDeleteUser(EkoUserModel user) async {
    if (!_requirePermission('Eliminar usuarios', 'eliminar usuarios')) return;
    if (user.id == widget.appState.currentUserId) {
      _showFeedback('No puedes eliminar la cuenta con la que iniciaste sesión');
      return;
    }
    if (_isSaving) return;
    var isDeleting = false;
    String? deleteError;
    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        final theme = Theme.of(sheetContext);
        final isDark = theme.brightness == Brightness.dark;
        final background =
            isDark ? EkoColors.darkSurface : EkoColors.background;
        final borderColor = isDark ? EkoColors.darkBorder : EkoColors.border;

        return StatefulBuilder(
          builder: (context, setModalState) => Container(
            decoration: BoxDecoration(
              color: background,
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
                    '¿Eliminar a "${user.fullName}"?',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'No se puede eliminar si tiene citas pendientes o activas, historial de citas o turnos asociados.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium,
                  ),
                  if (deleteError != null) ...[
                    const SizedBox(height: 14),
                    EkoBanner(
                      kind: EkoBannerKind.error,
                      message: deleteError!,
                    ),
                  ],
                  const SizedBox(height: 22),
                  Row(
                    children: [
                      Expanded(
                        child: EkoGhostButton(
                          label: 'Cancelar',
                          onPressed: isDeleting
                              ? null
                              : () => Navigator.of(sheetContext).pop(false),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: EkoGhostButton(
                          label: isDeleting ? 'Eliminando…' : 'Sí, eliminar',
                          danger: true,
                          onPressed: isDeleting
                              ? null
                              : () async {
                                  setModalState(() {
                                    isDeleting = true;
                                    deleteError = null;
                                  });
                                  try {
                                    if (!widget.appState.useMockData) {
                                      await widget.appState.api
                                          .delete('/api/usuarios/${user.id}');
                                    }
                                    if (!mounted) return;
                                    Navigator.of(sheetContext).pop(true);
                                  } on ApiException catch (error) {
                                    if (!sheetContext.mounted) return;
                                    setModalState(() {
                                      isDeleting = false;
                                      deleteError = error.message;
                                    });
                                  }
                                },
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
    if (!mounted || confirmed != true) return;

    setState(() {
      _users = _users.where((item) => item.id != user.id).toList();
      widget.appState.users = _users;
      if (widget.appState.useMockData) {
        _syncEmployeeSchedules();
        widget.appState.update();
      }
    });
    _showFeedback('Usuario "${user.fullName}" eliminado.');
  }

  @override
  Widget build(BuildContext context) {
    final users = _filteredUsers;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final secondaryText =
        isDark ? EkoColors.darkTextSecondary : EkoColors.textSecondary;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 108),
        children: [
          if (_isLoading) const LinearProgressIndicator(),
          const EkoPageHeader(
            title: 'Gestión de Usuarios',
            description: 'Administra los usuarios y roles del sistema',
          ),
          const SizedBox(height: 18),
          EkoSearchInput(
            controller: _searchController,
            placeholder: 'Buscar por nombre, documento, correo o teléfono...',
            onChanged: (value) => setState(() => _searchQuery = value),
          ),
          const SizedBox(height: 12),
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
          const SizedBox(height: 10),
          EkoAdvancedFilterPanel(
            activeCount: _roleFilter == 'Todos' ? 0 : 1,
            child: _UserFilterField(
              label: 'Rol',
              value: _roleFilter,
              options: [
                'Todos',
                ...widget.appState.roles.map((role) => role.name).toSet(),
              ],
              onChanged: (value) {
                if (value != null) setState(() => _roleFilter = value);
              },
            ),
          ),
          const SizedBox(height: 18),
          if (users.isEmpty)
            EkoCard(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
              child: Column(
                children: [
                  Icon(
                    Icons.person_search_outlined,
                    size: 36,
                    color: secondaryText,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'No se encontraron usuarios',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Ajusta los datos de búsqueda o los filtros.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            )
          else
            ...users.map(
              (user) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _UserMobileCard(
                  user: user,
                  canChangeStatus: _canChangeUserStatus(user) &&
                      user.id != widget.appState.currentUserId,
                  canEdit: _canEditUser(user),
                  canDelete: widget.appState.hasPermission('Eliminar usuarios'),
                  onViewDetail: () => UserDetailSheet.show(context, user),
                  onToggleStatus: () => _toggleUserStatus(user),
                  onEdit: () => _openEditUser(user),
                  onDelete: () => _confirmDeleteUser(user),
                ),
              ),
            ),
        ],
      ),
      floatingActionButton:
          _canCreateAnyUser && widget.appState.hasPermission('Asignar rol')
              ? EkoPrimaryFloatingActionButton(
                  label: 'Nuevo Usuario',
                  onPressed: _openCreateUser,
                )
              : null,
    );
  }
}

class _UserFilterField extends StatelessWidget {
  const _UserFilterField({
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
  });

  final String label;
  final String value;
  final List<String> options;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: theme.textTheme.labelMedium?.copyWith(
            fontSize: 12,
            color: isDark ? EkoColors.darkTextPrimary : EkoColors.textPrimary,
          ),
        ),
        const SizedBox(height: 6),
        DropdownButtonFormField<String>(
          initialValue: value,
          isExpanded: true,
          items: options
              .map(
                (option) => DropdownMenuItem<String>(
                  value: option,
                  child: Text(
                    option == 'Todos'
                        ? 'Todos ${label.toLowerCase() == 'rol' ? 'los roles' : 'los estados'}'
                        : option,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              )
              .toList(),
          onChanged: onChanged,
          decoration: InputDecoration(
            filled: true,
            fillColor: isDark ? EkoColors.darkSurface : EkoColors.background,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
          ),
        ),
      ],
    );
  }
}

class _UserMobileCard extends StatelessWidget {
  const _UserMobileCard({
    required this.user,
    required this.canChangeStatus,
    required this.canEdit,
    required this.canDelete,
    required this.onViewDetail,
    required this.onToggleStatus,
    required this.onEdit,
    required this.onDelete,
  });

  final EkoUserModel user;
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

    return EkoCard(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                EkoAvatar(name: user.fullName, size: 42),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user.fullName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        user.email,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 14,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                UserRoleBadge(role: user.role),
                _UserMetaItem(
                  icon: Icons.badge_outlined,
                  value: user.document.isEmpty ? '—' : user.document,
                ),
                _UserMetaItem(
                  icon: Icons.phone_outlined,
                  value: user.phone,
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                EkoStatusBadge(label: user.active ? 'Activo' : 'Inactivo'),
              ],
            ),
            const SizedBox(height: 12),
            Divider(height: 1, color: borderColor),
            const SizedBox(height: 10),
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
                    tooltip: 'Editar usuario',
                    onPressed: onEdit,
                  ),
                if (canDelete) ...[
                  const SizedBox(width: 8),
                  EkoIconButton(
                    icon: Icons.delete_outline_rounded,
                    variant: EkoIconButtonVariant.danger,
                    tooltip: 'Eliminar usuario',
                    onPressed: onDelete,
                  ),
                ],
                const Spacer(),
                if (canChangeStatus)
                  EkoStatusSwitch(
                    value: user.active,
                    entityLabel: 'usuario',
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

class _UserMetaItem extends StatelessWidget {
  const _UserMetaItem({
    required this.icon,
    required this.value,
  });

  final IconData icon;
  final String value;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          icon,
          size: 14,
          color: isDark ? EkoColors.darkTextSecondary : EkoColors.textSecondary,
        ),
        const SizedBox(width: 4),
        Text(
          value,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 12),
        ),
      ],
    );
  }
}
