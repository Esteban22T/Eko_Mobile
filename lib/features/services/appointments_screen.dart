import 'package:flutter/material.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/eko_colors.dart';
import '../../core/theme/eko_theme.dart';
import '../../core/state/eko_app_state.dart';
import '../../core/utils/eko_date_format.dart';
import '../../core/widgets/eko_widgets.dart';
import '../sales/data/sales_mock_data.dart';
import '../users/data/users_mock_data.dart';
import 'data/services_mock_data.dart';
import 'widgets/appointment_detail_sheet.dart';
import 'widgets/appointment_form_sheet.dart';

/// Vista 3 del módulo Servicios: Gestión de Citas.
class AppointmentsScreen extends StatefulWidget {
  const AppointmentsScreen({super.key, required this.appState});

  final EkoAppState appState;

  @override
  State<AppointmentsScreen> createState() => _AppointmentsScreenState();
}

class _AppointmentsScreenState extends State<AppointmentsScreen> {
  final _searchController = TextEditingController();
  late List<EkoAppointmentModel> _appointments;
  late List<EkoServiceModel> _servicesCatalog;
  late List<EkoEmployeeScheduleModel> _schedules;
  bool _isLoading = false;
  bool _isSaving = false;
  bool _showAdvancedFilters = false;

  String _searchQuery = '';
  String _statusFilter = 'Todas';
  String _serviceFilter = 'Todos';
  String _employeeFilter = 'Todas';
  String? _dateFilter;

  @override
  void initState() {
    super.initState();
    _appointments = widget.appState.appointments;
    _servicesCatalog = widget.appState.services;
    _schedules = widget.appState.schedules;
    if (!widget.appState.useMockData) _loadAppointments();
  }

  Future<void> _loadAppointments() async {
    setState(() => _isLoading = true);
    try {
      final response = await widget.appState.api.get('/api/citas');
      final appointments = (response['citas'] as List? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(_appointmentFromJson)
          .toList();
      final servicesResponse = await widget.appState.api.get('/api/servicios');
      final services = (servicesResponse['servicios'] as List? ?? const [])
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
        );
      }).toList();
      final clientsResponse = await widget.appState.api.get('/api/clientes');
      final clientOptions = (clientsResponse['clientes'] as List? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map((item) => EkoClientModel(
                id: item['id'].toString(),
                firstName: item['primerNombre']?.toString() ?? '',
                secondName: item['segundoNombre']?.toString() ?? '',
                firstSurname: item['primerApellido']?.toString() ?? '',
                secondSurname: item['segundoApellido']?.toString() ?? '',
                phone: item['telefono']?.toString() ?? '',
                email: item['email']?.toString() ?? '',
                document: item['documento']?.toString() ?? '',
                notes: item['notas']?.toString() ?? '',
                visits: (item['visitas'] as num?)?.toInt() ?? 0,
                active: item['activo'] == true,
                createdAt: formatEkoDate(item['fechaRegistro'], fallback: ''),
                documentType: item['tipoDocumento']?.toString() ?? 'CC',
              ))
          .toList();
      var schedules = <EkoEmployeeScheduleModel>[];
      if (widget.appState.hasPermission('Ver empleados') ||
          widget.appState.hasPermission('Ver disponibilidad')) {
        final schedulesResponse =
            await widget.appState.api.get('/api/horarios');
        schedules = _schedulesFromJson(
          schedulesResponse['horarios'] as List? ?? const [],
        );
      }
      if (widget.appState.hasPermission('Ver empleados')) {
        final usersResponse = await widget.appState.api.get('/api/usuarios');
        widget.appState.users = (usersResponse['usuarios'] as List? ?? const [])
            .whereType<Map<String, dynamic>>()
            .map(_employeeFromJson)
            .toList();
      }
      if (!mounted) return;
      setState(() {
        _appointments = appointments;
        _servicesCatalog = services;
        _schedules = schedules;
        widget.appState.appointments = appointments;
        widget.appState.services = services;
        widget.appState.clients = clientOptions;
        widget.appState.schedules = schedules;
        widget.appState.syncBusinessNotifications();
        if (!_availableEmployeeNames.contains(_employeeFilter)) {
          _employeeFilter = 'Todas';
        }
        _isLoading = false;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      _showFeedback(error.message);
    }
  }

  EkoUserModel _employeeFromJson(Map<String, dynamic> item) {
    final roles = (item['roles'] as List? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map((role) => role['nombre']?.toString() ?? '')
        .toList();
    final specialties = (item['especialidades'] as List? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map((specialty) => specialty['nombre']?.toString() ?? '')
        .toList();
    return EkoUserModel(
      id: item['id'].toString(),
      firstName: item['primerNombre']?.toString() ?? '',
      secondName: item['segundoNombre']?.toString() ?? '',
      firstSurname: item['primerApellido']?.toString() ?? '',
      secondSurname: item['segundoApellido']?.toString() ?? '',
      phone: item['telefono']?.toString() ?? '',
      email: item['email']?.toString() ?? '',
      role: roles.firstOrNull ?? '',
      active: item['activo'] == true,
      password: '',
      document: item['documento']?.toString() ?? '',
      documentType: item['tipoDocumento']?.toString() ?? 'CC',
      position: item['cargo']?.toString() ?? '',
      specialties: specialties,
      services: (item['servicios'] as List? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map((service) => service['nombre']?.toString() ?? '')
          .where((name) => name.isNotEmpty)
          .toList(),
      createdAt: item['fechaRegistro']?.toString() ?? '',
    );
  }

  List<EkoEmployeeScheduleModel> _schedulesFromJson(List<dynamic> entries) {
    final grouped = <String, List<Map<String, dynamic>>>{};
    for (final item in entries.whereType<Map<String, dynamic>>()) {
      final employeeId = item['empleadoId']?.toString() ?? '';
      grouped.putIfAbsent(employeeId, () => []).add(item);
    }
    return grouped.entries.map((entry) {
      final first = entry.value.first;
      final shifts = <int, EkoDayShift>{};
      for (final item in entry.value) {
        final day = (item['diaSemana'] as num?)?.toInt();
        if (day == null) continue;
        shifts[day] = EkoDayShift(
          dayOfWeek: day,
          enabled: item['activo'] == true,
          active: item['activo'] == true,
          startTime: item['horaInicio']?.toString() ?? '08:00',
          endTime: item['horaFin']?.toString() ?? '17:00',
        );
      }
      return EkoEmployeeScheduleModel(
        id: entry.key,
        employeeName: first['empleadoNombre']?.toString() ?? '',
        active: entry.value.any((item) => item['activo'] == true),
        shifts: shifts,
      );
    }).toList();
  }

  List<String> get _availableEmployeeNames {
    final names = <String>{};
    if (widget.appState.hasPermission('Ver empleados')) {
      names.addAll(
        widget.appState.users
            .where((user) => user.active && user.isEmployee)
            .map((user) => user.fullName.trim())
            .where((name) => name.isNotEmpty && name != 'Todas'),
      );
    }
    if (widget.appState.hasPermission('Ver disponibilidad')) {
      names.addAll(
        _schedules
            .where((schedule) => schedule.active)
            .map((schedule) => schedule.employeeName.trim())
            .where((name) => name.isNotEmpty && name != 'Todas'),
      );
    }
    return names.toList();
  }

  EkoAppointmentModel _appointmentFromJson(Map<String, dynamic> item) {
    final services = (item['servicios'] as List? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map((service) => EkoAppointmentServiceItem(
              serviceName: service['servicioNombre']?.toString() ?? '',
              employeeName: service['empleadoNombre']?.toString() ?? '',
              startTime: service['horaInicio']?.toString() ?? '',
              endTime: service['horaFin']?.toString() ?? '',
              employeeId: service['empleadoId']?.toString() ?? '',
            ))
        .toList();
    return EkoAppointmentModel(
      id: item['id'].toString(),
      clientName: item['clienteNombre']?.toString() ?? '',
      clientPhone: item['clienteTelefono']?.toString() ?? '',
      services: services,
      date: item['fecha']?.toString() ?? '',
      time: item['hora']?.toString() ?? '',
      status: item['estado']?.toString() ?? '',
      paymentStatus: item['estadoPago']?.toString() ?? 'Pendiente',
      paidAmount: (item['montoPagado'] as num?)?.round() ?? 0,
      notes: item['observaciones']?.toString() ?? '',
    );
  }

  Map<String, dynamic> _appointmentPayload(AppointmentFormResult result) {
    final client = widget.appState.clients
        .where((item) => item.fullName == result.clientName)
        .firstOrNull;
    final clientId = int.tryParse(client?.id ?? '');
    if (clientId == null) {
      throw ApiException(
        statusCode: 0,
        message: 'No se encontró el cliente "${result.clientName}" en la API.',
      );
    }
    final services = result.services.map((item) {
      final service = _servicesCatalog
          .where((entry) => entry.name == item.serviceName)
          .firstOrNull;
      final serviceId = int.tryParse(service?.id ?? '');
      final employeeId = int.tryParse(item.employeeId) ??
          int.tryParse(widget.appState.users
                  .where((entry) => entry.fullName == item.employeeName)
                  .firstOrNull
                  ?.id ??
              '');
      if (serviceId == null || employeeId == null) {
        throw const ApiException(
          statusCode: 0,
          message:
              'No se encontraron los identificadores del servicio o empleado seleccionados.',
        );
      }
      return {'servicioId': serviceId, 'empleadoId': employeeId};
    }).toList();
    return {
      'clienteId': clientId,
      'fecha': result.date,
      'hora': result.time,
      'estado': result.status,
      'observaciones': result.notes,
      'servicios': services,
    };
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  int _countForStatus(String status) {
    if (status == 'Todas') return _appointments.length;
    return _appointments.where((a) => a.status == status).length;
  }

  List<EkoAppointmentModel> get _filteredAppointments {
    final q = _searchQuery.trim().toLowerCase();
    return _appointments.where((appointment) {
      final matchesSearch = q.isEmpty ||
          appointment.clientName.toLowerCase().contains(q) ||
          appointment.clientPhone.toLowerCase().contains(q) ||
          appointment.serviceNames.any((s) => s.toLowerCase().contains(q)) ||
          appointment.employeeNames.any((e) => e.toLowerCase().contains(q));
      final matchesStatus =
          _statusFilter == 'Todas' || appointment.status == _statusFilter;
      final matchesService = _serviceFilter == 'Todos' ||
          appointment.serviceNames.contains(_serviceFilter);
      final matchesEmployee = _employeeFilter == 'Todas' ||
          appointment.employeeNames.contains(_employeeFilter);
      final matchesDate =
          _dateFilter == null || appointment.date == _dateFilter;
      return matchesSearch &&
          matchesStatus &&
          matchesService &&
          matchesEmployee &&
          matchesDate;
    }).toList();
  }

  void _showFeedback(
    String message, {
    EkoToastKind? kind,
    bool recordSuccessfulAction = true,
  }) {
    showEkoToast(context, message, kind: kind);
    if (recordSuccessfulAction) {
      widget.appState.recordSuccessfulAction(message);
    }
  }

  bool _requirePermission(String permission, String action) {
    if (widget.appState.hasPermission(permission)) return true;
    _showFeedback('No tienes permiso para $action.');
    return false;
  }

  Future<void> _pickDateFilter() async {
    final today = DateTime.now();
    final initial = _dateFilter != null
        ? (DateTime.tryParse(_dateFilter!) ?? today)
        : today;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2025, 1, 1),
      lastDate: DateTime(2100),
    );
    if (picked == null || !mounted) return;
    setState(() => _dateFilter = formatIsoDate(picked));
  }

  Future<void> _openCreateAppointment() async {
    if (!_requirePermission('Crear citas', 'crear citas')) return;
    final result = await AppointmentFormSheet.show(
      context,
      servicesCatalog: _servicesCatalog,
      schedules: _schedules,
      appointments: _appointments,
      clients: widget.appState.clientOptions,
      employees: widget.appState.users,
      onSubmit: widget.appState.useMockData
          ? null
          : (appointment) => _saveAppointment(appointment),
      canChangeStatus: widget.appState.hasPermission('Cambiar estado cita'),
    );
    if (!mounted || result == null) return;
    if (!widget.appState.useMockData) return;
    if (!_requirePermission('Crear citas', 'crear citas')) return;
    setState(() {
      _appointments = [
        EkoAppointmentModel(
          id: 'C-${(_appointments.length + 1).toString().padLeft(3, '0')}',
          clientName: result.clientName,
          clientPhone: result.clientPhone,
          services: result.services,
          date: result.date,
          time: result.time,
          status: result.status,
          paymentStatus: 'Sin pago',
          paidAmount: 0,
          notes: result.notes,
        ),
        ..._appointments,
      ];
      widget.appState.appointments = _appointments;
      widget.appState.update();
    });
    _showFeedback('Cita para ${result.clientName} creada correctamente.');
  }

  Future<void> _openEditAppointment(EkoAppointmentModel appointment) async {
    if (!_requirePermission('Editar citas', 'editar citas')) return;
    final result = await AppointmentFormSheet.show(
      context,
      servicesCatalog: _servicesCatalog,
      schedules: _schedules,
      appointments: _appointments,
      clients: widget.appState.clientOptions,
      employees: widget.appState.users,
      initialAppointment: appointment,
      onSubmit: widget.appState.useMockData
          ? null
          : (updated) => _saveAppointment(
                updated,
                appointmentId: appointment.id,
              ),
      canChangeStatus: widget.appState.hasPermission('Cambiar estado cita'),
    );
    if (!mounted || result == null) return;
    if (!widget.appState.useMockData) return;
    if (!_requirePermission('Editar citas', 'editar citas')) return;
    setState(() {
      _appointments = _appointments.map((item) {
        if (item.id != appointment.id) return item;
        return item.copyWith(
          clientName: result.clientName,
          clientPhone: result.clientPhone,
          status: result.status,
          services: result.services,
          date: result.date,
          time: result.time,
          notes: result.notes,
        );
      }).toList();
      widget.appState.appointments = _appointments;
      widget.appState.update();
    });
    _showFeedback('Cita de ${result.clientName} actualizada.');
  }

  Future<Map<String, String>?> _saveAppointment(
    AppointmentFormResult result, {
    String? appointmentId,
  }) async {
    if (_isSaving) return {'form': 'El guardado ya está en curso.'};
    setState(() => _isSaving = true);
    try {
      final response = appointmentId == null
          ? await widget.appState.api.post(
              '/api/citas',
              _appointmentPayload(result),
            )
          : await widget.appState.api.put(
              '/api/citas/$appointmentId',
              _appointmentPayload(result),
            );
      final data = response['cita'];
      if (data is! Map<String, dynamic>) {
        throw ApiException(
          statusCode: 0,
          message: appointmentId == null
              ? 'El servidor no devolvió la cita creada.'
              : 'El servidor no devolvió la cita actualizada.',
        );
      }
      final saved = _appointmentFromJson(data);
      setState(() {
        _appointments = appointmentId == null
            ? [saved, ..._appointments]
            : _appointments
                .map((item) => item.id == appointmentId ? saved : item)
                .toList();
        widget.appState.appointments = _appointments;
      });
      _showFeedback(
        appointmentId == null
            ? 'Cita para ${saved.clientName} creada correctamente.'
            : 'Cita de ${saved.clientName} actualizada.',
      );
      return null;
    } on ApiException catch (error) {
      return _appointmentFieldErrors(error, result);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Map<String, String> _appointmentFieldErrors(
    ApiException error,
    AppointmentFormResult result,
  ) {
    final details = error.details;
    final detailsMap = details is Map ? details : const <Object?, Object?>{};
    final errorCode = (detailsMap['code'] ?? '').toString();
    final employeeId =
        (detailsMap['empleadoId'] ?? detailsMap['employeeId'])?.toString();
    final serviceId =
        (detailsMap['servicioId'] ?? detailsMap['serviceId'])?.toString();
    final message = error.message;
    final normalized = message.toLowerCase();
    final isAvailabilityError = [
          'turno laboral',
          'cruce',
          'disponible',
          'disponibilidad',
          'no tiene asignado el servicio',
        ].any(normalized.contains) ||
        errorCode == 'employee_schedule_unavailable' ||
        errorCode == 'employee_appointment_conflict';

    if (isAvailabilityError) {
      final service = result.services.where((item) {
        final matchingEmployee =
            employeeId == null || item.employeeId == employeeId;
        if (!matchingEmployee) return false;
        if (serviceId == null) return true;
        final catalogService = _servicesCatalog
            .where((candidate) => candidate.name == item.serviceName)
            .firstOrNull;
        return catalogService?.id == serviceId;
      }).firstOrNull;
      if (service != null) {
        return {'employee:${service.serviceName}': message};
      }
      return {'employees': message};
    }

    return apiExceptionFieldErrors(
      error,
      fieldKeywords: const {
        'client': ['cliente'],
        'services': ['servicio'],
        'date': ['fecha'],
        'time': ['hora', 'medianoche'],
        'employees': ['empleado', 'disponibilidad'],
        'status': ['estado'],
      },
    );
  }

  Future<void> _changeAppointmentStatus(
    EkoAppointmentModel appointment,
  ) async {
    if (!_requirePermission(
      'Cambiar estado cita',
      'cambiar el estado de citas',
    )) {
      return;
    }
    const statuses = [
      'Programada',
      'Confirmada',
      'Atendida',
      'Cancelada',
    ];
    final selectedStatus = await showModalBottomSheet<String>(
      context: context,
      useSafeArea: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(EkoRadius.modal),
        ),
      ),
      builder: (sheetContext) {
        final theme = Theme.of(sheetContext);
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.outline,
                    borderRadius: BorderRadius.circular(EkoRadius.pill),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Cambiar estado de la cita',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              ...statuses.map(
                (status) => ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Align(
                    alignment: Alignment.centerLeft,
                    child: EkoStatusBadge(label: status),
                  ),
                  trailing: status == appointment.status
                      ? Icon(
                          Icons.check_rounded,
                          color: theme.colorScheme.primary,
                        )
                      : null,
                  onTap: () => Navigator.of(sheetContext).pop(status),
                ),
              ),
            ],
          ),
        );
      },
    );
    if (selectedStatus == null || !mounted) return;
    if (!_requirePermission(
      'Cambiar estado cita',
      'cambiar el estado de citas',
    )) {
      return;
    }
    if (selectedStatus == appointment.status) return;

    if (!widget.appState.useMockData) {
      if (_isSaving) return;
      setState(() => _isSaving = true);
      try {
        await widget.appState.api.patch(
          '/api/citas/${appointment.id}/estado',
          {'estado': selectedStatus},
        );
        setState(() {
          _appointments = _appointments
              .map((item) => item.id == appointment.id
                  ? item.copyWith(status: selectedStatus)
                  : item)
              .toList();
          widget.appState.appointments = _appointments;
        });
        _showFeedback('Estado de la cita actualizado a $selectedStatus');
      } on ApiException catch (error) {
        _showFeedback(error.message);
      } finally {
        if (mounted) setState(() => _isSaving = false);
      }
      return;
    }
    setState(() {
      _appointments = _appointments.map((item) {
        if (item.id != appointment.id) return item;
        return item.copyWith(status: selectedStatus);
      }).toList();
      widget.appState.appointments = _appointments;
      widget.appState.update();
    });
    _showFeedback('Estado de la cita actualizado a $selectedStatus');
  }

  Future<void> _deleteAppointment(EkoAppointmentModel appointment) async {
    if (!_requirePermission('Editar citas', 'eliminar citas')) return;
    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      useSafeArea: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(EkoRadius.modal),
        ),
      ),
      builder: (sheetContext) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '¿Eliminar la cita de ${appointment.clientName}?',
              style: Theme.of(sheetContext).textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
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
    if (!mounted || confirmed != true) return;
    if (!_requirePermission('Editar citas', 'eliminar citas')) return;
    if (!widget.appState.useMockData) {
      if (_isSaving) return;
      setState(() => _isSaving = true);
      try {
        await widget.appState.api.delete('/api/citas/${appointment.id}');
        setState(() {
          _appointments =
              _appointments.where((item) => item.id != appointment.id).toList();
          widget.appState.appointments = _appointments;
        });
        _showFeedback(
          'Cita eliminada correctamente.',
          kind: EkoToastKind.success,
        );
      } on ApiException catch (error) {
        final isAttendedConflict =
            error.message.toLowerCase().contains('atendid');
        _showFeedback(
          error.message,
          kind: isAttendedConflict ? EkoToastKind.warning : EkoToastKind.error,
          recordSuccessfulAction: false,
        );
      } finally {
        if (mounted) setState(() => _isSaving = false);
      }
      return;
    }
    setState(() {
      _appointments =
          _appointments.where((item) => item.id != appointment.id).toList();
      widget.appState.appointments = _appointments;
      widget.appState.update();
    });
    _showFeedback(
      'Cita eliminada correctamente.',
      kind: EkoToastKind.success,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final filtered = _filteredAppointments;
    final borderColor = isDark ? EkoColors.darkBorder : EkoColors.border;
    final secondaryText =
        isDark ? EkoColors.darkTextSecondary : EkoColors.textSecondary;

    const statusOptions = [
      'Todas',
      'Programada',
      'Confirmada',
      'Atendida',
      'Cancelada',
    ];
    final employeeChips = ['Todas', ..._availableEmployeeNames];

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 108),
        children: [
          if (_isLoading) const LinearProgressIndicator(),
          const EkoPageHeader(
            title: 'Gestión de Citas',
            description:
                'Registra, consulta y gestiona todas las citas del establecimiento',
          ),
          const SizedBox(height: 16),

          // Filtros de estado con conteos
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: statusOptions.map((status) {
                final count = _countForStatus(status);
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: EkoFilterPill(
                    label: '$status $count',
                    active: _statusFilter == status,
                    onTap: () => setState(() => _statusFilter = status),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 12),

          // Buscador
          EkoSearchInput(
            controller: _searchController,
            placeholder: 'Buscar por cliente, servicio o empleado...',
            onChanged: (value) => setState(() => _searchQuery = value),
          ),
          const SizedBox(height: 10),
          EkoAdvancedFilterPanel(
            activeCount: (_dateFilter != null ? 1 : 0) +
                (_serviceFilter != 'Todos' ? 1 : 0) +
                (_employeeFilter != 'Todas' ? 1 : 0),
            onExpandedChanged: (expanded) =>
                setState(() => _showAdvancedFilters = expanded),
            child: const SizedBox.shrink(),
          ),
          if (_showAdvancedFilters) ...[
            // Selector de fecha + Dropdown de servicios
            Row(
              children: [
                Expanded(
                  flex: 4,
                  child: Material(
                    color:
                        isDark ? EkoColors.darkSurface : EkoColors.background,
                    borderRadius: BorderRadius.circular(EkoRadius.md),
                    child: InkWell(
                      onTap: _pickDateFilter,
                      borderRadius: BorderRadius.circular(EkoRadius.md),
                      child: Container(
                        height: 46,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(EkoRadius.md),
                          border: Border.all(
                            color: isDark
                                ? EkoColors.darkBorder
                                : EkoColors.inputBorder,
                          ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                _dateFilter != null
                                    ? formatDisplayDate(_dateFilter!)
                                    : 'dd/mm/aaaa',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: _dateFilter != null
                                      ? (isDark
                                          ? EkoColors.darkTextPrimary
                                          : EkoColors.textPrimary)
                                      : secondaryText,
                                ),
                              ),
                            ),
                            if (_dateFilter != null)
                              GestureDetector(
                                onTap: () => setState(() => _dateFilter = null),
                                child: Icon(
                                  Icons.close_rounded,
                                  size: 16,
                                  color: secondaryText,
                                ),
                              )
                            else
                              Icon(
                                Icons.calendar_today_outlined,
                                size: 16,
                                color: secondaryText,
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 5,
                  child: DropdownButtonFormField<String>(
                    initialValue: _serviceFilter,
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
                        child: Text('Todos los servicios'),
                      ),
                      ..._servicesCatalog.map(
                        (service) => DropdownMenuItem(
                          value: service.name,
                          child: Text(
                            service.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    ],
                    onChanged: (value) {
                      if (value != null) {
                        setState(() => _serviceFilter = value);
                      }
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),

            // Filtros por empleado
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: employeeChips.map((emp) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: EkoFilterPill(
                      label: emp,
                      active: _employeeFilter == emp,
                      onTap: () => setState(() => _employeeFilter = emp),
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 18),
          ],

          // Listado en tarjetas móviles limpias
          if (filtered.isEmpty)
            EkoCard(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
              child: Column(
                children: [
                  Icon(
                    Icons.event_busy_outlined,
                    size: 36,
                    color: secondaryText,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'No se encontraron citas',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Ajusta los filtros o registra una cita nueva.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            )
          else
            ...filtered.map((appointment) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _AppointmentMobileCard(
                  appointment: appointment,
                  borderColor: borderColor,
                  canEdit: widget.appState.hasPermission('Editar citas'),
                  canChangeStatus:
                      widget.appState.hasPermission('Cambiar estado cita'),
                  onViewDetail: () =>
                      AppointmentDetailSheet.show(context, appointment),
                  onEdit: () => _openEditAppointment(appointment),
                  onChangeStatus: () => _changeAppointmentStatus(appointment),
                  onDelete: () => _deleteAppointment(appointment),
                ),
              );
            }),
        ],
      ),
      floatingActionButton: widget.appState.hasPermission('Crear citas')
          ? EkoPrimaryFloatingActionButton(
              label: 'Nueva Cita',
              onPressed: _openCreateAppointment,
            )
          : null,
    );
  }
}

class _AppointmentMobileCard extends StatelessWidget {
  const _AppointmentMobileCard({
    required this.appointment,
    required this.borderColor,
    required this.canEdit,
    required this.canChangeStatus,
    required this.onViewDetail,
    required this.onEdit,
    required this.onChangeStatus,
    required this.onDelete,
  });

  final EkoAppointmentModel appointment;
  final Color borderColor;
  final bool canEdit;
  final bool canChangeStatus;
  final VoidCallback onViewDetail;
  final VoidCallback onEdit;
  final VoidCallback onChangeStatus;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final secondaryText =
        isDark ? EkoColors.darkTextSecondary : EkoColors.textSecondary;
    final primaryText =
        isDark ? EkoColors.darkTextPrimary : EkoColors.textPrimary;

    return EkoCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              EkoAvatar(name: appointment.clientName, size: 38),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      appointment.clientName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      appointment.clientPhone,
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              if (canChangeStatus)
                Semantics(
                  button: true,
                  label: 'Cambiar estado, ${appointment.status}',
                  child: InkWell(
                    onTap: onChangeStatus,
                    borderRadius: BorderRadius.circular(EkoRadius.pill),
                    child: Padding(
                      padding: const EdgeInsets.all(2),
                      child: EkoStatusBadge(label: appointment.status),
                    ),
                  ),
                )
              else
                EkoStatusBadge(label: appointment.status),
            ],
          ),
          const SizedBox(height: 12),
          Divider(height: 1, color: borderColor),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Servicios',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: secondaryText,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      appointment.serviceNames.join(', '),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: primaryText,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Empleados',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: secondaryText,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      appointment.employeeNames.join(', '),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: primaryText,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 14,
            runSpacing: 6,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.calendar_today_outlined,
                    size: 14,
                    color: secondaryText,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    formatEkoDate(appointment.date),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: primaryText,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.access_time_rounded,
                    size: 14,
                    color: secondaryText,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    formatEkoTime(appointment.time),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: primaryText,
                      fontWeight: FontWeight.w600,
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
              AppointmentPaymentBadge(
                paymentStatus: appointment.paymentStatus,
              ),
              const Spacer(),
              EkoIconButton(
                icon: Icons.visibility_outlined,
                tooltip: 'Ver detalle',
                onPressed: onViewDetail,
              ),
              if (canEdit) ...[
                const SizedBox(width: 8),
                EkoIconButton(
                  icon: Icons.edit_outlined,
                  tooltip: 'Editar cita',
                  variant: EkoIconButtonVariant.primary,
                  onPressed: onEdit,
                ),
                const SizedBox(width: 8),
                EkoIconButton(
                  icon: Icons.delete_outline_rounded,
                  tooltip: 'Eliminar cita',
                  onPressed: onDelete,
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
