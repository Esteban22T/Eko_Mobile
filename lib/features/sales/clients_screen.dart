import 'package:flutter/material.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/eko_colors.dart';
import '../../core/theme/eko_theme.dart';
import '../../core/state/eko_app_state.dart';
import '../../core/utils/eko_date_format.dart';
import '../../core/widgets/eko_widgets.dart';
import 'data/sales_mock_data.dart';
import 'widgets/client_detail_sheet.dart';
import 'widgets/client_form_sheet.dart';

/// Vista 1 del módulo Ventas: Clientes.
class ClientsScreen extends StatefulWidget {
  const ClientsScreen({super.key, required this.appState});

  final EkoAppState appState;

  @override
  State<ClientsScreen> createState() => _ClientsScreenState();
}

class _ClientsScreenState extends State<ClientsScreen> {
  final _searchController = TextEditingController();
  late List<EkoClientModel> _clients;
  String _searchQuery = '';
  String _statusFilter = 'Todos';
  bool _isLoading = false;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _clients = widget.appState.clients;
    if (!widget.appState.useMockData) _loadClients();
  }

  Future<void> _loadClients() async {
    setState(() => _isLoading = true);
    try {
      final response = await widget.appState.api.get('/api/clientes');
      final clients = (response['clientes'] as List? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(_clientFromJson)
          .toList();
      if (!mounted) return;
      setState(() {
        _clients = clients;
        widget.appState.clients = clients;
        _isLoading = false;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      _showFeedback(error.message);
    }
  }

  EkoClientModel _clientFromJson(
    Map<String, dynamic> data, {
    List<EkoClientAppointmentHistory> history = const [],
  }) {
    return EkoClientModel(
      id: data['id'].toString(),
      firstName: data['primerNombre']?.toString() ?? '',
      secondName: data['segundoNombre']?.toString() ?? '',
      firstSurname: data['primerApellido']?.toString() ?? '',
      secondSurname: data['segundoApellido']?.toString() ?? '',
      phone: data['telefono']?.toString() ?? '',
      email: data['email']?.toString() ?? '',
      document: data['documento']?.toString() ?? '',
      documentType: data['tipoDocumento']?.toString() ?? 'CC',
      notes: data['notas']?.toString() ?? '',
      visits: (data['visitas'] as num?)?.toInt() ?? 0,
      active: data['activo'] == true,
      createdAt: formatEkoDate(
        data['fechaRegistro'],
        fallback: '',
      ),
      history: history,
    );
  }

  Future<void> _openClientDetail(EkoClientModel client) async {
    var detail = client;
    if (!widget.appState.useMockData) {
      try {
        final response =
            await widget.appState.api.get('/api/clientes/${client.id}');
        final data = response['cliente'];
        if (data is! Map<String, dynamic>) {
          throw const ApiException(
            statusCode: 0,
            message: 'El servidor no devolvió el detalle del cliente.',
          );
        }
        final history = (data['historialCitas'] as List? ?? const [])
            .whereType<Map<String, dynamic>>()
            .map((item) => EkoClientAppointmentHistory(
                  dateTimeLabel:
                      '${formatEkoDate(item['fecha'])} · ${formatEkoTime(item['hora'])}',
                  servicesLabel: item['servicios'] is List
                      ? (item['servicios'] as List).join(', ')
                      : item['servicios']?.toString() ?? '',
                  status: item['estado']?.toString() ?? '',
                  notes: item['observaciones']?.toString() ?? '',
                ))
            .toList();
        detail = _clientFromJson(data, history: history);
      } on ApiException catch (error) {
        _showFeedback(error.message);
        return;
      }
    }
    if (mounted) ClientDetailSheet.show(context, detail);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<EkoClientModel> get _filteredClients {
    final q = _searchQuery.trim().toLowerCase();
    return _clients.where((client) {
      final matchesSearch = q.isEmpty ||
          client.fullName.toLowerCase().contains(q) ||
          client.document.toLowerCase().contains(q) ||
          client.phone.toLowerCase().contains(q) ||
          client.email.toLowerCase().contains(q);
      final matchesStatus = _statusFilter == 'Todos' ||
          (_statusFilter == 'Activo' ? client.active : !client.active);
      return matchesSearch && matchesStatus;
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

  Future<Map<String, String>?> _saveClient(
    ClientFormResult result, {
    EkoClientModel? existing,
  }) async {
    if (_isSaving) return {'form': 'El guardado ya está en curso.'};
    setState(() => _isSaving = true);
    try {
      final body = {
        'primerNombre': result.firstName,
        'segundoNombre': result.secondName,
        'primerApellido': result.firstSurname,
        'segundoApellido': result.secondSurname,
        'telefono': result.phone,
        'email': result.email,
        'documento': result.document,
        'tipoDocumento': result.documentType,
        'notas': result.notes,
        if (existing == null ||
            widget.appState.hasPermission('Cambiar estado cliente'))
          'activo': result.active,
      };
      final response = existing == null
          ? await widget.appState.api.post('/api/clientes', body)
          : await widget.appState.api.put(
              '/api/clientes/${existing.id}',
              body,
            );
      final data = response['cliente'];
      if (data is! Map<String, dynamic>) {
        throw ApiException(
          statusCode: 0,
          message: existing == null
              ? 'El servidor no devolvió el cliente creado.'
              : 'El servidor no devolvió el cliente actualizado.',
        );
      }
      final saved = _clientFromJson(data);
      setState(() {
        _clients = existing == null
            ? [..._clients, saved]
            : _clients
                .map((item) => item.id == existing.id ? saved : item)
                .toList();
        widget.appState.clients = _clients;
      });
      _showFeedback(
        existing == null
            ? 'Cliente "${saved.fullName}" registrado correctamente.'
            : 'Cliente "${saved.fullName}" actualizado.',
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
        },
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _openCreateClient() async {
    if (!_requirePermission('Crear clientes', 'crear clientes')) return;
    final result = await ClientFormSheet.show(
      context,
      canChangeStatus: widget.appState.hasPermission('Cambiar estado cliente'),
      onSubmit: widget.appState.useMockData ? null : _saveClient,
    );
    if (!mounted || result == null) return;
    if (!widget.appState.useMockData) return;
    if (!_requirePermission('Crear clientes', 'crear clientes')) return;

    final created = EkoClientModel(
      id: 'CL-${(_clients.length + 1).toString().padLeft(3, '0')}',
      firstName: result.firstName,
      secondName: result.secondName,
      firstSurname: result.firstSurname,
      secondSurname: result.secondSurname,
      phone: result.phone,
      email: result.email,
      documentType: result.documentType,
      document: result.document,
      notes: result.notes,
      visits: 0,
      active: result.active,
      createdAt: formatEkoDate(DateTime.now()),
    );
    setState(() {
      _clients = [..._clients, created];
      widget.appState.clients = _clients;
      widget.appState.update();
    });
    _showFeedback('Cliente "${created.fullName}" registrado correctamente.');
  }

  Future<void> _openEditClient(EkoClientModel client) async {
    if (!_requirePermission('Editar clientes', 'editar clientes')) return;
    final result = await ClientFormSheet.show(
      context,
      initialClient: client,
      canChangeStatus: widget.appState.hasPermission('Cambiar estado cliente'),
      onSubmit: widget.appState.useMockData
          ? null
          : (value) => _saveClient(value, existing: client),
    );
    if (!mounted || result == null) return;
    if (!widget.appState.useMockData) return;
    if (!_requirePermission('Editar clientes', 'editar clientes')) return;
    setState(() {
      _clients = _clients.map((item) {
        if (item.id != client.id) return item;
        return item.copyWith(
          firstName: result.firstName,
          secondName: result.secondName,
          firstSurname: result.firstSurname,
          secondSurname: result.secondSurname,
          phone: result.phone,
          email: result.email,
          documentType: result.documentType,
          document: result.document,
          notes: result.notes,
          active: result.active,
        );
      }).toList();
      widget.appState.clients = _clients;
      widget.appState.update();
    });
    _showFeedback(
      'Cliente "${result.firstName} ${result.firstSurname}" actualizado',
    );
  }

  Future<void> _toggleClientStatus(EkoClientModel client) async {
    if (!_requirePermission(
      'Cambiar estado cliente',
      'cambiar el estado de clientes',
    )) {
      return;
    }
    if (!widget.appState.useMockData) {
      if (_isSaving) return;
      setState(() => _isSaving = true);
      try {
        await widget.appState.api.patch(
          '/api/clientes/${client.id}/estado',
          {'activo': !client.active},
        );
        setState(() {
          _clients = _clients
              .map((item) => item.id == client.id
                  ? item.copyWith(active: !client.active)
                  : item)
              .toList();
          widget.appState.clients = _clients;
        });
        _showFeedback(
            client.active ? 'Cliente inactivado' : 'Cliente activado');
      } on ApiException catch (error) {
        _showFeedback(error.message);
      } finally {
        if (mounted) setState(() => _isSaving = false);
      }
      return;
    }
    setState(() {
      _clients = _clients
          .map(
            (item) => item.id == client.id
                ? item.copyWith(active: !item.active)
                : item,
          )
          .toList();
      widget.appState.clients = _clients;
      widget.appState.update();
    });
    _showFeedback(
      client.active ? 'Cliente inactivado' : 'Cliente activado',
    );
  }

  Future<void> _confirmDeleteClient(EkoClientModel client) async {
    if (!_requirePermission('Eliminar clientes', 'eliminar clientes')) return;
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
        final bg = isDark ? EkoColors.darkSurface : EkoColors.background;
        final borderColor = isDark ? EkoColors.darkBorder : EkoColors.border;

        return StatefulBuilder(
          builder: (context, setModalState) => Container(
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
                  const SizedBox(height: 16),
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
                    '¿Eliminar a "${client.fullName}"?',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'No se puede eliminar si tiene citas pendientes o activas, historial de citas o pagos.',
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
                                          .delete('/api/clientes/${client.id}');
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
      _clients = _clients.where((item) => item.id != client.id).toList();
      widget.appState.clients = _clients;
      if (widget.appState.useMockData) widget.appState.update();
    });
    _showFeedback('Cliente "${client.fullName}" eliminado.');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final filtered = _filteredClients;
    final secondaryText =
        isDark ? EkoColors.darkTextSecondary : EkoColors.textSecondary;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 108),
        children: [
          if (_isLoading) const LinearProgressIndicator(),
          const EkoPageHeader(
            title: 'Clientes',
            description: 'Directorio de clientes y su historial en el spa',
          ),
          const SizedBox(height: 16),

          // Buscador + Filtros de estado
          EkoSearchInput(
            controller: _searchController,
            placeholder: 'Buscar por nombre, documento, teléfono o email...',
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
          const SizedBox(height: 16),

          // Tarjetas móviles de clientes
          if (filtered.isEmpty)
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
                    'No se encontraron clientes',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Ajusta los datos de búsqueda o el filtro de estado.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            )
          else
            ...filtered.map((client) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _ClientMobileCard(
                  client: client,
                  canEdit: widget.appState.hasPermission('Editar clientes'),
                  canDelete: widget.appState.hasPermission('Eliminar clientes'),
                  canChangeStatus:
                      widget.appState.hasPermission('Cambiar estado cliente'),
                  onViewDetail: () => _openClientDetail(client),
                  onToggleStatus: () => _toggleClientStatus(client),
                  onEdit: () => _openEditClient(client),
                  onDelete: () => _confirmDeleteClient(client),
                ),
              );
            }),
        ],
      ),
      floatingActionButton: widget.appState.hasPermission('Crear clientes')
          ? EkoPrimaryFloatingActionButton(
              label: 'Nuevo Cliente',
              onPressed: _openCreateClient,
            )
          : null,
    );
  }
}

class _ClientMobileCard extends StatelessWidget {
  const _ClientMobileCard({
    required this.client,
    required this.canEdit,
    required this.canDelete,
    required this.canChangeStatus,
    required this.onViewDetail,
    required this.onToggleStatus,
    required this.onEdit,
    required this.onDelete,
  });

  final EkoClientModel client;
  final bool canEdit;
  final bool canDelete;
  final bool canChangeStatus;
  final VoidCallback onViewDetail;
  final VoidCallback onToggleStatus;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final borderColor = isDark ? EkoColors.darkBorder : EkoColors.border;
    final primaryText =
        isDark ? EkoColors.darkTextPrimary : EkoColors.textPrimary;
    final secondaryText =
        isDark ? EkoColors.darkTextSecondary : EkoColors.textSecondary;
    final accentColor = isDark ? EkoColors.darkPrimaryText : EkoColors.primary;

    return EkoCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              EkoAvatar(name: client.fullName, size: 38),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      client.fullName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      client.email.isEmpty ? 'Sin correo' : client.email,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              EkoStatusBadge(
                label: client.active ? 'Activo' : 'Inactivo',
              ),
            ],
          ),
          const SizedBox(height: 12),
          Divider(height: 1, color: borderColor),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Documento',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: secondaryText,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      client.document.isEmpty
                          ? '—'
                          : '${client.documentType} ${client.document}',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: primaryText,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Teléfono',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: secondaryText,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      client.phone,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: primaryText,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    'Visitas',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: secondaryText,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '${client.visits}',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: accentColor,
                        ),
                      ),
                      if (client.visits >= 10) ...[
                        const SizedBox(width: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: EkoColors.warningBg,
                            borderRadius: BorderRadius.circular(EkoRadius.pill),
                          ),
                          child: Text(
                            'VIP',
                            style: theme.textTheme.labelSmall?.copyWith(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w700,
                              color: EkoColors.warningFg,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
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
              if (canEdit) ...[
                const SizedBox(width: 8),
                EkoIconButton(
                  icon: Icons.edit_outlined,
                  tooltip: 'Editar cliente',
                  variant: EkoIconButtonVariant.primary,
                  onPressed: onEdit,
                ),
              ],
              if (canDelete) ...[
                const SizedBox(width: 8),
                EkoIconButton(
                  icon: Icons.delete_outline_rounded,
                  tooltip: 'Eliminar cliente',
                  variant: EkoIconButtonVariant.danger,
                  onPressed: onDelete,
                ),
              ],
              const Spacer(),
              if (canChangeStatus)
                EkoStatusSwitch(
                  value: client.active,
                  entityLabel: 'cliente',
                  onChanged: (_) => onToggleStatus(),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
