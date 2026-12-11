import 'package:flutter/material.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/eko_colors.dart';
import '../../core/theme/eko_theme.dart';
import '../../core/state/eko_app_state.dart';
import '../../core/utils/eko_date_format.dart';
import '../../core/widgets/eko_widgets.dart';
import '../users/data/users_mock_data.dart';
import 'data/services_mock_data.dart';
import 'widgets/schedule_detail_sheet.dart';
import 'widgets/schedule_form_sheet.dart';

DateTime _mondayOfWeek(DateTime date) {
  final day = DateTime(date.year, date.month, date.day);
  return day.subtract(Duration(days: day.weekday - DateTime.monday));
}

/// Vista 1 del módulo Servicios: Agenda / Horarios de Empleados.
class SchedulesScreen extends StatefulWidget {
  const SchedulesScreen({super.key, required this.appState});

  final EkoAppState appState;

  @override
  State<SchedulesScreen> createState() => _SchedulesScreenState();
}

class _SchedulesScreenState extends State<SchedulesScreen> {
  final _searchController = TextEditingController();
  late List<EkoEmployeeScheduleModel> _schedules;
  late List<EkoAppointmentModel> _mockAppointments;
  bool _isLoading = false;
  bool _isSaving = false;
  bool _isLoadingAvailability = false;
  String? _availabilityMessage;

  String _searchQuery = '';
  String _employeeFilter = 'Todos';
  String _statusFilter = 'Todos';

  DateTime _weekStart = _mondayOfWeek(DateTime.now());
  String? _selectedEmployee;
  String? _selectedDate;

  @override
  void initState() {
    super.initState();
    _schedules = widget.appState.schedules;
    _mockAppointments = widget.appState.appointments;
    if (!widget.appState.useMockData) _loadSchedules();
  }

  Future<void> _loadSchedules() async {
    setState(() => _isLoading = true);
    try {
      final response = await widget.appState.api.get('/api/horarios');
      final schedules = _mapSchedules(
        response['horarios'] as List? ?? const [],
      );
      var appointments = <EkoAppointmentModel>[];
      if (widget.appState.hasPermission('Ver citas')) {
        final appointmentsResponse =
            await widget.appState.api.get('/api/citas');
        appointments = (appointmentsResponse['citas'] as List? ?? const [])
            .whereType<Map<String, dynamic>>()
            .map(_appointmentFromJson)
            .toList();
      }
      if (widget.appState.hasPermission('Ver empleados')) {
        final usersResponse = await widget.appState.api.get('/api/usuarios');
        widget.appState.users = (usersResponse['usuarios'] as List? ?? const [])
            .whereType<Map<String, dynamic>>()
            .map((item) {
          final roles = (item['roles'] as List? ?? const [])
              .whereType<Map<String, dynamic>>()
              .map((role) => role['nombre']?.toString() ?? '')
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
            specialties: (item['especialidades'] as List? ?? const [])
                .whereType<Map<String, dynamic>>()
                .map((specialty) => specialty['nombre']?.toString() ?? '')
                .where((name) => name.isNotEmpty)
                .toList(),
            services: (item['servicios'] as List? ?? const [])
                .whereType<Map<String, dynamic>>()
                .map((service) => service['nombre']?.toString() ?? '')
                .where((name) => name.isNotEmpty)
                .toList(),
            createdAt: formatEkoDate(item['fechaRegistro'], fallback: ''),
          );
        }).toList();
      }
      if (!mounted) return;
      setState(() {
        _schedules = schedules;
        _mockAppointments = appointments;
        widget.appState.schedules = schedules;
        widget.appState.appointments = appointments;
        widget.appState.syncBusinessNotifications();
        _isLoading = false;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      _showFeedback(error.message);
    }
  }

  List<EkoEmployeeScheduleModel> _mapSchedules(List<dynamic> entries) {
    final grouped = <String, List<Map<String, dynamic>>>{};
    for (final item in entries.whereType<Map<String, dynamic>>()) {
      final id = item['empleadoId']?.toString() ?? '';
      grouped.putIfAbsent(id, () => []).add(item);
    }
    return grouped.entries.map((entry) {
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
        employeeName: entry.value.first['empleadoNombre']?.toString() ?? '',
        active: entry.value.any((item) => item['activo'] == true),
        shifts: shifts,
      );
    }).toList();
  }

  EkoAppointmentModel _appointmentFromJson(Map<String, dynamic> item) {
    return EkoAppointmentModel(
      id: item['id'].toString(),
      clientName: item['clienteNombre']?.toString() ?? '',
      clientPhone: item['clienteTelefono']?.toString() ?? '',
      services: (item['servicios'] as List? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map((service) => EkoAppointmentServiceItem(
                serviceName: service['servicioNombre']?.toString() ?? '',
                employeeName: service['empleadoNombre']?.toString() ?? '',
                startTime: service['horaInicio']?.toString() ?? '',
                endTime: service['horaFin']?.toString() ?? '',
                employeeId: service['empleadoId']?.toString() ?? '',
              ))
          .toList(),
      date: item['fecha']?.toString() ?? '',
      time: item['hora']?.toString() ?? '',
      status: item['estado']?.toString() ?? '',
      paymentStatus: item['estadoPago']?.toString() ?? '',
      paidAmount: (item['montoPagado'] as num?)?.round() ?? 0,
      notes: item['observaciones']?.toString() ?? '',
    );
  }

  Future<void> _loadAvailability(
    EkoEmployeeScheduleModel schedule,
    String date,
  ) async {
    if (widget.appState.useMockData ||
        (!widget.appState.hasPermission('Ver empleados') &&
            !widget.appState.hasPermission('Ver disponibilidad'))) {
      return;
    }
    final employeeId = int.tryParse(schedule.id);
    if (employeeId == null) return;
    setState(() {
      _isLoadingAvailability = true;
      _availabilityMessage = null;
    });
    try {
      final response = await widget.appState.api.get(
        '/api/horarios/disponibilidad',
        queryParameters: {
          'fecha': date,
          'empleadoId': employeeId.toString(),
        },
      );
      final availability = (response['disponibilidad'] as List? ?? const [])
          .whereType<Map<String, dynamic>>()
          .firstOrNull;
      final blocks = availability?['bloquesOcupados'] as List? ?? const [];
      if (!mounted) return;
      setState(() {
        _availabilityMessage = availability == null
            ? 'Sin disponibilidad registrada para este día.'
            : '${availability['empleadoNombre'] ?? schedule.employeeName}: ${availability['horarioInicio'] ?? '—'}–${availability['horarioFin'] ?? '—'} · ${blocks.length} bloques ocupados';
        _isLoadingAvailability = false;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _availabilityMessage = error.message;
        _isLoadingAvailability = false;
      });
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<String> get _employeeOptions => {
        ...widget.appState.users
            .where((user) => user.active && user.isEmployee)
            .map((user) => user.fullName.trim())
            .where((name) => name.isNotEmpty),
        ..._schedules
            .map((schedule) => schedule.employeeName.trim())
            .where((name) => name.isNotEmpty),
      }.toList();

  List<EkoEmployeeScheduleModel> get _filteredSchedules {
    final q = _searchQuery.trim().toLowerCase();
    return _schedules.where((schedule) {
      final matchesSearch =
          q.isEmpty || schedule.employeeName.toLowerCase().contains(q);
      final matchesEmployee = _employeeFilter == 'Todos' ||
          schedule.employeeName == _employeeFilter;
      final matchesStatus = _statusFilter == 'Todos' ||
          (_statusFilter == 'Activo' ? schedule.active : !schedule.active);
      return matchesSearch && matchesEmployee && matchesStatus;
    }).toList();
  }

  List<EkoEmployeeScheduleModel> get _visibleWeekSchedules {
    return _schedules.where((schedule) {
      return _employeeFilter == 'Todos' ||
          schedule.employeeName == _employeeFilter;
    }).toList();
  }

  List<EkoAppointmentModel> get _selectedDayAppointments {
    if (_selectedEmployee == null || _selectedDate == null) return const [];
    return _mockAppointments.where((appointment) {
      return appointment.date == _selectedDate &&
          appointment.employeeNames.contains(_selectedEmployee);
    }).toList()
      ..sort((a, b) => a.time.compareTo(b.time));
  }

  void _showFeedback(String message) {
    showEkoToast(context, message);
    widget.appState.recordSuccessfulAction(message);
  }

  Future<Map<String, String>?> _saveSchedule(
    ScheduleFormResult result,
  ) async {
    if (_isSaving) return {'form': 'El guardado ya está en curso.'};
    final employee = widget.appState.users
        .where((user) => user.fullName == result.employeeName)
        .firstOrNull;
    final schedule = _schedules
        .where((item) => item.employeeName == result.employeeName)
        .firstOrNull;
    final employeeId = int.tryParse(employee?.id ?? schedule?.id ?? '');
    if (employeeId == null) {
      return {
        'employee': 'No se encontró el empleado seleccionado en el servidor.',
      };
    }

    setState(() => _isSaving = true);
    try {
      await widget.appState.api.put(
        '/api/horarios/empleado/$employeeId',
        {
          'turnos': [
            for (var day = 1; day <= 7; day++)
              {
                'diaSemana': day,
                'horaInicio': result.shifts[day]?.startTime ?? '08:00',
                'horaFin': result.shifts[day]?.endTime ?? '17:00',
                'activo': result.shifts[day]?.enabled ?? false,
              },
          ],
        },
      );
      await _loadSchedules();
      _showFeedback(
          'Horario de ${result.employeeName} guardado correctamente.');
      return null;
    } on ApiException catch (error) {
      return apiExceptionFieldErrors(
        error,
        fieldKeywords: const {
          'employee': ['empleado'],
          'form': ['horario', 'turno'],
          'time': ['hora', 'día', 'dia'],
        },
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  void _changeWeek(int offsetWeeks) {
    setState(() {
      _weekStart = _weekStart.add(Duration(days: offsetWeeks * 7));
      _selectedEmployee = null;
      _selectedDate = null;
    });
  }

  Future<void> _openCreateOrEditSchedule({
    EkoEmployeeScheduleModel? initialSchedule,
  }) async {
    final canEditEmployees = widget.appState.hasPermission('Editar empleados');
    final permission = initialSchedule != null || canEditEmployees
        ? 'Editar empleados'
        : 'Crear empleados';
    if (!_requirePermission(permission, 'gestionar horarios')) return;
    final employeeOptions = initialSchedule != null || canEditEmployees
        ? _employeeOptions
        : _employeeOptions
            .where(
              (name) =>
                  !_schedules.any((schedule) => schedule.employeeName == name),
            )
            .toList();
    if (employeeOptions.isEmpty) {
      _showFeedback('No hay empleados sin horario para asignar.');
      return;
    }
    final result = await ScheduleFormSheet.show(
      context,
      employeeOptions: employeeOptions,
      existingSchedules: _schedules,
      initialSchedule: initialSchedule,
      onSubmit: widget.appState.useMockData ? null : _saveSchedule,
    );
    if (!mounted || result == null) return;
    if (!widget.appState.useMockData) return;
    final existingSchedule = _schedules
        .where((schedule) => schedule.employeeName == result.employeeName)
        .firstOrNull;
    final resultPermission =
        existingSchedule == null ? 'Crear empleados' : 'Editar empleados';
    if (!_requirePermission(resultPermission, 'gestionar horarios')) return;

    setState(() {
      final exists =
          _schedules.any((s) => s.employeeName == result.employeeName);
      if (exists) {
        _schedules = _schedules
            .map(
              (s) => s.employeeName == result.employeeName
                  ? s.copyWith(shifts: result.shifts)
                  : s,
            )
            .toList();
      } else {
        _schedules = [
          ..._schedules,
          EkoEmployeeScheduleModel(
            id: 'H-${(_schedules.length + 1).toString().padLeft(3, '0')}',
            employeeName: result.employeeName,
            active: true,
            shifts: result.shifts,
          ),
        ];
      }
      widget.appState.schedules = _schedules;
      widget.appState.update();
    });
    _showFeedback('Horario de ${result.employeeName} guardado');
  }

  bool _requirePermission(String permission, String action) {
    if (widget.appState.hasPermission(permission)) return true;
    _showFeedback('No tienes permiso para $action.');
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final filtered = _filteredSchedules;
    final weekSchedules = _visibleWeekSchedules;
    final weekDates = List.generate(
      7,
      (index) => _weekStart.add(Duration(days: index)),
    );
    final borderColor = isDark ? EkoColors.darkBorder : EkoColors.border;
    final secondaryText =
        isDark ? EkoColors.darkTextSecondary : EkoColors.textSecondary;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 108),
        children: [
          if (_isLoading) const LinearProgressIndicator(),
          const EkoPageHeader(
            title: 'Horarios de Empleados',
            description:
                'Configura turnos laborales; las citas se crean y administran en Gestión de Citas.',
          ),
          const SizedBox(height: 16),

          // Buscador + Filtros
          EkoSearchInput(
            controller: _searchController,
            placeholder: 'Buscar por empleado...',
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
            activeCount: _employeeFilter == 'Todos' ? 0 : 1,
            child: _DropdownFilterField(
              label: 'Empleado',
              value: _employeeFilter,
              options: [
                const MapEntry('Todos', 'Todos los empleados'),
                ..._employeeOptions.map((name) => MapEntry(name, name)),
              ],
              onChanged: (value) {
                if (value != null) {
                  setState(() => _employeeFilter = value);
                }
              },
            ),
          ),
          const SizedBox(height: 18),

          // Tarjetas móviles de horarios por empleado
          if (filtered.isEmpty)
            EkoCard(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 26),
              child: Column(
                children: [
                  Icon(
                    Icons.schedule_outlined,
                    size: 34,
                    color: secondaryText,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'No se encontraron horarios',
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
            ...filtered.map(
              (schedule) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _EmployeeScheduleCard(
                  schedule: schedule,
                  canEdit: widget.appState.hasPermission('Editar empleados'),
                  onViewDetail: () =>
                      ScheduleDetailSheet.show(context, schedule),
                  onEdit: () =>
                      _openCreateOrEditSchedule(initialSchedule: schedule),
                ),
              ),
            ),

          const SizedBox(height: 8),

          // Sección Agenda semanal
          EkoCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Agenda semanal',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${formatWeekRange(_weekStart)} · Selecciona un día para consultar sus citas.',
                        style: theme.textTheme.bodySmall,
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          EkoGhostButton(
                            label: '‹ Semana anterior',
                            onPressed: () => _changeWeek(-1),
                          ),
                          EkoGhostButton(
                            label: 'Semana siguiente ›',
                            onPressed: () => _changeWeek(1),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Divider(height: 1, color: borderColor),

                // Grilla semanal adaptada a móvil con desplazamiento horizontal.
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 14, 14, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.chevron_right_rounded,
                              size: 14,
                              color: secondaryText,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              'Desliza los días para ver la semana completa',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: secondaryText,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Columna fija de nombres
                          SizedBox(
                            width: 82,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const SizedBox(height: 42),
                                ...weekSchedules.map(
                                  (schedule) => Container(
                                    height: 46,
                                    margin: const EdgeInsets.only(bottom: 8),
                                    alignment: Alignment.centerLeft,
                                    child: Text(
                                      schedule.firstName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style:
                                          theme.textTheme.bodyMedium?.copyWith(
                                        fontWeight: FontWeight.w600,
                                        color: isDark
                                            ? EkoColors.darkTextPrimary
                                            : EkoColors.textPrimary,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 6),
                          // Columnas LUN a DOM
                          Expanded(
                            child: SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  // Cabecera LUN..DOM
                                  Row(
                                    children: List.generate(7, (index) {
                                      final date = weekDates[index];
                                      return Container(
                                        width: 86,
                                        height: 42,
                                        margin: EdgeInsets.only(
                                          right: index < 6 ? 6 : 0,
                                        ),
                                        alignment: Alignment.center,
                                        child: Column(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            Text(
                                              kWeekDayShortNames[index]
                                                  .toUpperCase(),
                                              style: theme.textTheme.labelSmall
                                                  ?.copyWith(
                                                fontSize: 10.5,
                                                fontWeight: FontWeight.w700,
                                                color: secondaryText,
                                                letterSpacing: 0.4,
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              '${date.day}',
                                              style: theme.textTheme.labelSmall
                                                  ?.copyWith(
                                                fontSize: 11.5,
                                                fontWeight: FontWeight.w700,
                                                color: secondaryText,
                                              ),
                                            ),
                                          ],
                                        ),
                                      );
                                    }),
                                  ),
                                  // Filas de turnos por empleado
                                  ...weekSchedules.map((schedule) {
                                    return Padding(
                                      padding: const EdgeInsets.only(bottom: 8),
                                      child: Row(
                                        children: List.generate(7, (index) {
                                          final dayNumber = index + 1;
                                          final date = weekDates[index];
                                          final iso = formatIsoDate(date);
                                          final shift =
                                              schedule.shifts[dayNumber];
                                          final hasShift =
                                              shift != null && shift.enabled;
                                          final isActiveShift =
                                              hasShift && shift.active;
                                          final isSelected =
                                              _selectedEmployee ==
                                                      schedule.employeeName &&
                                                  _selectedDate == iso;

                                          final cellBg = isActiveShift
                                              ? (isDark
                                                  ? EkoColors.darkPrimarySoft
                                                  : EkoColors.primarySoft)
                                              : (isDark
                                                  ? EkoColors
                                                      .darkSurfaceSecondary
                                                  : EkoColors.surfaceSecondary);
                                          final cellBorder = isSelected
                                              ? EkoColors.primary
                                              : isActiveShift
                                                  ? EkoColors.primaryAccent
                                                      .withValues(alpha: 0.6)
                                                  : borderColor;
                                          final cellFg = isActiveShift
                                              ? (isDark
                                                  ? EkoColors.darkPrimaryText
                                                  : EkoColors.primary)
                                              : secondaryText;

                                          return Padding(
                                            padding: EdgeInsets.only(
                                              right: index < 6 ? 6 : 0,
                                            ),
                                            child: Material(
                                              color: cellBg,
                                              borderRadius:
                                                  BorderRadius.circular(
                                                EkoRadius.sm,
                                              ),
                                              child: InkWell(
                                                onTap: () {
                                                  setState(() {
                                                    _selectedEmployee =
                                                        schedule.employeeName;
                                                    _selectedDate = iso;
                                                  });
                                                  _loadAvailability(
                                                    schedule,
                                                    iso,
                                                  );
                                                },
                                                borderRadius:
                                                    BorderRadius.circular(
                                                  EkoRadius.sm,
                                                ),
                                                child: Container(
                                                  width: 86,
                                                  height: 46,
                                                  alignment: Alignment.center,
                                                  decoration: BoxDecoration(
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                      EkoRadius.sm,
                                                    ),
                                                    border: Border.all(
                                                      color: cellBorder,
                                                      width:
                                                          isSelected ? 1.8 : 1,
                                                    ),
                                                  ),
                                                  child: hasShift
                                                      ? Text(
                                                          '${shift.startTime}–${shift.endTime}',
                                                          textAlign:
                                                              TextAlign.center,
                                                          style: theme.textTheme
                                                              .labelSmall
                                                              ?.copyWith(
                                                            fontSize: 10.5,
                                                            fontWeight:
                                                                FontWeight.w700,
                                                            color: cellFg,
                                                            letterSpacing: 0,
                                                          ),
                                                        )
                                                      : Text(
                                                          'Libre',
                                                          style: theme.textTheme
                                                              .labelSmall
                                                              ?.copyWith(
                                                            fontSize: 10.5,
                                                            color: secondaryText
                                                                .withValues(
                                                              alpha: 0.65,
                                                            ),
                                                          ),
                                                        ),
                                                ),
                                              ),
                                            ),
                                          );
                                        }),
                                      ),
                                    );
                                  }),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // Bloque inferior con citas del día seleccionado
                if (_selectedEmployee != null && _selectedDate != null) ...[
                  Divider(height: 1, color: borderColor),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Citas de $_selectedEmployee · ${formatLongSpanishDate(_selectedDate!)}',
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            EkoIconButton(
                              icon: Icons.close_rounded,
                              tooltip: 'Cerrar consulta',
                              size: 28,
                              onPressed: () {
                                setState(() {
                                  _selectedEmployee = null;
                                  _selectedDate = null;
                                });
                              },
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        if (_isLoadingAvailability)
                          const LinearProgressIndicator(),
                        if (_availabilityMessage != null) ...[
                          Text(
                            _availabilityMessage!,
                            style: theme.textTheme.bodySmall,
                          ),
                          const SizedBox(height: 10),
                        ],
                        if (_selectedDayAppointments.isEmpty)
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? EkoColors.darkSurfaceSecondary
                                  : EkoColors.surfaceSecondary,
                              borderRadius: BorderRadius.circular(EkoRadius.sm),
                              border: Border.all(color: borderColor),
                            ),
                            child: Text(
                              'No hay citas programadas para este día.',
                              style: theme.textTheme.bodySmall,
                            ),
                          )
                        else
                          ..._selectedDayAppointments.map((appointment) {
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: isDark
                                      ? EkoColors.darkSurfaceSecondary
                                      : EkoColors.surfaceSecondary,
                                  borderRadius:
                                      BorderRadius.circular(EkoRadius.sm),
                                  border: Border.all(color: borderColor),
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 9,
                                        vertical: 6,
                                      ),
                                      decoration: BoxDecoration(
                                        color: isDark
                                            ? EkoColors.darkPrimarySoft
                                            : EkoColors.primarySoft,
                                        borderRadius:
                                            BorderRadius.circular(EkoRadius.sm),
                                      ),
                                      child: Text(
                                        formatEkoTime(appointment.time),
                                        style: theme.textTheme.labelMedium
                                            ?.copyWith(
                                          fontWeight: FontWeight.w700,
                                          color: isDark
                                              ? EkoColors.darkPrimaryText
                                              : EkoColors.primary,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            appointment.clientName,
                                            style: theme.textTheme.labelLarge
                                                ?.copyWith(
                                              fontSize: 13.5,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            appointment.serviceNames.join(', '),
                                            style: theme.textTheme.bodySmall,
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    EkoStatusBadge(label: appointment.status),
                                  ],
                                ),
                              ),
                            );
                          }),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
      floatingActionButton: widget.appState.hasPermission('Crear empleados')
          ? EkoPrimaryFloatingActionButton(
              label: 'Asignar Horario',
              onPressed: () => _openCreateOrEditSchedule(),
            )
          : null,
    );
  }
}

class _EmployeeScheduleCard extends StatelessWidget {
  const _EmployeeScheduleCard({
    required this.schedule,
    required this.canEdit,
    required this.onViewDetail,
    required this.onEdit,
  });

  final EkoEmployeeScheduleModel schedule;
  final bool canEdit;
  final VoidCallback onViewDetail;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final borderColor = isDark ? EkoColors.darkBorder : EkoColors.border;
    final chipBg = isDark ? EkoColors.darkPrimarySoft : EkoColors.primarySoft;
    final chipFg = isDark ? EkoColors.darkPrimaryText : EkoColors.primary;
    final secondaryText =
        isDark ? EkoColors.darkTextSecondary : EkoColors.textSecondary;

    final enabledShifts = schedule.shifts.entries
        .where((entry) => entry.value.enabled)
        .toList()
      ..sort((a, b) => a.key.compareTo(b.key));

    return EkoCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              EkoAvatar(name: schedule.employeeName, size: 38),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  schedule.employeeName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              EkoStatusBadge(
                label: schedule.active ? 'Activo' : 'Inactivo',
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Turnos por día',
            style: theme.textTheme.labelSmall?.copyWith(
              color: secondaryText,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          if (enabledShifts.isEmpty)
            Text(
              'Sin turnos asignados',
              style: theme.textTheme.bodySmall,
            )
          else
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: enabledShifts.map((entry) {
                final shortDay = kWeekDayShortNames[entry.key - 1];
                final shift = entry.value;
                return Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: shift.active
                        ? chipBg
                        : (isDark
                            ? EkoColors.darkSurfaceSecondary
                            : EkoColors.surfaceInactive),
                    borderRadius: BorderRadius.circular(EkoRadius.sm),
                  ),
                  child: Text(
                    '$shortDay ${shift.startTime}–${shift.endTime}',
                    style: theme.textTheme.labelSmall?.copyWith(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: shift.active ? chipFg : secondaryText,
                      letterSpacing: 0,
                    ),
                  ),
                );
              }).toList(),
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
              const SizedBox(width: 8),
              if (canEdit)
                EkoIconButton(
                  icon: Icons.edit_outlined,
                  tooltip: 'Editar horario',
                  variant: EkoIconButtonVariant.primary,
                  onPressed: onEdit,
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DropdownFilterField extends StatelessWidget {
  const _DropdownFilterField({
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
  });

  final String label;
  final String value;
  final List<MapEntry<String, String>> options;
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
            fontWeight: FontWeight.w600,
            color: isDark ? EkoColors.darkTextPrimary : EkoColors.textPrimary,
          ),
        ),
        const SizedBox(height: 6),
        DropdownButtonFormField<String>(
          initialValue: value,
          isExpanded: true,
          decoration: InputDecoration(
            filled: true,
            fillColor: isDark ? EkoColors.darkSurface : EkoColors.background,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 10,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(EkoRadius.md),
              borderSide: BorderSide(
                color: isDark ? EkoColors.darkBorder : EkoColors.inputBorder,
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(EkoRadius.md),
              borderSide: BorderSide(
                color: isDark ? EkoColors.darkPrimaryText : EkoColors.primary,
                width: 1.5,
              ),
            ),
          ),
          items: options
              .map(
                (entry) => DropdownMenuItem(
                  value: entry.key,
                  child: Text(
                    entry.value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontSize: 13,
                      color: isDark
                          ? EkoColors.darkTextPrimary
                          : EkoColors.textPrimary,
                    ),
                  ),
                ),
              )
              .toList(),
          onChanged: onChanged,
        ),
      ],
    );
  }
}
