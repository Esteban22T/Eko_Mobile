import 'package:flutter/material.dart';
import '../../../core/theme/eko_colors.dart';
import '../../../core/theme/eko_theme.dart';
import '../../../core/widgets/eko_widgets.dart';
import '../data/services_mock_data.dart';

/// Resultado devuelto al asignar o editar un horario semanal.
class ScheduleFormResult {
  const ScheduleFormResult({
    required this.employeeName,
    required this.shifts,
  });

  final String employeeName;
  final Map<int, EkoDayShift> shifts;
}

/// Hoja modal de Asignar / Editar Horario adaptada a pantalla móvil.
class ScheduleFormSheet extends StatefulWidget {
  const ScheduleFormSheet({
    super.key,
    required this.employeeOptions,
    required this.existingSchedules,
    this.initialSchedule,
    this.onSubmit,
  });

  final List<String> employeeOptions;
  final List<EkoEmployeeScheduleModel> existingSchedules;
  final EkoEmployeeScheduleModel? initialSchedule;
  final EkoFormSubmit<ScheduleFormResult>? onSubmit;

  static Future<ScheduleFormResult?> show(
    BuildContext context, {
    required List<String> employeeOptions,
    required List<EkoEmployeeScheduleModel> existingSchedules,
    EkoEmployeeScheduleModel? initialSchedule,
    EkoFormSubmit<ScheduleFormResult>? onSubmit,
  }) {
    return showModalBottomSheet<ScheduleFormResult>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ScheduleFormSheet(
        employeeOptions: employeeOptions,
        existingSchedules: existingSchedules,
        initialSchedule: initialSchedule,
        onSubmit: onSubmit,
      ),
    );
  }

  @override
  State<ScheduleFormSheet> createState() => _ScheduleFormSheetState();
}

class _ScheduleFormSheetState extends State<ScheduleFormSheet> {
  late String _selectedEmployee;
  late Map<int, EkoDayShift> _dailyShifts;
  String? _errorMessage;
  bool _isSubmitting = false;

  bool get _isEditing => widget.initialSchedule != null;

  @override
  void initState() {
    super.initState();
    _selectedEmployee = widget.initialSchedule?.employeeName ??
        (widget.employeeOptions.isNotEmpty ? widget.employeeOptions.first : '');
    _dailyShifts = _buildShiftsForEmployee(_selectedEmployee);
  }

  Map<int, EkoDayShift> _buildShiftsForEmployee(String employeeName) {
    final existing = widget.initialSchedule ??
        widget.existingSchedules
            .where((s) => s.employeeName == employeeName)
            .firstOrNull;
    return {
      for (var day = 1; day <= 7; day++)
        day: existing?.shifts[day] ??
            EkoDayShift(
              dayOfWeek: day,
              enabled: false,
              startTime: '08:00',
              endTime: '17:00',
            ),
    };
  }

  Future<void> _pickTime({
    required int day,
    required bool isStart,
  }) async {
    final shift = _dailyShifts[day]!;
    if (!shift.enabled) return;

    final initial = parseTimeOfDay24(
      isStart ? shift.startTime : shift.endTime,
    );
    final picked = await showTimePicker(
      context: context,
      initialTime: initial,
    );
    if (picked == null || !mounted) return;

    final formatted = formatTimeOfDay24(picked);
    setState(() {
      _dailyShifts[day] = isStart
          ? shift.copyWith(startTime: formatted)
          : shift.copyWith(endTime: formatted);
      _errorMessage = null;
    });
  }

  Future<void> _submit() async {
    final enabledDays =
        _dailyShifts.values.where((shift) => shift.enabled).toList();
    if (_selectedEmployee.isEmpty || enabledDays.isEmpty) {
      setState(() {
        _errorMessage = 'Selecciona un empleado y al menos un día laboral.';
      });
      return;
    }

    final invalidRange = enabledDays.any(
      (shift) => shift.startTime.compareTo(shift.endTime) >= 0,
    );
    if (invalidRange) {
      setState(() {
        _errorMessage =
            'La hora de fin debe ser mayor a la hora de inicio en cada día.';
      });
      return;
    }

    final result = ScheduleFormResult(
      employeeName: _selectedEmployee,
      shifts: Map<int, EkoDayShift>.from(_dailyShifts),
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
        _errorMessage = submitErrors!['employee'] ??
            submitErrors['form'] ??
            'Revisa el horario.';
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
    final primaryText =
        isDark ? EkoColors.darkTextPrimary : EkoColors.textPrimary;
    final secondaryText =
        isDark ? EkoColors.darkTextSecondary : EkoColors.textSecondary;

    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final screenHeight = MediaQuery.sizeOf(context).height;
    final availableHeight =
        (screenHeight - bottomInset).clamp(280.0, screenHeight);

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Container(
        constraints: BoxConstraints(maxHeight: availableHeight * 0.92),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(EkoRadius.modal),
          ),
        ),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 8, 14, 10),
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
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        _isEditing ? 'Editar Horario' : 'Asignar Horario',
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
            Expanded(
              child: FocusTraversalGroup(
                policy: WidgetOrderTraversalPolicy(),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      RichText(
                        text: TextSpan(
                          text: 'Empleado',
                          style: theme.textTheme.labelMedium?.copyWith(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: primaryText,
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
                      ),
                      const SizedBox(height: 6),
                      DropdownButtonFormField<String>(
                        initialValue: _selectedEmployee.isEmpty
                            ? null
                            : _selectedEmployee,
                        isExpanded: true,
                        decoration: InputDecoration(
                          filled: true,
                          fillColor: _isEditing
                              ? (isDark
                                  ? EkoColors.darkSurfaceSecondary
                                  : EkoColors.surfaceSecondary)
                              : bg,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(EkoRadius.sm),
                            borderSide: BorderSide(color: borderColor),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(EkoRadius.sm),
                            borderSide: BorderSide(
                              color: isDark
                                  ? EkoColors.darkBorder
                                  : EkoColors.inputBorder,
                            ),
                          ),
                        ),
                        items: widget.employeeOptions
                            .map(
                              (name) => DropdownMenuItem(
                                value: name,
                                child: Text(name),
                              ),
                            )
                            .toList(),
                        onChanged: _isEditing
                            ? null
                            : (value) {
                                if (value == null) return;
                                setState(() {
                                  _selectedEmployee = value;
                                  _dailyShifts = _buildShiftsForEmployee(value);
                                  _errorMessage = null;
                                });
                              },
                      ),
                      const SizedBox(height: 12),
                      RichText(
                        text: TextSpan(
                          text: 'Horario individual por día',
                          style: theme.textTheme.labelMedium?.copyWith(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: primaryText,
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
                      ),
                      const SizedBox(height: 7),
                      ...List.generate(7, (index) {
                        final day = index + 1;
                        final shift = _dailyShifts[day]!;
                        final activeCardBg = isDark
                            ? EkoColors.darkPrimarySoft.withValues(alpha: 0.35)
                            : EkoColors.primarySoft.withValues(alpha: 0.45);
                        final inactiveCardBg = isDark
                            ? EkoColors.darkSurfaceSecondary
                            : EkoColors.surfaceSecondary;

                        return Padding(
                          padding: const EdgeInsets.only(bottom: 7),
                          child: Container(
                            padding: const EdgeInsets.all(9),
                            decoration: BoxDecoration(
                              color:
                                  shift.enabled ? activeCardBg : inactiveCardBg,
                              borderRadius: BorderRadius.circular(EkoRadius.md),
                              border: Border.all(
                                color: shift.enabled
                                    ? EkoColors.primaryAccent
                                    : borderColor,
                                width: 1,
                              ),
                            ),
                            child: Column(
                              children: [
                                InkWell(
                                  onTap: () {
                                    setState(() {
                                      _dailyShifts[day] = shift.copyWith(
                                        enabled: !shift.enabled,
                                      );
                                      _errorMessage = null;
                                    });
                                  },
                                  borderRadius:
                                      BorderRadius.circular(EkoRadius.sm),
                                  child: Row(
                                    children: [
                                      SizedBox(
                                        width: 22,
                                        height: 22,
                                        child: Checkbox(
                                          value: shift.enabled,
                                          activeColor: EkoColors.primary,
                                          onChanged: (checked) {
                                            setState(() {
                                              _dailyShifts[day] =
                                                  shift.copyWith(
                                                enabled: checked ?? false,
                                              );
                                              _errorMessage = null;
                                            });
                                          },
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Text(
                                          kWeekDayNames[index],
                                          style: theme.textTheme.titleSmall
                                              ?.copyWith(
                                            fontWeight: FontWeight.w600,
                                            color: primaryText,
                                          ),
                                        ),
                                      ),
                                      EkoStatusBadge(
                                        label:
                                            shift.enabled ? 'Laboral' : 'Libre',
                                      ),
                                    ],
                                  ),
                                ),
                                if (shift.enabled) ...[
                                  const SizedBox(height: 7),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: _TimePickerBox(
                                          label: 'Inicio',
                                          value: shift.startTime,
                                          onTap: () => _pickTime(
                                            day: day,
                                            isStart: true,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: _TimePickerBox(
                                          label: 'Fin',
                                          value: shift.endTime,
                                          onTap: () => _pickTime(
                                            day: day,
                                            isStart: false,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ] else
                                  Padding(
                                    padding: const EdgeInsets.only(top: 4),
                                    child: Align(
                                      alignment: Alignment.centerLeft,
                                      child: Text(
                                        'Sin turno laboral asignado',
                                        style:
                                            theme.textTheme.bodySmall?.copyWith(
                                          color: secondaryText,
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        );
                      }),
                      if (_errorMessage != null) ...[
                        const SizedBox(height: 4),
                        EkoBanner(
                          kind: EkoBannerKind.error,
                          message: _errorMessage!,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
            Divider(height: 1, color: borderColor),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 9, 16, 12),
              child: SafeArea(
                top: false,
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
                        label:
                            _isEditing ? 'Guardar Cambios' : 'Asignar Horario',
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

class _TimePickerBox extends StatelessWidget {
  const _TimePickerBox({
    required this.label,
    required this.value,
    required this.onTap,
  });

  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final bg = isDark ? EkoColors.darkSurface : EkoColors.background;
    final borderColor = isDark ? EkoColors.darkBorder : EkoColors.inputBorder;
    final secondaryText =
        isDark ? EkoColors.darkTextSecondary : EkoColors.textSecondary;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: secondaryText,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 4),
        Material(
          color: bg,
          borderRadius: BorderRadius.circular(EkoRadius.sm),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(EkoRadius.sm),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 6),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(EkoRadius.sm),
                border: Border.all(color: borderColor),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    value,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: isDark
                          ? EkoColors.darkTextPrimary
                          : EkoColors.textPrimary,
                    ),
                  ),
                  Icon(
                    Icons.access_time_rounded,
                    size: 16,
                    color: secondaryText,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
