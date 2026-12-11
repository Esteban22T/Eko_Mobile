import 'package:flutter/material.dart';
import '../../../../core/utils/eko_labels.dart';
import '../../../../core/theme/eko_colors.dart';
import '../../../../core/theme/eko_theme.dart';
import '../../../../core/widgets/eko_widgets.dart';
import '../../data/roles_mock_data.dart';

/// Resultado del formulario de creación o edición de un rol.
class RoleFormResult {
  const RoleFormResult({
    required this.name,
    required this.permissions,
  });

  final String name;
  final List<String> permissions;
}

/// Hoja modal de Nuevo Rol / Editar Rol adaptada a pantalla móvil.
class RoleFormSheet extends StatefulWidget {
  const RoleFormSheet({
    super.key,
    this.initialRole,
    this.permissionGroups = kPermissionGroups,
    this.onSubmit,
  });

  final EkoRoleModel? initialRole;
  final List<PermissionGroup> permissionGroups;
  final EkoFormSubmit<RoleFormResult>? onSubmit;

  List<String> get allPermissions =>
      permissionGroups.expand((group) => group.items).toList();

  static Future<RoleFormResult?> show(
    BuildContext context, {
    EkoRoleModel? initialRole,
    List<PermissionGroup> permissionGroups = kPermissionGroups,
    EkoFormSubmit<RoleFormResult>? onSubmit,
  }) {
    return showModalBottomSheet<RoleFormResult>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => RoleFormSheet(
        initialRole: initialRole,
        permissionGroups: permissionGroups,
        onSubmit: onSubmit,
      ),
    );
  }

  @override
  State<RoleFormSheet> createState() => _RoleFormSheetState();
}

class _RoleFormSheetState extends State<RoleFormSheet> {
  late final TextEditingController _nameController;
  late Set<String> _selectedPermissions;
  String? _nameError;
  String? _formError;
  bool _isSubmitting = false;

  bool get _isEditing => widget.initialRole != null;
  bool get _isAdminRole =>
      _isEditing && isEkoAdministratorRole(widget.initialRole!.name);

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(
      text: widget.initialRole == null
          ? ''
          : displayEkoRoleName(widget.initialRole!.name),
    );
    _selectedPermissions = _isAdminRole
        ? widget.allPermissions.toSet()
        : Set<String>.from(widget.initialRole?.permissions ?? const []);
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _togglePermission(String permission) {
    setState(() {
      if (_selectedPermissions.contains(permission)) {
        _selectedPermissions.remove(permission);
      } else {
        _selectedPermissions.add(permission);
      }
    });
  }

  void _toggleGroup(PermissionGroup group) {
    final allSelected = group.items.every(_selectedPermissions.contains);
    setState(() {
      if (allSelected) {
        _selectedPermissions.removeAll(group.items);
      } else {
        _selectedPermissions.addAll(group.items);
      }
    });
  }

  Future<void> _submit() async {
    final trimmed = _nameController.text.trim();
    if (trimmed.isEmpty) {
      setState(() {
        _nameError = 'Ingresa el nombre del rol';
      });
      return;
    }

    final result = RoleFormResult(
      name: trimmed,
      permissions:
          _isAdminRole ? widget.allPermissions : _selectedPermissions.toList(),
    );
    final onSubmit = widget.onSubmit;
    if (onSubmit == null) {
      Navigator.of(context).pop(result);
      return;
    }

    setState(() => _isSubmitting = true);
    Map<String, String>? submitErrors;
    try {
      submitErrors = await onSubmit(result);
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
    if (!mounted) return;
    if (submitErrors != null && submitErrors.isNotEmpty) {
      setState(() {
        _nameError = submitErrors!['name'];
        _formError = submitErrors['form'];
      });
      return;
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final bg = isDark ? EkoColors.darkSurface : EkoColors.background;
    final borderColor = isDark ? EkoColors.darkBorder : EkoColors.border;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    final screenHeight = MediaQuery.sizeOf(context).height;
    final availableHeight =
        (screenHeight - bottomInset).clamp(260.0, screenHeight);

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: availableHeight * 0.9,
        ),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(EkoRadius.modal),
          ),
        ),
        child: Column(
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
                        _isEditing ? 'Editar Rol' : 'Nuevo Rol',
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      EkoIconButton(
                        icon: Icons.close_rounded,
                        tooltip: 'Cerrar',
                        size: 32,
                        onPressed: _isSubmitting
                            ? null
                            : () => Navigator.of(context).pop(),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Divider(height: 1, color: borderColor),

            // Contenido scrollable
            Expanded(
              child: FocusTraversalGroup(
                policy: WidgetOrderTraversalPolicy(),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (_formError != null) ...[
                        EkoBanner(
                          kind: EkoBannerKind.error,
                          message: _formError!,
                        ),
                        const SizedBox(height: 12),
                      ],
                      EkoFormField(
                        label: 'Nombre del rol',
                        required: true,
                        controller: _nameController,
                        placeholder: 'Ej. Recepcionista',
                        errorText: _nameError,
                        enabled: !_isAdminRole,
                        textInputAction: TextInputAction.done,
                        onChanged: (_) {
                          if (_nameError != null) {
                            setState(() {
                              _nameError = null;
                              _formError = null;
                            });
                          }
                        },
                      ),
                      const SizedBox(height: 20),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Permisos y privilegios',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: isDark
                                  ? EkoColors.darkTextPrimary
                                  : EkoColors.textPrimary,
                            ),
                          ),
                          Text(
                            '${_selectedPermissions.length} seleccionados',
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: isDark
                                  ? EkoColors.darkPrimaryText
                                  : EkoColors.primary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      if (_isAdminRole)
                        _AdminLockedNotice(
                          permissions: widget.allPermissions,
                        )
                      else
                        ...widget.permissionGroups.map((group) {
                          final allOn =
                              group.items.every(_selectedPermissions.contains);
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 18),
                            child: _PermissionGroupSection(
                              group: group,
                              selectedPermissions: _selectedPermissions,
                              allSelected: allOn,
                              onToggleAll: () => _toggleGroup(group),
                              onToggleItem: _togglePermission,
                            ),
                          );
                        }),
                    ],
                  ),
                ),
              ),
            ),

            // Pie fijo con acciones
            Divider(height: 1, color: borderColor),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
                child: Row(
                  children: [
                    Expanded(
                      child: EkoGhostButton(
                        label: 'Cancelar',
                        onPressed: _isSubmitting
                            ? null
                            : () => Navigator.of(context).pop(),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: EkoPrimaryButton(
                        label: _isEditing ? 'Guardar Cambios' : 'Crear Rol',
                        compact: true,
                        isLoading: _isSubmitting,
                        loadingLabel: 'Guardando…',
                        onPressed: _isSubmitting ? null : _submit,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PermissionGroupSection extends StatelessWidget {
  const _PermissionGroupSection({
    required this.group,
    required this.selectedPermissions,
    required this.allSelected,
    required this.onToggleAll,
    required this.onToggleItem,
  });

  final PermissionGroup group;
  final Set<String> selectedPermissions;
  final bool allSelected;
  final VoidCallback onToggleAll;
  final ValueChanged<String> onToggleItem;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final headerColor =
        isDark ? EkoColors.darkTextSecondary : EkoColors.textBodyMuted;
    final actionColor = isDark ? EkoColors.darkPrimaryText : EkoColors.primary;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              group.name.toUpperCase(),
              style: theme.textTheme.labelSmall?.copyWith(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.5,
                color: headerColor,
              ),
            ),
            InkWell(
              onTap: onToggleAll,
              borderRadius: BorderRadius.circular(4),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                child: Text(
                  allSelected ? 'Quitar todos' : 'Seleccionar todos',
                  style: theme.textTheme.labelMedium?.copyWith(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: actionColor,
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        LayoutBuilder(
          builder: (context, constraints) {
            final useTwoColumns = constraints.maxWidth >= 520;
            final itemWidth = useTwoColumns
                ? (constraints.maxWidth - 8) / 2
                : constraints.maxWidth;

            return Wrap(
              spacing: 8,
              runSpacing: 8,
              children: group.items.map((permission) {
                final checked = selectedPermissions.contains(permission);
                return SizedBox(
                  width: itemWidth,
                  child: _PermissionCheckboxTile(
                    label: permission,
                    checked: checked,
                    onTap: () => onToggleItem(permission),
                  ),
                );
              }).toList(),
            );
          },
        ),
      ],
    );
  }
}

class _PermissionCheckboxTile extends StatelessWidget {
  const _PermissionCheckboxTile({
    required this.label,
    required this.checked,
    required this.onTap,
  });

  final String label;
  final bool checked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final bg = checked
        ? (isDark ? EkoColors.darkPrimarySoft : EkoColors.primarySoft)
        : (isDark ? EkoColors.darkSurface : EkoColors.background);
    final borderColor = checked
        ? EkoColors.primaryAccent
        : (isDark ? EkoColors.darkBorder : EkoColors.border);
    final textColor = checked
        ? (isDark ? EkoColors.darkPrimaryText : EkoColors.textPrimary)
        : (isDark ? EkoColors.darkTextPrimary : EkoColors.textPrimary);

    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(EkoRadius.sm),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(EkoRadius.sm),
        child: Container(
          constraints: const BoxConstraints(minHeight: 44),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(EkoRadius.sm),
            border: Border.all(color: borderColor, width: 1),
          ),
          child: Row(
            children: [
              SizedBox(
                width: 20,
                height: 20,
                child: Checkbox(
                  value: checked,
                  onChanged: (_) => onTap(),
                  activeColor: EkoColors.primary,
                  checkColor: Colors.white,
                  side: BorderSide(
                    color: isDark
                        ? EkoColors.darkTextSecondary
                        : EkoColors.inputBorder,
                    width: 1.5,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(4),
                  ),
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  label,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontSize: 13,
                    fontWeight: checked ? FontWeight.w500 : FontWeight.w400,
                    color: textColor,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AdminLockedNotice extends StatelessWidget {
  const _AdminLockedNotice({required this.permissions});

  final List<String> permissions;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final borderColor = isDark ? EkoColors.darkBorder : EkoColors.border;
    final chipBg = isDark ? EkoColors.darkPrimarySoft : EkoColors.primarySoft;
    final chipFg = isDark ? EkoColors.darkPrimaryText : EkoColors.primary;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark
            ? EkoColors.darkSurfaceSecondary
            : EkoColors.surfaceSecondary,
        borderRadius: BorderRadius.circular(EkoRadius.md),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'El Administrador tiene todos los permisos y privilegios. Esta asignación no se puede modificar.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: isDark
                  ? EkoColors.darkTextSecondary
                  : EkoColors.textBodyMuted,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: permissions.map((perm) {
              return Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: chipBg,
                  borderRadius: BorderRadius.circular(EkoRadius.pill),
                ),
                child: Text(
                  perm,
                  style: theme.textTheme.labelSmall?.copyWith(
                    fontSize: 11,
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
    );
  }
}
