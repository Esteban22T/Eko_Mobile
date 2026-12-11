String canonicalEkoRoleName(String role) {
  final normalized = role.trim().toLowerCase();
  return switch (normalized) {
    'empleada' => 'Empleado',
    'administradora' => 'Administrador',
    _ => role.trim(),
  };
}

String displayEkoRoleName(String role) => canonicalEkoRoleName(role);

String normalizeEkoRoleName(String role) =>
    canonicalEkoRoleName(role).toLowerCase();

bool isEkoAdministratorRole(String role) =>
    normalizeEkoRoleName(role) == 'administrador';
