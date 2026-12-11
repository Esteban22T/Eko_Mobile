import 'package:flutter/material.dart';
import '../../../core/utils/eko_date_format.dart';

/// Días de la semana usados en turnos y agenda semanal.
const List<String> kWeekDayNames = [
  'Lunes',
  'Martes',
  'Miércoles',
  'Jueves',
  'Viernes',
  'Sábado',
  'Domingo',
];

const List<String> kWeekDayShortNames = [
  'Lun',
  'Mar',
  'Mié',
  'Jue',
  'Vie',
  'Sáb',
  'Dom',
];

/// Formatea un precio numérico entero a moneda COP (ej. 35000 -> $35.000).
String formatCop(int amount) {
  final raw = amount.abs().toString();
  final buffer = StringBuffer();
  for (var i = 0; i < raw.length; i++) {
    final fromEnd = raw.length - i;
    buffer.write(raw[i]);
    if (fromEnd > 1 && fromEnd % 3 == 1) {
      buffer.write('.');
    }
  }
  final prefix = amount < 0 ? '-\$' : '\$';
  return '$prefix$buffer';
}

/// Formatea una fecha a YYYY-MM-DD.
String formatIsoDate(DateTime date) {
  final y = date.year.toString().padLeft(4, '0');
  final m = date.month.toString().padLeft(2, '0');
  final d = date.day.toString().padLeft(2, '0');
  return '$y-$m-$d';
}

/// Formatea YYYY-MM-DD a dd/mm/aaaa para mostrar en pickers móviles.
String formatDisplayDate(String isoDate) {
  return formatEkoDate(isoDate);
}

/// Formatea un rango de semana en español (ej. "30 de nov – 6 de dic de 2026").
String formatWeekRange(DateTime monday) {
  const months = [
    'ene',
    'feb',
    'mar',
    'abr',
    'may',
    'jun',
    'jul',
    'ago',
    'sep',
    'oct',
    'nov',
    'dic',
  ];
  final sunday = monday.add(const Duration(days: 6));
  final startLabel = '${monday.day} de ${months[monday.month - 1]}';
  final endLabel =
      '${sunday.day} de ${months[sunday.month - 1]} de ${sunday.year}';
  return '$startLabel – $endLabel';
}

/// Formatea una fecha ISO (YYYY-MM-DD) a texto largo legible en español.
String formatLongSpanishDate(String isoDate) {
  const weekdays = [
    'lunes',
    'martes',
    'miércoles',
    'jueves',
    'viernes',
    'sábado',
    'domingo',
  ];
  const months = [
    'enero',
    'febrero',
    'marzo',
    'abril',
    'mayo',
    'junio',
    'julio',
    'agosto',
    'septiembre',
    'octubre',
    'noviembre',
    'diciembre',
  ];
  final parsed = parseEkoDate(isoDate);
  if (parsed == null) return 'Fecha no disponible';
  final weekday = weekdays[parsed.weekday - 1];
  final month = months[parsed.month - 1];
  return '$weekday, ${parsed.day} de $month';
}

/// Obtiene las iniciales de un nombre (máximo 2 caracteres en mayúscula).
String buildInitials(String name) {
  final parts =
      name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
  if (parts.isEmpty) return 'EK';
  return parts.map((p) => p[0]).take(2).join().toUpperCase();
}

/// Modelo de especialidad reutilizable para servicios y empleados.
class EkoSpecialtyModel {
  const EkoSpecialtyModel({
    required this.id,
    required this.name,
    required this.active,
  });

  final String id;
  final String name;
  final bool active;

  EkoSpecialtyModel copyWith({
    String? id,
    String? name,
    bool? active,
  }) {
    return EkoSpecialtyModel(
      id: id ?? this.id,
      name: name ?? this.name,
      active: active ?? this.active,
    );
  }
}

/// Modelo de servicio del catálogo.
class EkoServiceModel {
  const EkoServiceModel({
    required this.id,
    required this.initials,
    required this.name,
    required this.description,
    required this.durationMinutes,
    required this.price,
    required this.specialty,
    required this.active,
    this.updatedAt,
  });

  final String id;
  final String initials;
  final String name;
  final String description;
  final int durationMinutes;
  final int price;
  final String specialty;
  final bool active;
  final String? updatedAt;

  EkoServiceModel copyWith({
    String? id,
    String? initials,
    String? name,
    String? description,
    int? durationMinutes,
    int? price,
    String? specialty,
    bool? active,
    String? updatedAt,
  }) {
    return EkoServiceModel(
      id: id ?? this.id,
      initials: initials ?? this.initials,
      name: name ?? this.name,
      description: description ?? this.description,
      durationMinutes: durationMinutes ?? this.durationMinutes,
      price: price ?? this.price,
      specialty: specialty ?? this.specialty,
      active: active ?? this.active,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

/// Turno de un día específico (dayOfWeek: 1 = Lunes .. 7 = Domingo).
class EkoDayShift {
  const EkoDayShift({
    required this.dayOfWeek,
    required this.enabled,
    required this.startTime,
    required this.endTime,
    this.active = true,
  });

  final int dayOfWeek;
  final bool enabled;
  final String startTime;
  final String endTime;
  final bool active;

  EkoDayShift copyWith({
    int? dayOfWeek,
    bool? enabled,
    String? startTime,
    String? endTime,
    bool? active,
  }) {
    return EkoDayShift(
      dayOfWeek: dayOfWeek ?? this.dayOfWeek,
      enabled: enabled ?? this.enabled,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      active: active ?? this.active,
    );
  }
}

/// Horario semanal asignado a un empleado.
class EkoEmployeeScheduleModel {
  const EkoEmployeeScheduleModel({
    required this.id,
    required this.employeeName,
    required this.active,
    required this.shifts,
  });

  final String id;
  final String employeeName;
  final bool active;
  final Map<int, EkoDayShift> shifts;

  String get firstName => employeeName.trim().split(RegExp(r'\s+')).first;

  EkoEmployeeScheduleModel copyWith({
    String? id,
    String? employeeName,
    bool? active,
    Map<int, EkoDayShift>? shifts,
  }) {
    return EkoEmployeeScheduleModel(
      id: id ?? this.id,
      employeeName: employeeName ?? this.employeeName,
      active: active ?? this.active,
      shifts: shifts ?? this.shifts,
    );
  }
}

/// Asignación secuencial de un servicio dentro de una cita.
class EkoAppointmentServiceItem {
  const EkoAppointmentServiceItem({
    required this.serviceName,
    required this.employeeName,
    required this.startTime,
    required this.endTime,
    this.employeeId = '',
  });

  final String serviceName;
  final String employeeName;
  final String startTime;
  final String endTime;
  final String employeeId;
}

/// Modelo de cita para Gestión de Citas y consulta de Agenda semanal.
class EkoAppointmentModel {
  const EkoAppointmentModel({
    required this.id,
    required this.clientName,
    required this.clientPhone,
    required this.services,
    required this.date,
    required this.time,
    required this.status,
    required this.paymentStatus,
    this.paidAmount = 0,
    this.notes = '',
  });

  final String id;
  final String clientName;
  final String clientPhone;
  final List<EkoAppointmentServiceItem> services;
  final String date;
  final String time;
  final String status; // Programada, Confirmada, Atendida, Cancelada
  final String paymentStatus; // Pagada, Abono, Sin pago
  final int paidAmount;
  final String notes;

  List<String> get serviceNames => services.map((s) => s.serviceName).toList();
  List<String> get employeeNames =>
      services.map((s) => s.employeeName).toSet().toList();

  EkoAppointmentModel copyWith({
    String? id,
    String? clientName,
    String? clientPhone,
    List<EkoAppointmentServiceItem>? services,
    String? date,
    String? time,
    String? status,
    String? paymentStatus,
    int? paidAmount,
    String? notes,
  }) {
    return EkoAppointmentModel(
      id: id ?? this.id,
      clientName: clientName ?? this.clientName,
      clientPhone: clientPhone ?? this.clientPhone,
      services: services ?? this.services,
      date: date ?? this.date,
      time: time ?? this.time,
      status: status ?? this.status,
      paymentStatus: paymentStatus ?? this.paymentStatus,
      paidAmount: paidAmount ?? this.paidAmount,
      notes: notes ?? this.notes,
    );
  }
}

/// Cliente simple de ejemplo para el selector del formulario de cita.
class EkoClientMockOption {
  const EkoClientMockOption({
    required this.name,
    required this.phone,
  });

  final String name;
  final String phone;
}

/// Datos iniciales de especialidades.
List<EkoSpecialtyModel> buildInitialMockSpecialties() {
  return const [
    EkoSpecialtyModel(id: 'ESP-1', name: 'Manicure', active: true),
    EkoSpecialtyModel(id: 'ESP-2', name: 'Pedicure', active: true),
    EkoSpecialtyModel(id: 'ESP-3', name: 'Uñas acrílicas', active: true),
    EkoSpecialtyModel(id: 'ESP-4', name: 'Pestañas', active: true),
    EkoSpecialtyModel(id: 'ESP-5', name: 'Peinados', active: false),
  ];
}

/// Datos iniciales del Catálogo de Servicios (fieles a la captura).
List<EkoServiceModel> buildInitialMockServices() {
  return const [
    EkoServiceModel(
      id: 'S-001',
      initials: 'MT',
      name: 'Manicure tradicional',
      description: 'Limado, cutícula y esmaltado tradicional.',
      durationMinutes: 45,
      price: 35000,
      specialty: 'Manicure',
      active: true,
      updatedAt: null,
    ),
    EkoServiceModel(
      id: 'S-002',
      initials: 'ME',
      name: 'Manicure en gel',
      description: 'Esmaltado semipermanente con acabado brillante.',
      durationMinutes: 60,
      price: 55000,
      specialty: 'Manicure',
      active: true,
      updatedAt: null,
    ),
    EkoServiceModel(
      id: 'S-003',
      initials: 'PS',
      name: 'Pedicure spa',
      description: 'Exfoliación, hidratación y esmaltado.',
      durationMinutes: 75,
      price: 60000,
      specialty: 'Pedicure',
      active: true,
      updatedAt: null,
    ),
    EkoServiceModel(
      id: 'S-004',
      initials: 'UA',
      name: 'Uñas acrílicas',
      description: 'Extensión y decoración en acrílico.',
      durationMinutes: 120,
      price: 90000,
      specialty: 'Uñas acrílicas',
      active: true,
      updatedAt: null,
    ),
    EkoServiceModel(
      id: 'S-005',
      initials: 'RD',
      name: 'Retiro de acrílico',
      description: 'Retiro seguro de acrílico o gel.',
      durationMinutes: 30,
      price: 25000,
      specialty: 'Uñas acrílicas',
      active: false,
      updatedAt: null,
    ),
  ];
}

Map<int, EkoDayShift> _buildStandardMonToSatShifts() {
  return {
    1: const EkoDayShift(
      dayOfWeek: 1,
      enabled: true,
      startTime: '08:00',
      endTime: '18:00',
    ),
    2: const EkoDayShift(
      dayOfWeek: 2,
      enabled: true,
      startTime: '08:00',
      endTime: '18:00',
    ),
    3: const EkoDayShift(
      dayOfWeek: 3,
      enabled: true,
      startTime: '08:00',
      endTime: '18:00',
    ),
    4: const EkoDayShift(
      dayOfWeek: 4,
      enabled: true,
      startTime: '08:00',
      endTime: '18:00',
    ),
    5: const EkoDayShift(
      dayOfWeek: 5,
      enabled: true,
      startTime: '08:00',
      endTime: '18:00',
    ),
    6: const EkoDayShift(
      dayOfWeek: 6,
      enabled: true,
      startTime: '08:00',
      endTime: '15:00',
    ),
    7: const EkoDayShift(
      dayOfWeek: 7,
      enabled: false,
      startTime: '08:00',
      endTime: '17:00',
    ),
  };
}

/// Datos iniciales de Horarios de Empleados (fieles a la captura).
List<EkoEmployeeScheduleModel> buildInitialMockSchedules() {
  return [
    EkoEmployeeScheduleModel(
      id: 'H-001',
      employeeName: 'Valentina Rojas',
      active: true,
      shifts: _buildStandardMonToSatShifts(),
    ),
    EkoEmployeeScheduleModel(
      id: 'H-002',
      employeeName: 'Mariana Torres',
      active: true,
      shifts: _buildStandardMonToSatShifts(),
    ),
  ];
}

/// Citas iniciales de ejemplo (7 citas: 2 Programada, 1 Confirmada, 3 Atendida, 1 Cancelada).
List<EkoAppointmentModel> buildInitialMockAppointments() {
  return const [
    EkoAppointmentModel(
      id: 'C-001',
      clientName: 'Laura Gómez',
      clientPhone: '3151234567',
      services: [
        EkoAppointmentServiceItem(
          serviceName: 'Manicure tradicional',
          employeeName: 'Valentina Rojas',
          startTime: '10:00',
          endTime: '10:45',
        ),
      ],
      date: '2026-11-27',
      time: '10:00',
      status: 'Atendida',
      paymentStatus: 'Pagada',
      paidAmount: 35000,
      notes: 'Esmaltado tono rosa pastel y refuerzo de cutícula.',
    ),
    EkoAppointmentModel(
      id: 'C-002',
      clientName: 'Camila Restrepo',
      clientPhone: '3169876543',
      services: [
        EkoAppointmentServiceItem(
          serviceName: 'Pedicure spa',
          employeeName: 'Mariana Torres',
          startTime: '14:00',
          endTime: '15:15',
        ),
      ],
      date: '2026-11-28',
      time: '14:00',
      status: 'Atendida',
      paymentStatus: 'Pagada',
      paidAmount: 60000,
      notes: 'Exfoliación cítrica e hidratación profunda.',
    ),
    EkoAppointmentModel(
      id: 'C-003',
      clientName: 'Daniela Ruiz',
      clientPhone: '3002223344',
      services: [
        EkoAppointmentServiceItem(
          serviceName: 'Manicure en gel',
          employeeName: 'Valentina Rojas',
          startTime: '09:00',
          endTime: '10:00',
        ),
      ],
      date: '2026-12-01',
      time: '09:00',
      status: 'Atendida',
      paymentStatus: 'Abono',
      paidAmount: 30000,
      notes: 'Cliente abonó \$30.000 al finalizar la sesión.',
    ),
    EkoAppointmentModel(
      id: 'C-004',
      clientName: 'Sofía Hernández',
      clientPhone: '3014445566',
      services: [
        EkoAppointmentServiceItem(
          serviceName: 'Uñas acrílicas',
          employeeName: 'Mariana Torres',
          startTime: '11:00',
          endTime: '13:00',
        ),
      ],
      date: '2026-12-02',
      time: '11:00',
      status: 'Confirmada',
      paymentStatus: 'Abono',
      paidAmount: 45000,
      notes: 'Diseño almendrado natural con brillo sutil.',
    ),
    EkoAppointmentModel(
      id: 'C-005',
      clientName: 'Isabela Muñoz',
      clientPhone: '3125556677',
      services: [
        EkoAppointmentServiceItem(
          serviceName: 'Manicure tradicional',
          employeeName: 'Valentina Rojas',
          startTime: '11:00',
          endTime: '11:45',
        ),
        EkoAppointmentServiceItem(
          serviceName: 'Pedicure spa',
          employeeName: 'Mariana Torres',
          startTime: '11:45',
          endTime: '13:00',
        ),
      ],
      date: '2026-12-03',
      time: '11:00',
      status: 'Programada',
      paymentStatus: 'Sin pago',
      paidAmount: 0,
      notes: 'Atención secuencial solicitada por la clienta.',
    ),
    EkoAppointmentModel(
      id: 'C-006',
      clientName: 'Natalia Castro',
      clientPhone: '3187778899',
      services: [
        EkoAppointmentServiceItem(
          serviceName: 'Manicure en gel',
          employeeName: 'Valentina Rojas',
          startTime: '15:00',
          endTime: '16:00',
        ),
      ],
      date: '2026-12-04',
      time: '15:00',
      status: 'Programada',
      paymentStatus: 'Sin pago',
      paidAmount: 0,
      notes: 'Confirmar tono al llegar al establecimiento.',
    ),
    EkoAppointmentModel(
      id: 'C-007',
      clientName: 'Paula Jiménez',
      clientPhone: '3103334455',
      services: [
        EkoAppointmentServiceItem(
          serviceName: 'Pedicure spa',
          employeeName: 'Mariana Torres',
          startTime: '09:30',
          endTime: '10:45',
        ),
      ],
      date: '2026-11-30',
      time: '09:30',
      status: 'Cancelada',
      paymentStatus: 'Sin pago',
      paidAmount: 0,
      notes: 'Reprogramará cita para la próxima semana.',
    ),
  ];
}

/// Suma minutos a una hora HH:mm y devuelve HH:mm.
String addMinutesToTime(String hhmm, int minutesToAdd) {
  final parts = hhmm.split(':');
  if (parts.length != 2) return hhmm;
  final h = int.tryParse(parts[0]) ?? 0;
  final m = int.tryParse(parts[1]) ?? 0;
  final total = (h * 60 + m + minutesToAdd).clamp(0, 23 * 60 + 59);
  final outH = (total ~/ 60).toString().padLeft(2, '0');
  final outM = (total % 60).toString().padLeft(2, '0');
  return '$outH:$outM';
}

/// Convierte TimeOfDay a HH:mm.
String formatTimeOfDay24(TimeOfDay time) {
  final h = time.hour.toString().padLeft(2, '0');
  final m = time.minute.toString().padLeft(2, '0');
  return '$h:$m';
}

/// Parsea HH:mm a TimeOfDay.
TimeOfDay parseTimeOfDay24(String hhmm,
    {TimeOfDay fallback = const TimeOfDay(hour: 9, minute: 0)}) {
  final parts = hhmm.split(':');
  if (parts.length != 2) return fallback;
  final h = int.tryParse(parts[0]);
  final m = int.tryParse(parts[1]);
  if (h == null || m == null) return fallback;
  return TimeOfDay(hour: h.clamp(0, 23), minute: m.clamp(0, 59));
}
