import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/eko_colors.dart';
import '../../core/theme/eko_theme.dart';
import '../../core/state/eko_app_state.dart';
import '../../core/utils/eko_date_format.dart';
import '../../core/widgets/eko_widgets.dart';
import 'data/sales_mock_data.dart';
import 'widgets/payment_form_sheet.dart';
import 'widgets/payment_methods_sheet.dart';
import 'widgets/sale_detail_sheet.dart';

/// Vista 2 del módulo Ventas: Pagos de Citas / Registro de Ventas.
class SalesScreen extends StatefulWidget {
  const SalesScreen({super.key, required this.appState});

  final EkoAppState appState;

  @override
  State<SalesScreen> createState() => _SalesScreenState();
}

class _SalesScreenState extends State<SalesScreen> {
  final _searchController = TextEditingController();
  late List<EkoSaleModel> _sales;
  late List<String> _paymentMethods;
  late List<EkoPayableAppointmentOption> _payableAppointments;

  String _searchQuery = '';
  String _employeeFilter = 'Todos';
  String _statusFilter = 'Todos';
  String? _dateFilter;
  bool _isLoading = false;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _sales = widget.appState.sales;
    _paymentMethods = widget.appState.paymentMethods;
    _payableAppointments = widget.appState.payableAppointmentOptions;
    if (!widget.appState.useMockData) _loadSales();
  }

  Future<void> _loadSales() async {
    setState(() => _isLoading = true);
    try {
      final responses = await Future.wait([
        widget.appState.api.get('/api/pagos'),
        widget.appState.api.get('/api/metodos-pago'),
        widget.appState.api.get('/api/pagos/citas-pendientes'),
      ]);
      final sales = (responses[0]['pagos'] as List? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(_saleFromJson)
          .toList();
      final methods = (responses[1]['metodosPago'] as List? ?? const [])
          .whereType<Map<String, dynamic>>()
          .toList();
      final payable = (responses[2]['citasPendientes'] as List? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map((item) => EkoPayableAppointmentOption(
                appointmentId: item['citaId'].toString(),
                clientName: item['clienteNombre']?.toString() ?? '',
                employeeName: _labelValue(item['empleados']),
                serviceName: _labelValue(item['servicios']),
                date: item['fecha']?.toString() ?? '',
                time: item['hora']?.toString() ?? '',
                totalAmount: ((item['montoNeto'] ?? item['montoTotal']) as num?)
                        ?.round() ??
                    0,
              ))
          .toList();
      if (!mounted) return;
      setState(() {
        _sales = sales;
        _paymentMethods =
            methods.map((item) => item['nombre']?.toString() ?? '').toList();
        _payableAppointments = payable;
        widget.appState.sales = sales;
        widget.appState.paymentMethods = _paymentMethods;
        widget.appState.paymentMethodRecords = methods;
        _isLoading = false;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      _showFeedback(error.message);
    }
  }

  String _labelValue(Object? value) {
    if (value is List) return value.map((item) => item.toString()).join(', ');
    return value?.toString() ?? '';
  }

  EkoSaleModel _saleFromJson(Map<String, dynamic> item) {
    final details = (item['detalles'] as List? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map((detail) => EkoPaymentEntry(
              dateLabel: formatEkoDateTime(detail['fechaPago']),
              payMethod: detail['metodoPagoNombre']?.toString() ?? '',
              amount:
                  ((detail['monto'] ?? detail['abono']) as num?)?.round() ?? 0,
            ))
        .toList();
    return EkoSaleModel(
      id: item['id'].toString(),
      appointmentId: item['citaId'].toString(),
      clientName: item['clienteNombre']?.toString() ?? '',
      serviceName: item['servicioNombre']?.toString() ?? '',
      employeeName: item['empleadoNombre']?.toString() ?? '',
      date: item['fechaCita']?.toString() ?? item['fecha']?.toString() ?? '',
      time: item['horaCita']?.toString() ?? item['hora']?.toString() ?? '',
      totalAmount:
          ((item['montoNeto'] ?? item['montoTotal']) as num?)?.round() ?? 0,
      payMethod: item['ultimoMetodoPago']?.toString() ?? '',
      status: item['estado']?.toString() ?? 'Pendiente',
      payments: details,
    );
  }

  int _paymentMethodId(String name) {
    final method = widget.appState.paymentMethodRecords
        .where((item) => item['nombre'] == name)
        .firstOrNull;
    final id = int.tryParse(method?['id']?.toString() ?? '');
    if (id == null) {
      throw ApiException(
        statusCode: 0,
        message: 'No se encontró el método de pago "$name" en el servidor.',
      );
    }
    return id;
  }

  void _syncAppointmentPayment(Map<String, dynamic> payment) {
    final appointmentId = payment['citaId']?.toString();
    if (appointmentId == null) return;
    final appointmentState = payment['citaEstado']?.toString();
    final appointmentPaymentState = payment['citaEstadoPago']?.toString();
    final paid = (payment['montoPagado'] as num?)?.round();
    widget.appState.appointments = widget.appState.appointments.map((item) {
      if (item.id != appointmentId) return item;
      return item.copyWith(
        status: appointmentState?.isNotEmpty == true
            ? appointmentState
            : item.status,
        paymentStatus: appointmentPaymentState?.isNotEmpty == true
            ? appointmentPaymentState
            : item.paymentStatus,
        paidAmount: paid ?? item.paidAmount,
      );
    }).toList();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<EkoSaleModel> get _filteredSales {
    final q = _searchQuery.trim().toLowerCase();
    return _sales.where((sale) {
      final matchesSearch = q.isEmpty ||
          sale.clientName.toLowerCase().contains(q) ||
          sale.serviceName.toLowerCase().contains(q) ||
          sale.employeeName.toLowerCase().contains(q);
      final matchesEmployee =
          _employeeFilter == 'Todos' || sale.employeeName == _employeeFilter;
      final matchesStatus =
          _statusFilter == 'Todos' || sale.status == _statusFilter;
      final matchesDate = _dateFilter == null || sale.date == _dateFilter;
      return matchesSearch && matchesEmployee && matchesStatus && matchesDate;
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

  Future<void> _pickDateFilter() async {
    final initial = _dateFilter != null
        ? (DateTime.tryParse(_dateFilter!) ?? DateTime(2026, 12, 1))
        : DateTime(2026, 12, 1);
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2025, 1, 1),
      lastDate: DateTime(2028, 12, 31),
    );
    if (picked == null || !mounted) return;
    setState(() => _dateFilter = formatIsoDate(picked));
  }

  Future<void> _copySalesCsv(List<EkoSaleModel> sales) async {
    if (sales.isEmpty) {
      showEkoToast(
        context,
        'No hay registros para copiar.',
        kind: EkoToastKind.warning,
      );
      return;
    }

    String cell(Object? value) => '"${value.toString().replaceAll('"', '""')}"';
    final rows = <List<Object?>>[
      [
        'Cita',
        'Cliente',
        'Empleado',
        'Servicio',
        'Fecha',
        'Hora',
        'Valor total',
        'Pagado',
        'Saldo',
        'Estado',
        'Último método de pago',
      ],
      ...sales.map(
        (sale) => [
          sale.appointmentId,
          sale.clientName,
          sale.employeeName,
          sale.serviceName,
          formatEkoDate(sale.date),
          formatEkoTime(sale.time),
          sale.totalAmount,
          sale.paidAmount,
          sale.balance,
          sale.status,
          sale.latestPayMethod,
        ],
      ),
    ];
    await Clipboard.setData(
      ClipboardData(
        text: rows.map((row) => row.map(cell).join(',')).join('\r\n'),
      ),
    );
    if (mounted) {
      showEkoToast(
        context,
        'Datos CSV copiados al portapapeles.',
        kind: EkoToastKind.info,
      );
    }
  }

  Future<Map<String, String>?> _savePayment(
    PaymentFormResult result,
  ) async {
    if (_isSaving) return {'form': 'El registro ya está en curso.'};
    setState(() => _isSaving = true);
    try {
      final existing = _sales
          .where(
            (sale) => sale.appointmentId == result.appointment.appointmentId,
          )
          .firstOrNull;
      final body = {
        'metodoPagoId': _paymentMethodId(result.payMethod),
        'monto': result.amount,
      };
      final response = existing == null
          ? await widget.appState.api.post('/api/pagos', {
              ...body,
              'citaId': int.parse(result.appointment.appointmentId),
            })
          : await widget.appState.api.post(
              '/api/pagos/${existing.id}/abonos',
              body,
            );
      final payment = response['pago'];
      if (payment is! Map<String, dynamic>) {
        throw const ApiException(
          statusCode: 0,
          message: 'El servidor no devolvió el pago registrado.',
        );
      }
      _syncAppointmentPayment(payment);
      await _loadSales();
      _showFeedback(
        'Pago de ${formatCop(result.amount)} registrado para ${result.appointment.clientName}.',
      );
      return null;
    } on ApiException catch (error) {
      return apiExceptionFieldErrors(
        error,
        fieldKeywords: const {
          'amount': ['monto', 'saldo', 'abono', 'pago'],
          'appointment': ['cita'],
          'method': ['método', 'metodo'],
        },
      );
    } on FormatException {
      return {
        'appointment': 'El identificador de la cita no es válido.',
      };
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<Map<String, String>?> _savePaymentMethods(
    List<String> updated,
  ) async {
    if (_isSaving) return {'form': 'El guardado ya está en curso.'};
    var addingMethod = false;
    setState(() => _isSaving = true);
    try {
      final oldNames = _paymentMethods.toSet();
      final newNames = updated.toSet();
      for (final name in updated.where((name) => !oldNames.contains(name))) {
        addingMethod = true;
        await widget.appState.api.post('/api/metodos-pago', {'nombre': name});
        setState(() {
          _paymentMethods = [..._paymentMethods, name];
          widget.appState.paymentMethods = _paymentMethods;
        });
      }

      final previousRecords =
          List<Map<String, dynamic>>.from(widget.appState.paymentMethodRecords);
      for (final method in previousRecords) {
        final name = method['nombre']?.toString() ?? '';
        if (!newNames.contains(name)) {
          addingMethod = false;
          await widget.appState.api.delete(
            '/api/metodos-pago/${method['id']}',
          );
          setState(() {
            _paymentMethods =
                _paymentMethods.where((item) => item != name).toList();
            widget.appState.paymentMethods = _paymentMethods;
            widget.appState.paymentMethodRecords = widget
                .appState.paymentMethodRecords
                .where((item) => item['id'] != method['id'])
                .toList();
          });
        }
      }
      await _loadSales();
      _showFeedback('Métodos de pago actualizados correctamente.');
      return null;
    } on ApiException catch (error) {
      return apiExceptionFieldErrors(
        error,
        fieldKeywords: addingMethod
            ? const {
                'method': ['método', 'metodo', 'nombre'],
              }
            : const {},
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _openPaymentMethods() async {
    if (!_requirePermission('Editar ventas', 'gestionar métodos de pago')) {
      return;
    }
    final updated = await PaymentMethodsSheet.show(
      context,
      methods: _paymentMethods,
      canEdit: widget.appState.hasPermission('Editar ventas'),
      onSubmit: widget.appState.useMockData ? null : _savePaymentMethods,
    );
    if (!mounted || updated == null) return;
    if (!widget.appState.useMockData) return;
    if (!_requirePermission('Editar ventas', 'gestionar métodos de pago')) {
      return;
    }
    setState(() {
      _paymentMethods = updated;
      widget.appState.paymentMethods = updated;
      widget.appState.update();
    });
  }

  Future<void> _openRegisterPayment({String? appointmentId}) async {
    if (!_requirePermission('Crear ventas', 'registrar pagos')) return;
    final result = await PaymentFormSheet.show(
      context,
      sales: _sales,
      paymentMethods: _paymentMethods,
      appointments: _payableAppointments,
      initialAppointmentId: appointmentId,
      onSubmit: widget.appState.useMockData ? null : _savePayment,
    );
    if (!mounted || result == null) return;
    if (!widget.appState.useMockData) return;
    if (!_requirePermission('Crear ventas', 'registrar pagos')) return;

    final existing = _sales
        .where((s) => s.appointmentId == result.appointment.appointmentId)
        .firstOrNull;
    final newEntry = EkoPaymentEntry(
      dateLabel: formatEkoDate(DateTime.now()),
      payMethod: result.payMethod,
      amount: result.amount,
    );

    setState(() {
      if (existing != null) {
        final updatedPayments = [...existing.payments, newEntry];
        final totalPaid = updatedPayments.fold<int>(
          0,
          (sum, item) => sum + item.amount,
        );
        final nextStatus =
            totalPaid >= existing.totalAmount ? 'Pagada' : 'Abono';
        _sales = _sales.map((item) {
          if (item.id != existing.id) return item;
          return item.copyWith(
            payMethod: result.payMethod,
            status: nextStatus,
            payments: updatedPayments,
          );
        }).toList();
      } else {
        final nextStatus = result.amount >= result.appointment.totalAmount
            ? 'Pagada'
            : 'Abono';
        _sales = [
          EkoSaleModel(
            id: 'V-${(_sales.length + 1).toString().padLeft(3, '0')}',
            appointmentId: result.appointment.appointmentId,
            clientName: result.appointment.clientName,
            serviceName: result.appointment.serviceName,
            employeeName: result.appointment.employeeName,
            date: result.appointment.date,
            time: result.appointment.time,
            totalAmount: result.appointment.totalAmount,
            payMethod: result.payMethod,
            status: nextStatus,
            payments: [newEntry],
          ),
          ..._sales,
        ];
      }
      final sale = _sales
          .where(
              (item) => item.appointmentId == result.appointment.appointmentId)
          .firstOrNull;
      if (sale != null && sale.balance == 0) {
        widget.appState.appointments = widget.appState.appointments.map((item) {
          if (item.id != sale.appointmentId) return item;
          return item.copyWith(
            status: 'Atendida',
            paymentStatus: 'Pagada',
            paidAmount: sale.paidAmount,
          );
        }).toList();
      } else if (sale != null) {
        widget.appState.appointments = widget.appState.appointments.map((item) {
          if (item.id != sale.appointmentId) return item;
          return item.copyWith(
            paymentStatus: 'Abono',
            paidAmount: sale.paidAmount,
          );
        }).toList();
      }
      widget.appState.sales = _sales;
      widget.appState.update();
    });
    _showFeedback(
      'Pago de ${formatCop(result.amount)} registrado para ${result.appointment.clientName}',
    );
  }

  Future<void> _toggleVoidStatus(EkoSaleModel sale) async {
    if (!_requirePermission('Anular ventas', 'anular o restaurar ventas')) {
      return;
    }
    final isVoided = sale.status == 'Anulada';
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
                const SizedBox(height: 16),
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: isVoided ? EkoColors.successBg : EkoColors.errorBg,
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    isVoided ? Icons.restore_rounded : Icons.close_rounded,
                    color: isVoided ? EkoColors.successFg : EkoColors.errorFg,
                    size: 24,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  isVoided ? '¿Restaurar esta venta?' : '¿Anular esta venta?',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  isVoided
                      ? 'Se restaurará el estado de pago de la cita de ${sale.clientName}.'
                      : 'La venta de ${sale.clientName} pasará a estado Anulada.',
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
                        label: isVoided ? 'Sí, restaurar' : 'Sí, anular',
                        danger: !isVoided,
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
    if (!_requirePermission('Anular ventas', 'anular o restaurar ventas')) {
      return;
    }
    if (!widget.appState.useMockData) {
      if (_isSaving) return;
      setState(() => _isSaving = true);
      try {
        await widget.appState.api.patch('/api/pagos/${sale.id}/anular');
        await _loadSales();
      } on ApiException catch (error) {
        _showFeedback(error.message);
      } finally {
        if (mounted) setState(() => _isSaving = false);
      }
      return;
    }
    setState(() {
      _sales = _sales.map((item) {
        if (item.id != sale.id) return item;
        if (isVoided) {
          final restoredStatus = item.paidAmount == 0
              ? 'Pendiente'
              : (item.balance == 0 ? 'Pagada' : 'Abono');
          return item.copyWith(status: restoredStatus);
        }
        return item.copyWith(status: 'Anulada');
      }).toList();
      widget.appState.sales = _sales;
      widget.appState.update();
    });
    _showFeedback(isVoided ? 'Venta restaurada' : 'Venta anulada');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final filtered = _filteredSales;
    final secondaryText =
        isDark ? EkoColors.darkTextSecondary : EkoColors.textSecondary;

    const statusOptions = [
      'Todos',
      'Pagada',
      'Abono',
      'Pendiente',
      'Anulada',
    ];

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 108),
        children: [
          if (_isLoading) const LinearProgressIndicator(),
          EkoPageHeader(
            title: 'Pagos de Citas',
            description:
                'Consulta las citas con pagos recibidos y registra abonos hasta completar el valor del servicio',
            action: Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (widget.appState.hasPermission('Editar ventas'))
                  EkoGhostButton(
                    label: 'Métodos de pago',
                    onPressed: _openPaymentMethods,
                  ),
                EkoGhostButton(
                  label: 'Copiar CSV',
                  icon: Icons.copy_rounded,
                  onPressed: () => _copySalesCsv(filtered),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Buscador y filtros avanzados
          EkoSearchInput(
            controller: _searchController,
            placeholder: 'Buscar por cliente, servicio o empleado...',
            onChanged: (value) => setState(() => _searchQuery = value),
          ),
          const SizedBox(height: 10),
          EkoAdvancedFilterPanel(
            activeCount: (_dateFilter != null ? 1 : 0) +
                (_employeeFilter != 'Todos' ? 1 : 0),
            child: Row(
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
                    initialValue: _employeeFilter,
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
                        child: Text('Todos los empleados'),
                      ),
                      ...widget.appState.employeeOptions.map(
                        (emp) => DropdownMenuItem(
                          value: emp,
                          child: Text(emp),
                        ),
                      ),
                    ],
                    onChanged: (value) {
                      if (value != null) {
                        setState(() => _employeeFilter = value);
                      }
                    },
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: statusOptions.map((status) {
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

          // Tarjetas móviles de pagos
          if (filtered.isEmpty)
            EkoCard(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
              child: Column(
                children: [
                  Icon(
                    Icons.receipt_long_outlined,
                    size: 36,
                    color: secondaryText,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'No se encontraron registros',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Ajusta los filtros o registra un pago nuevo.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            )
          else
            ...filtered.map((sale) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _SaleMobileCard(
                  sale: sale,
                  canAddPayment: widget.appState.hasPermission('Crear ventas'),
                  canVoid: widget.appState.hasPermission('Anular ventas'),
                  onViewDetail: () => SaleDetailSheet.show(context, sale),
                  onAddAbono: () =>
                      _openRegisterPayment(appointmentId: sale.appointmentId),
                  onToggleVoid: () => _toggleVoidStatus(sale),
                ),
              );
            }),
        ],
      ),
      floatingActionButton: widget.appState.hasPermission('Crear ventas')
          ? EkoPrimaryFloatingActionButton(
              label: 'Registrar pago',
              onPressed: () => _openRegisterPayment(),
            )
          : null,
    );
  }
}

class _SaleMobileCard extends StatelessWidget {
  const _SaleMobileCard({
    required this.sale,
    required this.canAddPayment,
    required this.canVoid,
    required this.onViewDetail,
    required this.onAddAbono,
    required this.onToggleVoid,
  });

  final EkoSaleModel sale;
  final bool canAddPayment;
  final bool canVoid;
  final VoidCallback onViewDetail;
  final VoidCallback onAddAbono;
  final VoidCallback onToggleVoid;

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
    final canAbonar =
        canAddPayment && sale.status != 'Anulada' && sale.balance > 0;

    return EkoCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              EkoAvatar(name: sale.clientName, size: 36),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      sale.clientName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${sale.serviceName} · ${sale.employeeName}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              SaleStatusBadge(status: sale.status),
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
                      'Fecha',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: secondaryText,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      formatEkoDate(sale.date),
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
                      'Método de pago',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: secondaryText,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: isDark
                            ? EkoColors.darkSurfaceSecondary
                            : EkoColors.surfaceInactive,
                        borderRadius: BorderRadius.circular(EkoRadius.pill),
                      ),
                      child: Text(
                        sale.latestPayMethod,
                        style: theme.textTheme.labelSmall?.copyWith(
                          fontSize: 11,
                          color: primaryText,
                          fontWeight: FontWeight.w500,
                        ),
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
                    'Total cita',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: secondaryText,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    formatCop(sale.totalAmount),
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: accentColor,
                    ),
                  ),
                ],
              ),
            ],
          ),
          if (sale.balance > 0 && sale.status != 'Anulada') ...[
            const SizedBox(height: 8),
            Text(
              'Abonado: ${formatCop(sale.paidAmount)} · Saldo: ${formatCop(sale.balance)}',
              style: theme.textTheme.bodySmall?.copyWith(
                color: EkoColors.warningFg,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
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
              if (canAbonar) ...[
                const SizedBox(width: 8),
                EkoGhostButton(
                  label: 'Abonar',
                  icon: Icons.add_card_outlined,
                  onPressed: onAddAbono,
                ),
              ],
              const Spacer(),
              if (canVoid)
                EkoStatusSwitch(
                  value: sale.status != 'Anulada',
                  entityLabel: 'venta',
                  onChanged: (_) => onToggleVoid(),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
