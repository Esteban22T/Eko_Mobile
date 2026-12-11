import 'package:flutter/material.dart';
import '../../../core/theme/eko_colors.dart';
import '../../../core/theme/eko_theme.dart';
import '../../../core/utils/eko_date_format.dart';
import '../../../core/widgets/eko_widgets.dart';
import '../../users/data/users_mock_data.dart';
import '../data/services_mock_data.dart';

/// Resultado del formulario de creación o edición de una cita.
class AppointmentFormResult {
  const AppointmentFormResult({
    required this.clientName,
    required this.clientPhone,
    required this.status,
    required this.services,
    required this.date,
    required this.time,
    required this.notes,
  });

  final String clientName;
  final String clientPhone;
  final String status;
  final List<EkoAppointmentServiceItem> services;
  final String date;
  final String time;
  final String notes;
}

/// Hoja modal de Nueva / Editar Cita en una sola columna cómoda para móvil.
class AppointmentFormSheet extends StatefulWidget {
  const AppointmentFormSheet({
    super.key,
    required this.servicesCatalog,
    required this.schedules,
    required this.appointments,
    required this.clients,
    required this.employees,
    this.onSubmit,
    this.initialAppointment,
    this.canChangeStatus = true,
  });

  final List<EkoServiceModel> servicesCatalog;
  final List<EkoEmployeeScheduleModel> schedules;
  final List<EkoAppointmentModel> appointments;
  final List<EkoClientMockOption> clients;
  final List<EkoUserModel> employees;
  final EkoFormSubmit<AppointmentFormResult>? onSubmit;
  final EkoAppointmentModel? initialAppointment;
  final bool canChangeStatus;

  static Future<AppointmentFormResult?> show(
    BuildContext context, {
    required List<EkoServiceModel> servicesCatalog,
    required List<EkoEmployeeScheduleModel> schedules,
    required List<EkoAppointmentModel> appointments,
    required List<EkoClientMockOption> clients,
    required List<EkoUserModel> employees,
    EkoFormSubmit<AppointmentFormResult>? onSubmit,
    EkoAppointmentModel? initialAppointment,
    bool canChangeStatus = true,
  }) {
    return showModalBottomSheet<AppointmentFormResult>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => AppointmentFormSheet(
        servicesCatalog: servicesCatalog,
        schedules: schedules,
        appointments: appointments,
        clients: clients,
        employees: employees,
        onSubmit: onSubmit,
        initialAppointment: initialAppointment,
        canChangeStatus: canChangeStatus,
      ),
    );
  }

  @override
  State<AppointmentFormSheet> createState() => _AppointmentFormSheetState();
}

class _AppointmentFormSheetState extends State<AppointmentFormSheet> {
  late String _selectedClient;
  late String _selectedStatus;
  late List<String> _selectedServices;
  late Map<String, String> _employeeByService;
  late String _selectedDate;
  late String _selectedTime;
  late final TextEditingController _notesController;
  Map<String, String> _errors = {};
  bool _isSubmitting = false;
  final _formErrorKey = GlobalKey();
  final _clientFieldKey = GlobalKey();
  final _servicesFieldKey = GlobalKey();
  final _dateFieldKey = GlobalKey();
  final _timeFieldKey = GlobalKey();
  final Map<String, GlobalKey> _employeeFieldKeys = {};

  bool get _isEditing => widget.initialAppointment != null;

  GlobalKey _employeeFieldKey(String serviceName) =>
      _employeeFieldKeys.putIfAbsent(serviceName, GlobalKey.new);

  void _setErrorsAndScroll(Map<String, String> errors, {bool merge = false}) {
    setState(() {
      _errors = merge ? {..._errors, ...errors} : errors;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final key = _firstErrorKey(errors);
      final fieldContext = key?.currentContext;
      if (fieldContext != null) {
        Scrollable.ensureVisible(
          fieldContext,
          duration: const Duration(milliseconds: 300),
          alignment: 0.18,
          curve: Curves.easeInOut,
        );
      }
    });
  }

  GlobalKey? _firstErrorKey(Map<String, String> errors) {
    if (errors.containsKey('client')) return _clientFieldKey;
    if (errors.containsKey('services')) return _servicesFieldKey;
    for (final serviceName in _selectedServices) {
      if (errors.containsKey('employee:$serviceName')) {
        return _employeeFieldKey(serviceName);
      }
    }
    if (errors.containsKey('employees') && _selectedServices.isNotEmpty) {
      return _employeeFieldKey(_selectedServices.first);
    }
    if (errors.containsKey('date')) return _dateFieldKey;
    if (errors.containsKey('time')) return _timeFieldKey;
    if (errors.containsKey('form')) return _formErrorKey;
    return null;
  }

  int? _minutesOfDay(String value) {
    final match = RegExp(r'^(\d{1,2}):(\d{2})').firstMatch(value.trim());
    if (match == null) return null;
    final hour = int.tryParse(match.group(1)!);
    final minute = int.tryParse(match.group(2)!);
    if (hour == null || minute == null || hour > 23 || minute > 59) {
      return null;
    }
    return hour * 60 + minute;
  }

  String _formatMinutes(int minutes) =>
      '${(minutes ~/ 60).toString().padLeft(2, '0')}:'
      '${(minutes % 60).toString().padLeft(2, '0')}';

  List<List<int>> _occupiedIntervals(EkoEmployeeScheduleModel schedule) {
    final intervals = <List<int>>[];
    for (final appointment in widget.appointments) {
      if (appointment.date != _selectedDate ||
          appointment.status == 'Cancelada' ||
          appointment.id == widget.initialAppointment?.id) {
        continue;
      }
      var fallbackStart = _minutesOfDay(appointment.time);
      for (final item in appointment.services) {
        final employeeMatches =
            schedule.id.isNotEmpty && item.employeeId.isNotEmpty
                ? item.employeeId == schedule.id
                : item.employeeName == schedule.employeeName;
        final service = widget.servicesCatalog
            .where((candidate) => candidate.name == item.serviceName)
            .firstOrNull;
        final duration = service?.durationMinutes ?? 0;
        final start = _minutesOfDay(item.startTime) ?? fallbackStart;
        final end = _minutesOfDay(item.endTime) ??
            (start != null && duration > 0 ? start + duration : null);
        if (employeeMatches && start != null && end != null && end > start) {
          intervals.add([start, end]);
        }
        if (end != null) {
          fallbackStart = end;
        } else if (fallbackStart != null && duration > 0) {
          fallbackStart += duration;
        }
      }
    }
    return intervals;
  }

  List<List<int>> _availableIntervals(
    EkoEmployeeScheduleModel schedule,
    EkoDayShift shift,
  ) {
    final start = _minutesOfDay(shift.startTime);
    final end = _minutesOfDay(shift.endTime);
    if (start == null || end == null || end <= start) return const [];

    final occupied = _occupiedIntervals(schedule)
        .where((interval) => interval[0] < end && interval[1] > start)
        .map((interval) => [
              interval[0] < start ? start : interval[0],
              interval[1] > end ? end : interval[1],
            ])
        .toList()
      ..sort((a, b) => a[0].compareTo(b[0]));

    final merged = <List<int>>[];
    for (final interval in occupied) {
      if (merged.isEmpty || interval[0] > merged.last[1]) {
        merged.add(List<int>.from(interval));
      } else if (interval[1] > merged.last[1]) {
        merged.last[1] = interval[1];
      }
    }

    final available = <List<int>>[];
    var cursor = start;
    for (final interval in merged) {
      if (interval[0] > cursor) available.add([cursor, interval[0]]);
      if (interval[1] > cursor) cursor = interval[1];
    }
    if (cursor < end) available.add([cursor, end]);
    return available;
  }

  List<String> get _statusOptions => _isEditing
      ? const ['Programada', 'Confirmada', 'Atendida', 'Cancelada']
      : const ['Programada', 'Confirmada'];

  List<EkoServiceModel> get _selectableServices {
    final active = widget.servicesCatalog.where((s) => s.active).toList();
    if (active.isNotEmpty) return active;
    return widget.servicesCatalog;
  }

  List<EkoUserModel> _employeesForService(String serviceName) {
    final service = widget.servicesCatalog
        .where((item) => item.name == serviceName)
        .firstOrNull;
    final specialty = service?.specialty.trim().toLowerCase() ?? '';
    if (specialty.isEmpty) return const [];

    return widget.employees.where((employee) {
      return employee.active &&
          employee.isEmployee &&
          employee.specialties.any(
            (item) => item.trim().toLowerCase() == specialty,
          );
    }).toList();
  }

  @override
  void initState() {
    super.initState();
    final appointment = widget.initialAppointment;
    _selectedClient =
        appointment?.clientName ?? (widget.clients.firstOrNull?.name ?? '');
    _selectedStatus = appointment?.status ?? 'Programada';
    if (!_statusOptions.contains(_selectedStatus)) {
      _selectedStatus = _statusOptions.first;
    }
    _selectedServices = appointment != null
        ? appointment.services.map((s) => s.serviceName).toList()
        : _selectableServices.isEmpty
            ? []
            : [_selectableServices.first.name];
    _employeeByService = {
      if (appointment != null)
        for (final item in appointment.services)
          item.serviceName: item.employeeId.isNotEmpty
              ? item.employeeId
              : widget.employees
                      .where(
                          (employee) => employee.fullName == item.employeeName)
                      .firstOrNull
                      ?.id ??
                  '',
    };
    _selectedDate = appointment?.date ?? formatIsoDate(DateTime.now());
    _selectedTime = appointment?.time ?? '10:00';
    _notesController = TextEditingController(text: appointment?.notes ?? '');
  }

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  void _toggleService(String serviceName) {
    setState(() {
      if (_selectedServices.contains(serviceName)) {
        _selectedServices.remove(serviceName);
        _employeeByService.remove(serviceName);
      } else {
        _selectedServices.add(serviceName);
      }
      _errors.remove('services');
      _errors.remove('employees');
      _errors.removeWhere((key, _) => key.startsWith('employee:'));
      _errors.remove('form');
    });
  }

  Future<void> _pickDate() async {
    final initial = DateTime.tryParse(_selectedDate) ?? DateTime.now();
    final today = DateTime.now();
    final todayDate = DateTime(today.year, today.month, today.day);
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: initial.isBefore(todayDate) ? initial : todayDate,
      lastDate: DateTime(2100),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _selectedDate = formatIsoDate(picked);
      _errors.remove('date');
      _errors.remove('time');
      _errors.remove('form');
      _errors.removeWhere((key, _) => key.startsWith('employee:'));
    });
  }

  Future<void> _pickTime() async {
    final initial = parseTimeOfDay24(_selectedTime);
    final picked = await showTimePicker(
      context: context,
      initialTime: initial,
    );
    if (picked == null || !mounted) return;
    setState(() {
      _selectedTime = formatTimeOfDay24(picked);
      _errors.remove('time');
      _errors.remove('form');
      _errors.removeWhere((key, _) => key.startsWith('employee:'));
    });
  }

  Future<void> _submit() async {
    final errors = <String, String>{};
    if (_selectedClient.isEmpty) {
      errors['client'] = 'Selecciona un cliente';
    }
    if (_selectedServices.isEmpty) {
      errors['services'] = 'Selecciona al menos un servicio';
    }
    final missingEmployee = _selectedServices.any((name) {
      final selectedEmployee = _employeeByService[name];
      return selectedEmployee == null ||
          !_employeesForService(name)
              .any((employee) => employee.id == selectedEmployee);
    });
    if (missingEmployee) {
      errors['employees'] =
          'Selecciona un empleado con la especialidad correspondiente a cada servicio.';
    }
    if (_selectedDate.isEmpty) {
      errors['date'] = 'Selecciona una fecha';
    }
    if (_selectedTime.isEmpty) {
      errors['time'] = 'Selecciona una hora de inicio';
    }

    _setErrorsAndScroll(errors);
    if (errors.isNotEmpty) return;

    final client = widget.clients.firstWhere(
      (c) => c.name == _selectedClient,
      orElse: () =>
          EkoClientMockOption(name: _selectedClient, phone: '3000000000'),
    );

    var cursorTime = _selectedTime;
    final items = <EkoAppointmentServiceItem>[];
    for (final serviceName in _selectedServices) {
      final matchedService = widget.servicesCatalog
          .where((s) => s.name == serviceName)
          .firstOrNull;
      final duration = matchedService?.durationMinutes ?? 45;
      final endTime = addMinutesToTime(cursorTime, duration);
      final employee = _employeesForService(serviceName)
          .where((item) => item.id == _employeeByService[serviceName])
          .firstOrNull!;
      items.add(
        EkoAppointmentServiceItem(
          serviceName: serviceName,
          employeeName: employee.fullName,
          employeeId: employee.id,
          startTime: cursorTime,
          endTime: endTime,
        ),
      );
      cursorTime = endTime;
    }

    final result = AppointmentFormResult(
      clientName: client.name,
      clientPhone: client.phone,
      status: _selectedStatus,
      services: items,
      date: _selectedDate,
      time: _selectedTime,
      notes: _notesController.text.trim(),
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
      _setErrorsAndScroll(submitErrors, merge: true);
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
    final primaryText =
        isDark ? EkoColors.darkTextPrimary : EkoColors.textPrimary;
    final secondaryText =
        isDark ? EkoColors.darkTextSecondary : EkoColors.textSecondary;

    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final screenHeight = MediaQuery.sizeOf(context).height;
    final availableHeight =
        (screenHeight - bottomInset).clamp(280.0, screenHeight);

    final parsedDate = DateTime.tryParse(_selectedDate);
    final weekday = parsedDate?.weekday ?? 1;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Container(
        constraints: BoxConstraints(maxHeight: availableHeight * 0.94),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(EkoRadius.modal),
          ),
        ),
        child: Column(
          children: [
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
                        _isEditing ? 'Editar Cita' : 'Nueva Cita',
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      EkoIconButton(
                        icon: Icons.close_rounded,
                        tooltip: 'Cerrar',
                        size: 32,
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Divider(height: 1, color: borderColor),
            Expanded(
              child: FocusTraversalGroup(
                policy: WidgetOrderTraversalPolicy(),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (_errors.containsKey('form')) ...[
                        KeyedSubtree(
                          key: _formErrorKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _InlineErrorText(text: _errors['form']!),
                              const SizedBox(height: 12),
                            ],
                          ),
                        ),
                      ],
                      // Cliente *
                      KeyedSubtree(
                        key: _clientFieldKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _RequiredLabel(
                                label: 'Cliente', color: primaryText),
                            const SizedBox(height: 6),
                            DropdownButtonFormField<String>(
                              initialValue: widget.clients.any((client) =>
                                      client.name == _selectedClient)
                                  ? _selectedClient
                                  : null,
                              isExpanded: true,
                              decoration: _dropdownDecoration(isDark),
                              items: widget.clients
                                  .map(
                                    (client) => DropdownMenuItem(
                                      value: client.name,
                                      child: Text(client.name),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (value) {
                                if (value != null) {
                                  setState(() {
                                    _selectedClient = value;
                                    _errors.remove('client');
                                    _errors.remove('form');
                                  });
                                }
                              },
                            ),
                            if (_errors.containsKey('client')) ...[
                              const SizedBox(height: 6),
                              _InlineErrorText(text: _errors['client']!),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),

                      if (widget.canChangeStatus) ...[
                        _RequiredLabel(label: 'Estado', color: primaryText),
                        const SizedBox(height: 6),
                        DropdownButtonFormField<String>(
                          initialValue: _selectedStatus,
                          isExpanded: true,
                          decoration: _dropdownDecoration(isDark),
                          items: _statusOptions
                              .map(
                                (status) => DropdownMenuItem(
                                  value: status,
                                  child: Text(status),
                                ),
                              )
                              .toList(),
                          onChanged: (value) {
                            if (value != null) {
                              setState(() => _selectedStatus = value);
                            }
                          },
                        ),
                        const SizedBox(height: 16),
                      ],

                      // Servicios *
                      KeyedSubtree(
                        key: _servicesFieldKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                _RequiredLabel(
                                  label: 'Servicios',
                                  color: primaryText,
                                ),
                                Text(
                                  '${_selectedServices.length} ${_selectedServices.length == 1 ? 'seleccionado' : 'seleccionados'}',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: secondaryText,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            LayoutBuilder(
                              builder: (context, constraints) {
                                const spacing = 8.0;
                                final columns =
                                    constraints.maxWidth >= 520 ? 3 : 2;
                                final tileWidth = (constraints.maxWidth -
                                        spacing * (columns - 1)) /
                                    columns;

                                return Wrap(
                                  spacing: spacing,
                                  runSpacing: spacing,
                                  children: _selectableServices.map((service) {
                                    final checked = _selectedServices
                                        .contains(service.name);
                                    return SizedBox(
                                      width: tileWidth,
                                      child: Material(
                                        color: checked
                                            ? (isDark
                                                ? EkoColors.darkPrimarySoft
                                                    .withValues(alpha: 0.4)
                                                : EkoColors.primarySoft
                                                    .withValues(alpha: 0.45))
                                            : bg,
                                        borderRadius:
                                            BorderRadius.circular(EkoRadius.sm),
                                        child: InkWell(
                                          onTap: () =>
                                              _toggleService(service.name),
                                          borderRadius: BorderRadius.circular(
                                              EkoRadius.sm),
                                          child: Container(
                                            constraints: const BoxConstraints(
                                              minHeight: 76,
                                            ),
                                            padding: const EdgeInsets.all(8),
                                            decoration: BoxDecoration(
                                              borderRadius:
                                                  BorderRadius.circular(
                                                EkoRadius.sm,
                                              ),
                                              border: Border.all(
                                                color: checked
                                                    ? EkoColors.primaryAccent
                                                    : borderColor,
                                              ),
                                            ),
                                            child: Row(
                                              children: [
                                                Checkbox(
                                                  value: checked,
                                                  activeColor:
                                                      EkoColors.primary,
                                                  visualDensity:
                                                      VisualDensity.compact,
                                                  materialTapTargetSize:
                                                      MaterialTapTargetSize
                                                          .shrinkWrap,
                                                  onChanged: (_) =>
                                                      _toggleService(
                                                          service.name),
                                                ),
                                                const SizedBox(width: 6),
                                                Expanded(
                                                  child: Column(
                                                    mainAxisAlignment:
                                                        MainAxisAlignment
                                                            .center,
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment
                                                            .start,
                                                    children: [
                                                      Text(
                                                        service.name,
                                                        maxLines: 2,
                                                        overflow: TextOverflow
                                                            .ellipsis,
                                                        style: theme
                                                            .textTheme.bodySmall
                                                            ?.copyWith(
                                                          fontWeight: checked
                                                              ? FontWeight.w700
                                                              : FontWeight.w500,
                                                          color: primaryText,
                                                        ),
                                                      ),
                                                      const SizedBox(height: 3),
                                                      Text(
                                                        '${service.durationMinutes} min · ${formatCop(service.price)}',
                                                        maxLines: 1,
                                                        overflow: TextOverflow
                                                            .ellipsis,
                                                        style: theme.textTheme
                                                            .labelSmall
                                                            ?.copyWith(
                                                          color: secondaryText,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                    );
                                  }).toList(),
                                );
                              },
                            ),
                            Text(
                              'Se atenderán uno después del otro, en el orden en que selecciones los servicios.',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: secondaryText,
                              ),
                            ),
                            if (_errors.containsKey('services')) ...[
                              const SizedBox(height: 6),
                              _InlineErrorText(text: _errors['services']!),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Selectores de empleado para cada servicio seleccionado
                      ...List.generate(_selectedServices.length, (index) {
                        final serviceName = _selectedServices[index];
                        final eligibleEmployees =
                            _employeesForService(serviceName);
                        final eligibleNames = eligibleEmployees
                            .map((employee) => employee.id)
                            .toList();
                        final selectedEmployee =
                            _employeeByService[serviceName] ?? '';
                        final assigned =
                            eligibleNames.contains(selectedEmployee)
                                ? selectedEmployee
                                : '';
                        return Padding(
                          key: _employeeFieldKey(serviceName),
                          padding: const EdgeInsets.only(bottom: 14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _RequiredLabel(
                                label: 'Empleado asignado a $serviceName',
                                color: primaryText,
                              ),
                              const SizedBox(height: 6),
                              DropdownButtonFormField<String>(
                                initialValue: assigned,
                                isExpanded: true,
                                decoration: _dropdownDecoration(isDark),
                                items: [
                                  DropdownMenuItem(
                                    value: '',
                                    child: Text(
                                      eligibleNames.isEmpty
                                          ? 'No hay empleados con esta especialidad'
                                          : 'Selecciona un empleado',
                                    ),
                                  ),
                                  ...eligibleNames.map(
                                    (emp) => DropdownMenuItem(
                                      value: emp,
                                      child: Text(
                                        eligibleEmployees
                                            .firstWhere(
                                              (employee) => employee.id == emp,
                                            )
                                            .fullName,
                                      ),
                                    ),
                                  ),
                                ],
                                onChanged: (value) {
                                  setState(() {
                                    _employeeByService[serviceName] =
                                        value ?? '';
                                    _errors.remove('employees');
                                    _errors.remove('employee:$serviceName');
                                    _errors.remove('form');
                                  });
                                },
                              ),
                              if (_errors
                                  .containsKey('employee:$serviceName')) ...[
                                const SizedBox(height: 6),
                                _InlineErrorText(
                                  text: _errors['employee:$serviceName']!,
                                ),
                              ],
                            ],
                          ),
                        );
                      }),
                      if (_errors.containsKey('employees')) ...[
                        _InlineErrorText(text: _errors['employees']!),
                        const SizedBox(height: 12),
                      ],

                      EkoResponsiveFormRow(
                        first: KeyedSubtree(
                          key: _dateFieldKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _RequiredLabel(
                                label: 'Fecha',
                                color: primaryText,
                              ),
                              const SizedBox(height: 6),
                              _PickerFieldBox(
                                value: formatDisplayDate(_selectedDate),
                                icon: Icons.calendar_today_outlined,
                                onTap: _pickDate,
                              ),
                            ],
                          ),
                        ),
                        second: KeyedSubtree(
                          key: _timeFieldKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _RequiredLabel(
                                label: 'Hora de inicio',
                                color: primaryText,
                              ),
                              const SizedBox(height: 6),
                              _PickerFieldBox(
                                value: formatEkoTime(_selectedTime),
                                icon: Icons.access_time_rounded,
                                onTap: _pickTime,
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (_errors.containsKey('date') ||
                          _errors.containsKey('time')) ...[
                        const SizedBox(height: 6),
                        if (_errors.containsKey('date'))
                          _InlineErrorText(text: _errors['date']!),
                        if (_errors.containsKey('time'))
                          _InlineErrorText(text: _errors['time']!),
                      ],
                      const SizedBox(height: 16),

                      // Resumen de disponibilidad de empleados
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: isDark
                              ? EkoColors.darkPrimarySoft
                                  .withValues(alpha: 0.25)
                              : const Color(0xFFFFF9FB),
                          borderRadius: BorderRadius.circular(EkoRadius.md),
                          border: Border.all(
                            color: isDark
                                ? EkoColors.darkPrimaryText
                                    .withValues(alpha: 0.35)
                                : EkoColors.primaryAccent
                                    .withValues(alpha: 0.65),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Disponibilidad de empleados · ${formatLongSpanishDate(_selectedDate)}',
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: primaryText,
                              ),
                            ),
                            const SizedBox(height: 8),
                            ...widget.schedules.map((schedule) {
                              final dayShift = schedule.shifts[weekday];
                              final hasShift = dayShift != null &&
                                  schedule.active &&
                                  dayShift.enabled &&
                                  dayShift.active;
                              final shiftStart = hasShift
                                  ? _minutesOfDay(dayShift.startTime)
                                  : null;
                              final shiftEnd = hasShift
                                  ? _minutesOfDay(dayShift.endTime)
                                  : null;
                              final occupied = hasShift
                                  ? _occupiedIntervals(schedule)
                                      .where((interval) {
                                        return shiftStart != null &&
                                            shiftEnd != null &&
                                            interval[0] < shiftEnd &&
                                            interval[1] > shiftStart;
                                      })
                                      .map<List<int>>((interval) {
                                        final start = shiftStart;
                                        final end = shiftEnd;
                                        if (start == null || end == null) {
                                          return interval;
                                        }
                                        return [
                                          interval[0] < start
                                              ? start
                                              : interval[0],
                                          interval[1] > end ? end : interval[1],
                                        ];
                                      })
                                      .map((interval) =>
                                          '${_formatMinutes(interval[0])}–${_formatMinutes(interval[1])}')
                                      .toList()
                                  : const <String>[];
                              final available = hasShift
                                  ? _availableIntervals(schedule, dayShift)
                                  : const <List<int>>[];
                              final isAssigned = widget.employees.any(
                                (employee) =>
                                    employee.fullName ==
                                        schedule.employeeName &&
                                    _employeeByService.values
                                        .contains(employee.id),
                              );
                              return Container(
                                padding:
                                    const EdgeInsets.only(top: 8, bottom: 4),
                                decoration: BoxDecoration(
                                  border: Border(
                                    top: BorderSide(
                                      color: isDark
                                          ? EkoColors.darkBorder
                                          : const Color(0xFFF4E3E8),
                                    ),
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '${schedule.employeeName}${isAssigned ? ' · Asignada' : ''}',
                                      style:
                                          theme.textTheme.labelMedium?.copyWith(
                                        fontWeight: FontWeight.w600,
                                        color: primaryText,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    if (hasShift) ...[
                                      Text(
                                        'Turno: ${dayShift.startTime}–${dayShift.endTime}',
                                        style:
                                            theme.textTheme.bodySmall?.copyWith(
                                          fontSize: 11.5,
                                          color: secondaryText,
                                        ),
                                      ),
                                      if (occupied.isNotEmpty)
                                        Text(
                                          'Ocupado: ${occupied.join(' · ')}',
                                          style: theme.textTheme.bodySmall
                                              ?.copyWith(
                                            fontSize: 11.5,
                                            color: EkoColors.errorFg,
                                          ),
                                        ),
                                      Text(
                                        available.isEmpty
                                            ? 'Sin franjas disponibles'
                                            : 'Disponible: ${available.map((range) => '${_formatMinutes(range[0])}–${_formatMinutes(range[1])}').join(' · ')}',
                                        style:
                                            theme.textTheme.bodySmall?.copyWith(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w600,
                                          color: available.isEmpty
                                              ? EkoColors.errorFg
                                              : EkoColors.successFg,
                                        ),
                                      ),
                                    ] else
                                      Text(
                                        'Sin turno activo este día',
                                        style:
                                            theme.textTheme.bodySmall?.copyWith(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w500,
                                          color: EkoColors.errorFg,
                                        ),
                                      ),
                                  ],
                                ),
                              );
                            }),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Observaciones
                      Text(
                        'Observaciones',
                        style: theme.textTheme.labelMedium?.copyWith(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: primaryText,
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextField(
                        controller: _notesController,
                        maxLines: 3,
                        style: theme.textTheme.bodyLarge?.copyWith(
                          fontSize: 14,
                          color: primaryText,
                        ),
                        cursorColor: EkoColors.primary,
                        decoration: InputDecoration(
                          hintText: 'Observaciones de la cita...',
                          filled: true,
                          fillColor: bg,
                          contentPadding: const EdgeInsets.all(14),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(EkoRadius.sm),
                            borderSide: BorderSide(
                              color: isDark
                                  ? EkoColors.darkBorder
                                  : EkoColors.inputBorder,
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(EkoRadius.sm),
                            borderSide: BorderSide(
                              color: isDark
                                  ? EkoColors.darkPrimaryText
                                  : EkoColors.primary,
                              width: 1.5,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Divider(height: 1, color: borderColor),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
              child: SafeArea(
                top: false,
                child: Row(
                  children: [
                    Expanded(
                      child: EkoGhostButton(
                        label: 'Cancelar',
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: EkoPrimaryButton(
                        label: _isEditing ? 'Guardar' : 'Crear Cita',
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

  InputDecoration _dropdownDecoration(bool isDark) {
    return InputDecoration(
      filled: true,
      fillColor: isDark ? EkoColors.darkSurface : EkoColors.background,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 12,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(EkoRadius.sm),
        borderSide: BorderSide(
          color: isDark ? EkoColors.darkBorder : EkoColors.inputBorder,
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(EkoRadius.sm),
        borderSide: BorderSide(
          color: isDark ? EkoColors.darkPrimaryText : EkoColors.primary,
          width: 1.5,
        ),
      ),
    );
  }
}

class _RequiredLabel extends StatelessWidget {
  const _RequiredLabel({
    required this.label,
    required this.color,
  });

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return RichText(
      text: TextSpan(
        text: label,
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: color,
            ),
        children: const [
          TextSpan(
            text: ' *',
            style: TextStyle(
              color: EkoColors.primary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _InlineErrorText extends StatelessWidget {
  const _InlineErrorText({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Icon(
          Icons.warning_amber_rounded,
          size: 15,
          color: EkoColors.errorFg,
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            text,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: EkoColors.errorFg,
                  fontWeight: FontWeight.w500,
                ),
          ),
        ),
      ],
    );
  }
}

class _PickerFieldBox extends StatelessWidget {
  const _PickerFieldBox({
    required this.value,
    required this.icon,
    required this.onTap,
  });

  final String value;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final bg = isDark ? EkoColors.darkSurface : EkoColors.background;
    final borderColor = isDark ? EkoColors.darkBorder : EkoColors.inputBorder;
    final primaryText =
        isDark ? EkoColors.darkTextPrimary : EkoColors.textPrimary;
    final secondaryText =
        isDark ? EkoColors.darkTextSecondary : EkoColors.textSecondary;

    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(EkoRadius.sm),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(EkoRadius.sm),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(EkoRadius.sm),
            border: Border.all(color: borderColor),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                value,
                style: theme.textTheme.bodyLarge?.copyWith(
                  fontSize: 14,
                  color: primaryText,
                ),
              ),
              Icon(icon, size: 18, color: secondaryText),
            ],
          ),
        ),
      ),
    );
  }
}
