import 'package:flutter/material.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/eko_colors.dart';
import '../../core/theme/eko_theme.dart';
import '../../core/state/eko_app_state.dart';
import '../../core/utils/eko_date_format.dart';
import '../../core/widgets/eko_widgets.dart';
import 'data/services_mock_data.dart';
import 'widgets/service_detail_sheet.dart';
import 'widgets/service_form_sheet.dart';
import 'widgets/specialties_sheet.dart';

/// Vista 2 del módulo Servicios: Catálogo de Servicios.
class ServicesCatalogScreen extends StatefulWidget {
  const ServicesCatalogScreen({super.key, required this.appState});

  final EkoAppState appState;

  @override
  State<ServicesCatalogScreen> createState() => _ServicesCatalogScreenState();
}

class _ServicesCatalogScreenState extends State<ServicesCatalogScreen> {
  final _searchController = TextEditingController();
  late List<EkoServiceModel> _services;
  late List<EkoSpecialtyModel> _specialties;

  String _searchQuery = '';
  String _statusFilter = 'Todos';
  String _specialtyFilter = 'Todos';
  bool _isLoading = false;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _services = widget.appState.services;
    _specialties = widget.appState.specialties;
    if (!widget.appState.useMockData) _loadCatalog();
  }

  Future<void> _loadCatalog() async {
    setState(() => _isLoading = true);
    try {
      final responses = await Future.wait([
        widget.appState.api.get('/api/servicios'),
        widget.appState.api.get('/api/especialidades'),
      ]);
      final services = (responses[0]['servicios'] as List? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map((item) {
        final name = item['nombre']?.toString() ?? '';
        return EkoServiceModel(
          id: item['id'].toString(),
          initials: buildInitials(name),
          name: name,
          description: item['descripcion']?.toString() ?? '',
          durationMinutes: (item['duracionEstimada'] as num?)?.toInt() ?? 0,
          price: (item['precio'] as num?)?.round() ?? 0,
          specialty: item['especialidadNombre']?.toString() ?? '',
          active: item['activo'] == true,
          updatedAt: item['fechaActualizacion']?.toString(),
        );
      }).toList();
      final specialties = (responses[1]['especialidades'] as List? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map((item) => EkoSpecialtyModel(
                id: item['id'].toString(),
                name: item['nombre']?.toString() ?? '',
                active: item['activo'] == true,
              ))
          .toList();
      if (!mounted) return;
      setState(() {
        _services = services;
        _specialties = specialties;
        widget.appState.services = services;
        widget.appState.specialties = specialties;
        _isLoading = false;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      _showFeedback(error.message);
    }
  }

  int? _specialtyId(String name) {
    final specialty =
        _specialties.where((item) => item.name == name).firstOrNull;
    return int.tryParse(specialty?.id ?? '');
  }

  EkoServiceModel _serviceFromJson(Map<String, dynamic> item) {
    final name = item['nombre']?.toString() ?? '';
    return EkoServiceModel(
      id: item['id'].toString(),
      initials: buildInitials(name),
      name: name,
      description: item['descripcion']?.toString() ?? '',
      durationMinutes: (item['duracionEstimada'] as num?)?.toInt() ?? 0,
      price: (item['precio'] as num?)?.round() ?? 0,
      specialty: item['especialidadNombre']?.toString() ?? '',
      active: item['activo'] == true,
      updatedAt: item['fechaActualizacion']?.toString(),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<EkoServiceModel> get _filteredServices {
    final q = _searchQuery.trim().toLowerCase();
    return _services.where((service) {
      final matchesSearch = q.isEmpty ||
          service.name.toLowerCase().contains(q) ||
          service.specialty.toLowerCase().contains(q) ||
          service.description.toLowerCase().contains(q);
      final matchesStatus = _statusFilter == 'Todos' ||
          (_statusFilter == 'Activo' ? service.active : !service.active);
      final matchesSpecialty =
          _specialtyFilter == 'Todos' || service.specialty == _specialtyFilter;
      return matchesSearch && matchesStatus && matchesSpecialty;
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

  Future<Map<String, String>?> _saveService(
    ServiceFormResult result, {
    EkoServiceModel? existing,
  }) async {
    if (_isSaving) return {'form': 'El guardado ya está en curso.'};
    setState(() => _isSaving = true);
    try {
      final body = {
        'nombre': result.name,
        'descripcion': result.description,
        'duracionEstimada': result.durationMinutes,
        'precio': result.price,
        'especialidadId': _specialtyId(result.specialty),
        'activo': result.active,
      };
      final response = existing == null
          ? await widget.appState.api.post('/api/servicios', body)
          : await widget.appState.api.put(
              '/api/servicios/${existing.id}',
              body,
            );
      final data = response['servicio'];
      if (data is! Map<String, dynamic>) {
        throw ApiException(
          statusCode: 0,
          message: existing == null
              ? 'El servidor no devolvió el servicio creado.'
              : 'El servidor no devolvió el servicio actualizado.',
        );
      }
      final saved = _serviceFromJson(data);
      setState(() {
        _services = existing == null
            ? [..._services, saved]
            : _services
                .map((item) => item.id == existing.id ? saved : item)
                .toList();
        widget.appState.services = _services;
      });
      _showFeedback(
        existing == null
            ? 'Servicio "${saved.name}" creado correctamente.'
            : 'Servicio "${saved.name}" actualizado.',
      );
      return null;
    } on ApiException catch (error) {
      return apiExceptionFieldErrors(
        error,
        fieldKeywords: const {
          'name': ['nombre'],
          'duration': ['duración', 'duracion', 'duracionestimada'],
          'price': ['precio'],
          'specialty': ['especialidad'],
          'status': ['estado', 'activo'],
        },
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _openCreateService() async {
    if (!_requirePermission('Crear servicios', 'crear servicios')) return;
    final result = await ServiceFormSheet.show(
      context,
      specialties: _specialties,
      canChangeStatus: widget.appState.hasPermission('Cambiar estado servicio'),
      onSubmit: widget.appState.useMockData ? null : _saveService,
    );
    if (!mounted || result == null) return;
    if (!widget.appState.useMockData) return;
    if (!_requirePermission('Crear servicios', 'crear servicios')) return;
    setState(() {
      _services = [
        ..._services,
        EkoServiceModel(
          id: 'S-${(_services.length + 1).toString().padLeft(3, '0')}',
          initials: buildInitials(result.name),
          name: result.name,
          description: result.description,
          durationMinutes: result.durationMinutes,
          price: result.price,
          specialty: result.specialty,
          active: result.active,
          updatedAt: formatEkoDate(DateTime.now()),
        ),
      ];
      widget.appState.services = _services;
      widget.appState.update();
    });
    _showFeedback('Servicio "${result.name}" creado correctamente.');
  }

  Future<void> _openEditService(EkoServiceModel service) async {
    if (!_requirePermission('Editar servicios', 'editar servicios')) return;
    final result = await ServiceFormSheet.show(
      context,
      specialties: _specialties,
      initialService: service,
      canChangeStatus: widget.appState.hasPermission('Cambiar estado servicio'),
      onSubmit: widget.appState.useMockData
          ? null
          : (result) => _saveService(result, existing: service),
    );
    if (!mounted || result == null) return;
    if (!widget.appState.useMockData) return;
    if (!_requirePermission('Editar servicios', 'editar servicios')) return;
    setState(() {
      _services = _services.map((item) {
        if (item.id != service.id) return item;
        return item.copyWith(
          initials: buildInitials(result.name),
          name: result.name,
          description: result.description,
          durationMinutes: result.durationMinutes,
          price: result.price,
          specialty: result.specialty,
          active: result.active,
          updatedAt: formatEkoDate(DateTime.now()),
        );
      }).toList();
      widget.appState.services = _services;
      widget.appState.update();
    });
    _showFeedback('Servicio "${result.name}" actualizado.');
  }

  Future<void> _toggleServiceStatus(EkoServiceModel service) async {
    if (!_requirePermission(
      'Cambiar estado servicio',
      'cambiar el estado de servicios',
    )) {
      return;
    }
    if (!widget.appState.useMockData) {
      if (_isSaving) return;
      setState(() => _isSaving = true);
      try {
        await widget.appState.api.patch(
          '/api/servicios/${service.id}/estado',
          {'activo': !service.active},
        );
        setState(() {
          _services = _services
              .map((item) => item.id == service.id
                  ? item.copyWith(active: !service.active)
                  : item)
              .toList();
          widget.appState.services = _services;
        });
        _showFeedback(
          service.active ? 'Servicio inactivado' : 'Servicio activado',
        );
      } on ApiException catch (error) {
        _showFeedback(error.message);
      } finally {
        if (mounted) setState(() => _isSaving = false);
      }
      return;
    }
    setState(() {
      _services = _services
          .map(
            (item) => item.id == service.id
                ? item.copyWith(active: !item.active)
                : item,
          )
          .toList();
      widget.appState.services = _services;
      widget.appState.update();
    });
    _showFeedback(
      service.active ? 'Servicio inactivado' : 'Servicio activado',
    );
  }

  Future<Map<String, String>?> _saveSpecialties(
    List<EkoSpecialtyModel> updated,
  ) async {
    if (_isSaving) return {'form': 'El guardado ya está en curso.'};
    final previous = List<EkoSpecialtyModel>.from(_specialties);
    var savingNewSpecialty = false;
    setState(() => _isSaving = true);
    try {
      for (var index = 0; index < updated.length; index++) {
        final specialty = updated[index];
        final old =
            _specialties.where((item) => item.id == specialty.id).firstOrNull;
        if (old == null) {
          savingNewSpecialty = true;
          final response = await widget.appState.api.post(
            '/api/especialidades',
            {'nombre': specialty.name, 'activo': specialty.active},
          );
          final created = response['especialidad'];
          if (created is! Map<String, dynamic>) {
            throw const ApiException(
              statusCode: 0,
              message: 'El servidor no devolvió la especialidad creada.',
            );
          }
          final saved = EkoSpecialtyModel(
            id: created['id'].toString(),
            name: created['nombre']?.toString() ?? specialty.name,
            active: created['activo'] == true,
          );
          updated[index] = saved;
          setState(() {
            _specialties = [..._specialties, saved];
            widget.appState.specialties = _specialties;
          });
        } else if (old.active != specialty.active) {
          savingNewSpecialty = false;
          await widget.appState.api.patch(
            '/api/especialidades/${specialty.id}/estado',
            {'activo': specialty.active},
          );
          setState(() {
            _specialties = _specialties
                .map((item) => item.id == specialty.id ? specialty : item)
                .toList();
            widget.appState.specialties = _specialties;
          });
        }
      }

      for (final old in previous) {
        if (!updated.any((item) => item.id == old.id)) {
          savingNewSpecialty = false;
          await widget.appState.api.delete('/api/especialidades/${old.id}');
          setState(() {
            _specialties =
                _specialties.where((item) => item.id != old.id).toList();
            widget.appState.specialties = _specialties;
          });
        }
      }
      await _loadCatalog();
      _showFeedback('Especialidades actualizadas correctamente.');
      return null;
    } on ApiException catch (error) {
      return apiExceptionFieldErrors(
        error,
        fieldKeywords: savingNewSpecialty
            ? const {
                'name': ['nombre', 'especialidad'],
              }
            : const {},
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _openSpecialtiesManager() async {
    final canAdd = widget.appState.hasPermission('Crear servicios');
    final canChangeStatus =
        widget.appState.hasPermission('Cambiar estado servicio');
    final canDelete = widget.appState.hasPermission('Eliminar servicios');
    if (!canAdd && !canChangeStatus && !canDelete) {
      _showFeedback('No tienes permiso para gestionar especialidades');
      return;
    }
    final updated = await SpecialtiesSheet.show(
      context,
      specialties: _specialties,
      canAdd: canAdd,
      canChangeStatus: canChangeStatus,
      canDelete: canDelete,
      onSubmit: widget.appState.useMockData ? null : _saveSpecialties,
    );
    if (!mounted || updated == null) return;
    if (!widget.appState.useMockData) return;
    if (!widget.appState.hasPermission('Crear servicios') &&
        !widget.appState.hasPermission('Cambiar estado servicio') &&
        !widget.appState.hasPermission('Eliminar servicios')) {
      _showFeedback('No tienes permiso para gestionar especialidades');
      return;
    }
    setState(() {
      _specialties = updated;
      widget.appState.specialties = updated;
      final availableNames = updated.map((s) => s.name).toSet();
      if (_specialtyFilter != 'Todos' &&
          !availableNames.contains(_specialtyFilter)) {
        _specialtyFilter = 'Todos';
      }
      widget.appState.update();
    });
  }

  Future<void> _confirmDeleteService(EkoServiceModel service) async {
    if (!_requirePermission('Eliminar servicios', 'eliminar servicios')) return;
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
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Eliminar Servicio',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    EkoIconButton(
                      icon: Icons.close_rounded,
                      size: 30,
                      onPressed: () => Navigator.of(sheetContext).pop(false),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Divider(height: 1, color: borderColor),
                const SizedBox(height: 20),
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
                  '¿Eliminar "${service.name}" del catálogo?',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'No estará disponible para nuevas citas. Las citas ya registradas conservarán el nombre del servicio.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium,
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
    if (!_requirePermission('Eliminar servicios', 'eliminar servicios')) {
      return;
    }
    if (!widget.appState.useMockData) {
      if (_isSaving) return;
      setState(() => _isSaving = true);
      try {
        await widget.appState.api.delete('/api/servicios/${service.id}');
        setState(() {
          _services = _services.where((item) => item.id != service.id).toList();
          widget.appState.services = _services;
        });
        _showFeedback('Servicio "${service.name}" eliminado del catálogo.');
      } on ApiException catch (error) {
        _showFeedback(error.message);
      } finally {
        if (mounted) setState(() => _isSaving = false);
      }
      return;
    }
    setState(() {
      _services = _services.where((item) => item.id != service.id).toList();
      widget.appState.services = _services;
      widget.appState.update();
    });
    _showFeedback('Servicio "${service.name}" eliminado del catálogo');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final filtered = _filteredServices;
    final canManageSpecialties =
        widget.appState.hasPermission('Crear servicios') ||
            widget.appState.hasPermission('Cambiar estado servicio') ||
            widget.appState.hasPermission('Eliminar servicios');
    final secondaryText =
        isDark ? EkoColors.darkTextSecondary : EkoColors.textSecondary;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 108),
        children: [
          if (_isLoading) const LinearProgressIndicator(),
          EkoPageHeader(
            title: 'Catálogo de Servicios',
            description:
                'Gestiona los servicios disponibles en el establecimiento',
            action: Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (canManageSpecialties)
                  EkoGhostButton(
                    label: 'Gestionar especialidades',
                    onPressed: _openSpecialtiesManager,
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Buscador + Pills de estado + Dropdown Especialidad
          EkoSearchInput(
            controller: _searchController,
            placeholder: 'Buscar servicio o especialidad...',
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
            activeCount: _specialtyFilter == 'Todos' ? 0 : 1,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Especialidad',
                  style: theme.textTheme.labelMedium?.copyWith(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: isDark
                        ? EkoColors.darkTextPrimary
                        : EkoColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                DropdownButtonFormField<String>(
                  initialValue: _specialtyFilter,
                  isExpanded: true,
                  decoration: InputDecoration(
                    filled: true,
                    fillColor:
                        isDark ? EkoColors.darkSurface : EkoColors.background,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 11,
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(EkoRadius.md),
                      borderSide: BorderSide(
                        color: isDark
                            ? EkoColors.darkBorder
                            : EkoColors.inputBorder,
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(EkoRadius.md),
                      borderSide: BorderSide(
                        color: isDark
                            ? EkoColors.darkPrimaryText
                            : EkoColors.primary,
                        width: 1.5,
                      ),
                    ),
                  ),
                  items: [
                    const DropdownMenuItem(
                      value: 'Todos',
                      child: Text('Todas las especialidades'),
                    ),
                    ..._specialties.map(
                      (specialty) => DropdownMenuItem(
                        value: specialty.name,
                        child: Text(specialty.name),
                      ),
                    ),
                  ],
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => _specialtyFilter = value);
                    }
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          // Listado de servicios
          if (filtered.isEmpty)
            EkoCard(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
              child: Column(
                children: [
                  Icon(
                    Icons.layers_outlined,
                    size: 36,
                    color: secondaryText,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'No se encontraron servicios',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Ajusta los filtros o busca otro término.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            )
          else
            ...filtered.map((service) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _ServiceMobileCard(
                  service: service,
                  canEdit: widget.appState.hasPermission('Editar servicios'),
                  canDelete:
                      widget.appState.hasPermission('Eliminar servicios'),
                  canChangeStatus:
                      widget.appState.hasPermission('Cambiar estado servicio'),
                  onViewDetail: () => ServiceDetailSheet.show(context, service),
                  onToggleStatus: () => _toggleServiceStatus(service),
                  onEdit: () => _openEditService(service),
                  onDelete: () => _confirmDeleteService(service),
                ),
              );
            }),
        ],
      ),
      floatingActionButton: widget.appState.hasPermission('Crear servicios')
          ? EkoPrimaryFloatingActionButton(
              label: 'Nuevo Servicio',
              onPressed: _openCreateService,
            )
          : null,
    );
  }
}

class _ServiceMobileCard extends StatelessWidget {
  const _ServiceMobileCard({
    required this.service,
    required this.canEdit,
    required this.canDelete,
    required this.canChangeStatus,
    required this.onViewDetail,
    required this.onToggleStatus,
    required this.onEdit,
    required this.onDelete,
  });

  final EkoServiceModel service;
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
    final badgeBg = isDark ? EkoColors.darkPrimarySoft : EkoColors.primarySoft;
    final badgeFg = isDark ? EkoColors.darkPrimaryText : EkoColors.primary;
    final secondaryText =
        isDark ? EkoColors.darkTextSecondary : EkoColors.textSecondary;

    return EkoCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: badgeBg,
                  borderRadius: BorderRadius.circular(EkoRadius.md),
                ),
                alignment: Alignment.center,
                child: Text(
                  service.initials,
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: badgeFg,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      service.name,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      service.specialty,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: secondaryText,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              EkoStatusBadge(
                label: service.active ? 'Activo' : 'Inactivo',
              ),
            ],
          ),
          if (service.description.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              service.description,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontSize: 13,
                color: secondaryText,
              ),
            ),
          ],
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
                      'DURACIÓN',
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontSize: 10,
                        color: secondaryText,
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${service.durationMinutes} min',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    'PRECIO',
                    style: theme.textTheme.labelSmall?.copyWith(
                      fontSize: 10,
                      color: secondaryText,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    formatCop(service.price),
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: badgeFg,
                    ),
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
                  tooltip: 'Editar servicio',
                  variant: EkoIconButtonVariant.primary,
                  onPressed: onEdit,
                ),
              ],
              if (canDelete) ...[
                const SizedBox(width: 8),
                EkoIconButton(
                  icon: Icons.delete_outline_rounded,
                  tooltip: 'Eliminar del catálogo',
                  variant: EkoIconButtonVariant.danger,
                  onPressed: onDelete,
                ),
              ],
              const Spacer(),
              if (canChangeStatus)
                EkoStatusSwitch(
                  value: service.active,
                  entityLabel: 'servicio',
                  onChanged: (_) => onToggleStatus(),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
