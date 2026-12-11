export '../../services/data/services_mock_data.dart'
    show formatCop, formatDisplayDate, formatIsoDate;

/// Historial simple de una cita para mostrar en el detalle del cliente.
class EkoClientAppointmentHistory {
  const EkoClientAppointmentHistory({
    required this.dateTimeLabel,
    required this.servicesLabel,
    required this.status,
    this.notes = '',
  });

  final String dateTimeLabel;
  final String servicesLabel;
  final String status;
  final String notes;
}

/// Modelo de presentación reutilizable para un cliente.
class EkoClientModel {
  const EkoClientModel({
    required this.id,
    required this.firstName,
    required this.secondName,
    required this.firstSurname,
    required this.secondSurname,
    required this.phone,
    required this.email,
    required this.document,
    required this.notes,
    required this.visits,
    required this.active,
    required this.createdAt,
    this.history = const [],
    this.documentType = 'CC',
  });

  final String id;
  final String firstName;
  final String secondName;
  final String firstSurname;
  final String secondSurname;
  final String phone;
  final String email;
  final String document;
  final String documentType;
  final String notes;
  final int visits;
  final bool active;
  final String createdAt;
  final List<EkoClientAppointmentHistory> history;

  String get fullName => [
        firstName,
        secondName,
        firstSurname,
        secondSurname,
      ].where((part) => part.trim().isNotEmpty).join(' ');

  EkoClientModel copyWith({
    String? id,
    String? firstName,
    String? secondName,
    String? firstSurname,
    String? secondSurname,
    String? phone,
    String? email,
    String? document,
    String? documentType,
    String? notes,
    int? visits,
    bool? active,
    String? createdAt,
    List<EkoClientAppointmentHistory>? history,
  }) {
    return EkoClientModel(
      id: id ?? this.id,
      firstName: firstName ?? this.firstName,
      secondName: secondName ?? this.secondName,
      firstSurname: firstSurname ?? this.firstSurname,
      secondSurname: secondSurname ?? this.secondSurname,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      document: document ?? this.document,
      documentType: documentType ?? this.documentType,
      notes: notes ?? this.notes,
      visits: visits ?? this.visits,
      active: active ?? this.active,
      createdAt: createdAt ?? this.createdAt,
      history: history ?? this.history,
    );
  }
}

/// Registro individual de un abono o pago dentro de una venta/cita.
class EkoPaymentEntry {
  const EkoPaymentEntry({
    required this.dateLabel,
    required this.payMethod,
    required this.amount,
  });

  final String dateLabel;
  final String payMethod;
  final int amount;
}

/// Registro de pago / venta asociada a una cita.
class EkoSaleModel {
  const EkoSaleModel({
    required this.id,
    required this.appointmentId,
    required this.clientName,
    required this.serviceName,
    required this.employeeName,
    required this.date,
    required this.time,
    required this.totalAmount,
    required this.payMethod,
    required this.status, // Pagada, Abono, Pendiente, Anulada
    required this.payments,
  });

  final String id;
  final String appointmentId;
  final String clientName;
  final String serviceName;
  final String employeeName;
  final String date;
  final String time;
  final int totalAmount;
  final String payMethod;
  final String status;
  final List<EkoPaymentEntry> payments;

  int get paidAmount => payments.fold(0, (sum, entry) => sum + entry.amount);

  int get balance => (totalAmount - paidAmount).clamp(0, totalAmount);

  String get latestPayMethod =>
      payments.isNotEmpty ? payments.last.payMethod : payMethod;

  EkoSaleModel copyWith({
    String? id,
    String? appointmentId,
    String? clientName,
    String? serviceName,
    String? employeeName,
    String? date,
    String? time,
    int? totalAmount,
    String? payMethod,
    String? status,
    List<EkoPaymentEntry>? payments,
  }) {
    return EkoSaleModel(
      id: id ?? this.id,
      appointmentId: appointmentId ?? this.appointmentId,
      clientName: clientName ?? this.clientName,
      serviceName: serviceName ?? this.serviceName,
      employeeName: employeeName ?? this.employeeName,
      date: date ?? this.date,
      time: time ?? this.time,
      totalAmount: totalAmount ?? this.totalAmount,
      payMethod: payMethod ?? this.payMethod,
      status: status ?? this.status,
      payments: payments ?? this.payments,
    );
  }
}

/// Cita disponible para registrar pagos o nuevos abonos en el formulario.
class EkoPayableAppointmentOption {
  const EkoPayableAppointmentOption({
    required this.appointmentId,
    required this.clientName,
    required this.employeeName,
    required this.serviceName,
    required this.date,
    required this.time,
    required this.totalAmount,
  });

  final String appointmentId;
  final String clientName;
  final String employeeName;
  final String serviceName;
  final String date;
  final String time;
  final int totalAmount;
}

/// Clientes iniciales fieles a la captura (4 total, 4 activos, 3 visitas, 0 VIP).
List<EkoClientModel> buildInitialMockClients() {
  return const [
    EkoClientModel(
      id: 'CL-001',
      firstName: 'Laura',
      secondName: '',
      firstSurname: 'Gómez',
      secondSurname: '',
      phone: '3151234567',
      email: 'laura.gomez@example.com',
      document: '1020304050',
      notes: 'Prefiere esmaltado en tonos pastel.',
      visits: 1,
      active: true,
      createdAt: '02/12/2026',
      history: [
        EkoClientAppointmentHistory(
          dateTimeLabel: '27/11/2026 · 10:00',
          servicesLabel: 'Manicure tradicional',
          status: 'Atendida',
          notes: 'Esmaltado tono rosa pastel',
        ),
      ],
    ),
    EkoClientModel(
      id: 'CL-002',
      firstName: 'Camila',
      secondName: '',
      firstSurname: 'Restrepo',
      secondSurname: '',
      phone: '3169876543',
      email: 'camila.restrepo@example.com',
      document: '1030405060',
      notes: 'Exfoliación cítrica recomendada.',
      visits: 1,
      active: true,
      createdAt: '02/12/2026',
      history: [
        EkoClientAppointmentHistory(
          dateTimeLabel: '28/11/2026 · 14:00',
          servicesLabel: 'Pedicure spa',
          status: 'Atendida',
          notes: 'Hidratación profunda',
        ),
      ],
    ),
    EkoClientModel(
      id: 'CL-003',
      firstName: 'Daniela',
      secondName: '',
      firstSurname: 'Ruiz',
      secondSurname: '',
      phone: '3002223344',
      email: 'daniela.ruiz@example.com',
      document: '1040506070',
      notes: 'Agenda citas en horario de la mañana.',
      visits: 1,
      active: true,
      createdAt: '02/12/2026',
      history: [
        EkoClientAppointmentHistory(
          dateTimeLabel: '01/12/2026 · 09:00',
          servicesLabel: 'Manicure en gel',
          status: 'Atendida',
          notes: 'Abono inicial registrado',
        ),
      ],
    ),
    EkoClientModel(
      id: 'CL-004',
      firstName: 'Sofía',
      secondName: '',
      firstSurname: 'Hernández',
      secondSurname: '',
      phone: '3175556677',
      email: 'sofia.hernandez@example.com',
      document: '1050607080',
      notes: '',
      visits: 0,
      active: true,
      createdAt: '02/12/2026',
      history: [
        EkoClientAppointmentHistory(
          dateTimeLabel: '02/12/2026 · 11:00',
          servicesLabel: 'Uñas acrílicas',
          status: 'Confirmada',
        ),
      ],
    ),
  ];
}

/// Métodos de pago iniciales fieles a la captura.
List<String> buildInitialPaymentMethods() {
  return ['Efectivo', 'Tarjeta', 'Transferencia'];
}

/// Registros iniciales de Pagos de Citas fieles a la captura
/// ($120.000 ingresos recibidos, $30.000 saldo por cobrar, 2 pagadas, 0 anuladas).
List<EkoSaleModel> buildInitialMockSales() {
  return const [
    EkoSaleModel(
      id: 'V-001',
      appointmentId: 'C-001',
      clientName: 'Laura Gómez',
      serviceName: 'Manicure tradicional',
      employeeName: 'Valentina Rojas',
      date: '2026-11-27',
      time: '10:00',
      totalAmount: 35000,
      payMethod: 'Efectivo',
      status: 'Pagada',
      payments: [
        EkoPaymentEntry(
          dateLabel: '27/11/2026',
          payMethod: 'Efectivo',
          amount: 35000,
        ),
      ],
    ),
    EkoSaleModel(
      id: 'V-002',
      appointmentId: 'C-002',
      clientName: 'Camila Restrepo',
      serviceName: 'Pedicure spa',
      employeeName: 'Mariana Torres',
      date: '2026-11-28',
      time: '14:00',
      totalAmount: 60000,
      payMethod: 'Tarjeta',
      status: 'Pagada',
      payments: [
        EkoPaymentEntry(
          dateLabel: '28/11/2026',
          payMethod: 'Tarjeta',
          amount: 60000,
        ),
      ],
    ),
    EkoSaleModel(
      id: 'V-003',
      appointmentId: 'C-003',
      clientName: 'Daniela Ruiz',
      serviceName: 'Manicure en gel',
      employeeName: 'Valentina Rojas',
      date: '2026-12-01',
      time: '09:00',
      totalAmount: 55000,
      payMethod: 'Efectivo',
      status: 'Abono',
      payments: [
        EkoPaymentEntry(
          dateLabel: '01/12/2026',
          payMethod: 'Efectivo',
          amount: 25000,
        ),
      ],
    ),
  ];
}
