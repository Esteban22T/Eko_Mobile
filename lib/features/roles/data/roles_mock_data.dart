/// Grupo de permisos del sistema EKO+, fiel a `src/data/permissions.ts`.
class PermissionGroup {
  const PermissionGroup({
    required this.name,
    required this.items,
  });

  final String name;
  final List<String> items;
}

/// Modelo de presentación reutilizable para un rol.
class EkoRoleModel {
  const EkoRoleModel({
    required this.id,
    required this.name,
    required this.usersCount,
    required this.active,
    required this.permissions,
  });

  final String id;
  final String name;
  final int usersCount;
  final bool active;
  final List<String> permissions;

  EkoRoleModel copyWith({
    String? id,
    String? name,
    int? usersCount,
    bool? active,
    List<String>? permissions,
  }) {
    return EkoRoleModel(
      id: id ?? this.id,
      name: name ?? this.name,
      usersCount: usersCount ?? this.usersCount,
      active: active ?? this.active,
      permissions: permissions ?? this.permissions,
    );
  }
}

/// Catálogo de permisos agrupados por módulo.
const List<PermissionGroup> kPermissionGroups = [
  PermissionGroup(
    name: 'Configuración',
    items: [
      'Buscar y filtrar Roles',
      'Ver roles',
      'Crear roles',
      'Editar roles',
      'Eliminar roles',
      'Cambiar estado rol',
      'Asignar permisos',
    ],
  ),
  PermissionGroup(
    name: 'Usuarios',
    items: [
      'Buscar y filtrar Usuarios',
      'Ver usuarios',
      'Crear usuarios',
      'Editar usuarios',
      'Eliminar usuarios',
      'Cambiar estado usuario',
      'Asignar rol',
    ],
  ),
  PermissionGroup(
    name: 'Servicios',
    items: [
      'Buscar y filtrar Servicios',
      'Ver servicios',
      'Crear servicios',
      'Editar servicios',
      'Cambiar estado servicio',
      'Eliminar servicios',
    ],
  ),
  PermissionGroup(
    name: 'Empleados',
    items: [
      'Buscar y filtrar Empleados',
      'Ver empleados',
      'Crear empleados',
      'Editar empleados',
      'Cambiar estado empleado',
      'Ver disponibilidad',
    ],
  ),
  PermissionGroup(
    name: 'Citas',
    items: [
      'Buscar y filtrar Citas',
      'Ver citas',
      'Crear citas',
      'Editar citas',
      'Cambiar estado cita',
    ],
  ),
  PermissionGroup(
    name: 'Clientes',
    items: [
      'Buscar y filtrar Clientes',
      'Ver clientes',
      'Crear clientes',
      'Editar clientes',
      'Cambiar estado cliente',
      'Eliminar clientes',
    ],
  ),
  PermissionGroup(
    name: 'Ventas',
    items: [
      'Buscar y filtrar Ventas',
      'Ver ventas',
      'Crear ventas',
      'Editar ventas',
      'Anular ventas',
    ],
  ),
  PermissionGroup(
    name: 'Dashboard',
    items: [
      'Ver dashboard',
      'Generar reportes',
    ],
  ),
];

List<String> get kAllPermissionNames =>
    kPermissionGroups.expand((group) => group.items).toList();

/// Datos de ejemplo iniciales inspirados en las capturas del módulo.
List<EkoRoleModel> buildInitialMockRoles() {
  return [
    EkoRoleModel(
      id: 'R-001',
      name: 'Administrador',
      usersCount: 1,
      active: true,
      permissions: kAllPermissionNames,
    ),
    const EkoRoleModel(
      id: 'R-002',
      name: 'Empleado',
      usersCount: 1,
      active: false,
      permissions: [],
    ),
  ];
}
