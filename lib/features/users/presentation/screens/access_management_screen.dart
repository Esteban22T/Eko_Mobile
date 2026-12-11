import 'package:flutter/material.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/state/eko_app_state.dart';
import '../../../../core/theme/eko_colors.dart';
import '../../../../core/theme/eko_theme.dart';
import '../../../../core/utils/eko_date_format.dart';
import '../../../../core/widgets/eko_widgets.dart';

class AccessManagementScreen extends StatefulWidget {
  const AccessManagementScreen({
    super.key,
    required this.appState,
  });

  final EkoAppState appState;

  @override
  State<AccessManagementScreen> createState() => _AccessManagementScreenState();
}

class _AccessManagementScreenState extends State<AccessManagementScreen> {
  static const _standardDocumentTypes = ['CC', 'CE', 'Pasaporte', 'NIT'];

  late final TextEditingController _firstNameController;
  late final TextEditingController _secondNameController;
  late final TextEditingController _firstSurnameController;
  late final TextEditingController _secondSurnameController;
  late final TextEditingController _phoneController;
  late final TextEditingController _emailController;
  late final TextEditingController _documentController;
  final _currentPasswordController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  late String _savedName;
  late String _savedEmail;
  late String _documentType;
  String? _phoneError;
  int _selectedTab = 0;
  bool _isLoading = false;
  bool _isSaving = false;
  bool _isEditingProfile = false;
  bool _showAllAccessHistory = false;

  String _resolveDocumentType(String? value) {
    final normalized = value?.trim() ?? '';
    if (normalized.isEmpty) return _standardDocumentTypes.first;
    for (final type in _standardDocumentTypes) {
      if (type.toLowerCase() == normalized.toLowerCase()) return type;
    }
    return normalized;
  }

  List<String> get _availableDocumentTypes => {
        ..._standardDocumentTypes,
        _documentType,
      }.toList();

  @override
  void initState() {
    super.initState();
    final user = widget.appState.currentUser;
    _firstNameController = TextEditingController(text: user.firstName);
    _secondNameController = TextEditingController(text: user.secondName);
    _firstSurnameController = TextEditingController(text: user.firstSurname);
    _secondSurnameController = TextEditingController(text: user.secondSurname);
    _phoneController = TextEditingController(text: user.phone);
    _emailController = TextEditingController(text: user.email);
    _documentController = TextEditingController(text: user.document);
    _documentType = _resolveDocumentType(user.documentType);
    _savedName = user.fullName;
    _savedEmail = user.email;
    if (!widget.appState.useMockData) {
      _isLoading = true;
      _refreshProfile();
    }
  }

  @override
  void dispose() {
    _firstNameController.dispose();
    _secondNameController.dispose();
    _firstSurnameController.dispose();
    _secondSurnameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _documentController.dispose();
    _currentPasswordController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  String get _editedName => [
        _firstNameController.text.trim(),
        _secondNameController.text.trim(),
        _firstSurnameController.text.trim(),
        _secondSurnameController.text.trim(),
      ].where((part) => part.isNotEmpty).join(' ');

  Future<void> _refreshProfile() async {
    try {
      await widget.appState.refreshProfile();
      if (!mounted) return;
      final user = widget.appState.currentUser;
      setState(() {
        _firstNameController.text = user.firstName;
        _secondNameController.text = user.secondName;
        _firstSurnameController.text = user.firstSurname;
        _secondSurnameController.text = user.secondSurname;
        _phoneController.text = user.phone;
        _emailController.text = user.email;
        _documentController.text = user.document;
        _documentType = _resolveDocumentType(user.documentType);
        _savedName = user.fullName;
        _savedEmail = user.email;
        _isLoading = false;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      _showFeedback(error.message);
    }
  }

  Future<void> _saveChanges() async {
    if (_isSaving) return;
    final firstName = _firstNameController.text.trim();
    final firstSurname = _firstSurnameController.text.trim();
    final email = _emailController.text.trim();

    if (firstName.isEmpty || firstSurname.isEmpty) {
      _showFeedback('Ingresa el primer nombre y el primer apellido');
      return;
    }
    if (!RegExp(r'^\S+@\S+\.\S+$').hasMatch(email)) {
      _showFeedback('Ingresa un correo electrónico válido');
      return;
    }
    if (widget.appState.useMockData &&
        widget.appState.users.any(
          (user) =>
              user.id != widget.appState.currentUserId &&
              user.email.toLowerCase() == email.toLowerCase(),
        )) {
      _showFeedback('Ese correo ya está registrado');
      return;
    }
    if (_phoneController.text.replaceAll(RegExp(r'\D'), '').length > 10) {
      setState(() => _phoneError = 'El teléfono no puede superar 10 dígitos');
      return;
    }

    final wantsPasswordChange = _currentPasswordController.text.isNotEmpty ||
        _newPasswordController.text.isNotEmpty ||
        _confirmPasswordController.text.isNotEmpty;
    if (wantsPasswordChange) {
      if (_currentPasswordController.text.isEmpty) {
        _showFeedback('Ingresa tu contraseña actual para cambiarla');
        return;
      }
      if (widget.appState.useMockData &&
          _currentPasswordController.text !=
              widget.appState.currentUser.password) {
        _showFeedback('La contraseña actual es incorrecta');
        return;
      }
      if (_newPasswordController.text.length < 6) {
        _showFeedback('La nueva contraseña debe tener al menos 6 caracteres');
        return;
      }
      if (_newPasswordController.text != _confirmPasswordController.text) {
        _showFeedback('La confirmación de contraseña no coincide');
        return;
      }
    }

    setState(() => _isSaving = true);
    try {
      if (widget.appState.useMockData) {
        widget.appState.updateCurrentUser(
          firstName: firstName,
          secondName: _secondNameController.text.trim(),
          firstSurname: firstSurname,
          secondSurname: _secondSurnameController.text.trim(),
          email: email,
          phone: _phoneController.text.trim(),
          documentType: _documentType,
          document: _documentController.text.trim(),
          password: wantsPasswordChange
              ? _newPasswordController.text
              : widget.appState.currentUser.password,
        );
      } else {
        await widget.appState.updateProfile(
          firstName: firstName,
          secondName: _secondNameController.text.trim(),
          firstSurname: firstSurname,
          secondSurname: _secondSurnameController.text.trim(),
          email: email,
          phone: _phoneController.text.trim(),
          documentType: _documentType,
          document: _documentController.text.trim(),
        );
        if (mounted) {
          setState(() {
            _savedName = _editedName;
            _savedEmail = email;
            _isEditingProfile = false;
          });
        }
        if (wantsPasswordChange) {
          await widget.appState.changePassword(
            currentPassword: _currentPasswordController.text,
            newPassword: _newPasswordController.text,
          );
        }
      }
      if (!mounted) return;
      setState(() {
        _savedName = _editedName;
        _savedEmail = email;
      });
      _currentPasswordController.clear();
      _newPasswordController.clear();
      _confirmPasswordController.clear();
      _showFeedback('Cambios guardados correctamente.');
    } on ApiException catch (error) {
      if (!mounted) return;
      _showFeedback(error.message);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  void _showFeedback(String message) {
    showEkoToast(context, message);
    widget.appState.recordSuccessfulAction(message);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return FocusTraversalGroup(
      policy: WidgetOrderTraversalPolicy(),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 28),
        children: [
          if (_isLoading) const LinearProgressIndicator(),
          const EkoPageHeader(
            title: 'Mi perfil',
            description:
                'Consulta y actualiza tus datos personales, cuenta y contraseña.',
          ),
          const SizedBox(height: 18),
          GridView(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 240,
              mainAxisExtent: 86,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
            ),
            children: [
              _AccessSummaryCard(
                label: 'Rol asignado',
                value: widget.appState.currentUserRole,
              ),
              _AccessSummaryCard(
                label: 'Fecha de registro',
                value: widget.appState.currentUser.createdAt,
              ),
              _AccessSummaryCard(
                label: 'Último acceso',
                value: widget.appState.accessHistory.isEmpty
                    ? '—'
                    : formatEkoDateTime(
                        widget.appState.accessHistory.first['fecha'],
                      ),
              ),
              _AccessSummaryCard(
                label: 'Estado de cuenta',
                value:
                    widget.appState.currentUser.active ? 'Activo' : 'Inactivo',
              ),
            ],
          ),
          const SizedBox(height: 18),
          EkoCard(
            child: Column(
              children: [
                Container(
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(
                        color: isDark ? EkoColors.darkBorder : EkoColors.border,
                      ),
                    ),
                  ),
                  child: Row(
                    children: [
                      _AccessTabButton(
                        label: 'Información de cuenta',
                        selected: _selectedTab == 0,
                        onTap: () => setState(() => _selectedTab = 0),
                      ),
                      _AccessTabButton(
                        label: 'Historial de acceso',
                        selected: _selectedTab == 1,
                        onTap: () => setState(() => _selectedTab = 1),
                      ),
                    ],
                  ),
                ),
                if (_selectedTab == 0)
                  _buildAccountTab(theme, isDark)
                else
                  _buildHistoryTab(theme, isDark),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAccountTab(ThemeData theme, bool isDark) {
    final borderColor = isDark ? EkoColors.darkBorder : EkoColors.border;

    if (!_isEditingProfile) {
      final user = widget.appState.currentUser;
      return Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                EkoAvatar(name: _savedName, size: 46),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _savedName,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(_savedEmail, style: theme.textTheme.bodySmall),
                    ],
                  ),
                ),
                EkoStatusBadge(
                  label: user.active ? 'Activo' : 'Inactivo',
                ),
              ],
            ),
            const SizedBox(height: 14),
            Divider(height: 1, color: borderColor),
            EkoDetailRow(
              label: 'Teléfono',
              value: user.phone.isEmpty ? '—' : user.phone,
            ),
            EkoDetailRow(
              label: 'Documento',
              value: user.document.isEmpty
                  ? '—'
                  : '${user.documentType} ${user.document}',
            ),
            EkoDetailRow(
              label: 'Rol',
              value: user.role.isEmpty ? '—' : user.role,
              showDivider: false,
            ),
            const SizedBox(height: 14),
            EkoPrimaryButton(
              label: 'Editar perfil y contraseña',
              icon: Icons.edit_outlined,
              compact: true,
              onPressed: () => setState(() => _isEditingProfile = true),
            ),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              EkoAvatar(name: _savedName, size: 52),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _savedName,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      _savedEmail,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const EkoStatusBadge(label: 'Activo'),
            ],
          ),
          const SizedBox(height: 16),
          Divider(height: 1, color: borderColor),
          const SizedBox(height: 16),
          EkoResponsiveFormRow(
            first: _documentTypeField(isDark),
            second: EkoFormField(
              label: 'Número de documento',
              controller: _documentController,
              placeholder: 'Número de documento',
              keyboardType: TextInputType.number,
            ),
          ),
          const SizedBox(height: 14),
          EkoResponsiveFormRow(
            first: EkoFormField(
              label: 'Primer nombre',
              required: true,
              controller: _firstNameController,
              placeholder: 'Primer nombre',
              textInputAction: TextInputAction.next,
            ),
            second: EkoFormField(
              label: 'Segundo nombre',
              controller: _secondNameController,
              placeholder: 'Segundo nombre',
              textInputAction: TextInputAction.next,
            ),
          ),
          const SizedBox(height: 14),
          EkoResponsiveFormRow(
            first: EkoFormField(
              label: 'Primer apellido',
              required: true,
              controller: _firstSurnameController,
              placeholder: 'Primer apellido',
              textInputAction: TextInputAction.next,
            ),
            second: EkoFormField(
              label: 'Segundo apellido',
              controller: _secondSurnameController,
              placeholder: 'Segundo apellido',
              textInputAction: TextInputAction.next,
            ),
          ),
          const SizedBox(height: 14),
          EkoResponsiveFormRow(
            first: EkoFormField(
              label: 'Teléfono',
              controller: _phoneController,
              placeholder: '3000000000',
              keyboardType: TextInputType.phone,
              errorText: _phoneError,
              onChanged: (value) {
                setState(() {
                  _phoneError = value.replaceAll(RegExp(r'\D'), '').length > 10
                      ? 'El teléfono no puede superar 10 dígitos'
                      : null;
                });
              },
              textInputAction: TextInputAction.next,
            ),
            second: EkoFormField(
              label: 'Correo electrónico de acceso',
              required: true,
              controller: _emailController,
              placeholder: 'correo@ekoplus.co',
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
            ),
          ),
          const SizedBox(height: 20),
          Divider(height: 1, color: borderColor),
          const SizedBox(height: 16),
          Text(
            'Cambiar contraseña (opcional)',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Para actualizar tu contraseña debes confirmar tu contraseña actual.',
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 14),
          EkoResponsiveFormRow(
            first: EkoPasswordField(
              label: 'Contraseña actual',
              controller: _currentPasswordController,
              placeholder: '••••••••',
              textInputAction: TextInputAction.next,
            ),
            second: EkoPasswordField(
              label: 'Nueva contraseña',
              controller: _newPasswordController,
              placeholder: 'Mínimo 6 caracteres',
              textInputAction: TextInputAction.next,
            ),
          ),
          const SizedBox(height: 14),
          EkoPasswordField(
            label: 'Confirmar contraseña',
            controller: _confirmPasswordController,
            placeholder: '••••••••',
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _saveChanges(),
          ),
          const SizedBox(height: 18),
          Wrap(
            alignment: WrapAlignment.end,
            spacing: 10,
            runSpacing: 8,
            children: [
              EkoGhostButton(
                label: 'Cancelar',
                onPressed: _isSaving
                    ? null
                    : () => setState(() => _isEditingProfile = false),
              ),
              EkoPrimaryButton(
                label: 'Guardar cambios',
                compact: true,
                fullWidth: false,
                onPressed: _isSaving ? null : _saveChanges,
                isLoading: _isSaving,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _documentTypeField(bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Tipo de documento',
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
        ),
        const SizedBox(height: 6),
        DropdownButtonFormField<String>(
          initialValue: _documentType,
          isExpanded: true,
          items: _availableDocumentTypes
              .map((type) =>
                  DropdownMenuItem<String>(value: type, child: Text(type)))
              .toList(),
          onChanged: (value) {
            if (value != null) setState(() => _documentType = value);
          },
          decoration: InputDecoration(
            filled: true,
            fillColor: isDark ? EkoColors.darkSurface : EkoColors.background,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          ),
        ),
      ],
    );
  }

  Widget _buildHistoryTab(ThemeData theme, bool isDark) {
    final secondaryText =
        isDark ? EkoColors.darkTextSecondary : EkoColors.textSecondary;
    final history = widget.appState.accessHistory;
    final visibleHistory =
        _showAllAccessHistory ? history : history.take(5).toList();

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Actividad reciente de mi cuenta',
            style: theme.textTheme.titleMedium?.copyWith(
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Eventos recientes registrados en la cuenta.',
            style: theme.textTheme.bodySmall?.copyWith(color: secondaryText),
          ),
          const SizedBox(height: 14),
          if (history.isEmpty)
            const EkoBanner(
              kind: EkoBannerKind.info,
              message: 'No hay eventos de acceso disponibles.',
            ),
          ...visibleHistory.map(
            (entry) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _AccessHistoryCard(
                entry: _AccessLogEntry(
                  event: entry['evento']?.toString() ?? 'Actividad de cuenta',
                  date: formatEkoDateTime(entry['fecha']),
                  result: entry['resultado']?.toString() ?? '—',
                ),
              ),
            ),
          ),
          if (history.length > 5)
            Center(
              child: EkoGhostButton(
                label: _showAllAccessHistory
                    ? 'Mostrar menos'
                    : 'Ver todo el historial',
                onPressed: () => setState(
                  () => _showAllAccessHistory = !_showAllAccessHistory,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _AccessSummaryCard extends StatelessWidget {
  const _AccessSummaryCard({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return EkoCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontSize: 11,
                ),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
          ),
        ],
      ),
    );
  }
}

class _AccessTabButton extends StatelessWidget {
  const _AccessTabButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final activeColor = isDark ? EkoColors.darkPrimaryText : EkoColors.primary;

    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 50),
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: selected ? activeColor : Colors.transparent,
                width: 2,
              ),
            ),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontSize: 12,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  color: selected
                      ? activeColor
                      : (isDark
                          ? EkoColors.darkTextSecondary
                          : EkoColors.textSecondary),
                ),
          ),
        ),
      ),
    );
  }
}

class _AccessLogEntry {
  const _AccessLogEntry({
    required this.event,
    required this.date,
    required this.result,
  });

  final String event;
  final String date;
  final String result;
}

class _AccessHistoryCard extends StatelessWidget {
  const _AccessHistoryCard({required this.entry});

  final _AccessLogEntry entry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final success = entry.result == 'Exitoso';
    final resultBackground = success ? EkoColors.successBg : EkoColors.errorBg;
    final resultForeground = success ? EkoColors.successFg : EkoColors.errorFg;
    final iconColor = isDark ? EkoColors.darkPrimaryText : EkoColors.primary;
    final muted =
        isDark ? EkoColors.darkTextSecondary : EkoColors.textSecondary;

    return EkoCard(
      padding: const EdgeInsets.all(13),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: isDark ? EkoColors.darkPrimarySoft : EkoColors.primarySoft,
              borderRadius: BorderRadius.circular(EkoRadius.sm),
            ),
            alignment: Alignment.center,
            child: Icon(
              success ? Icons.login_rounded : Icons.warning_amber_rounded,
              size: 18,
              color: iconColor,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  entry.event,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  entry.date,
                  style: theme.textTheme.bodySmall?.copyWith(color: muted),
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: resultBackground,
              borderRadius: BorderRadius.circular(EkoRadius.pill),
            ),
            child: Text(
              entry.result,
              style: theme.textTheme.labelSmall?.copyWith(
                color: resultForeground,
                fontSize: 10,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
