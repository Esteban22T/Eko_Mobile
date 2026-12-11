import '../../../core/utils/eko_labels.dart';

bool isEmployeeRole(String role) {
  return normalizeEkoRoleName(role) == 'empleado';
}

class EkoUserModel {
  const EkoUserModel({
    required this.id,
    required this.firstName,
    required this.secondName,
    required this.firstSurname,
    required this.secondSurname,
    required this.phone,
    required this.email,
    required this.role,
    required this.active,
    required this.password,
    required this.document,
    required this.position,
    required this.specialties,
    required this.createdAt,
    this.documentType = 'CC',
    this.permissions = const [],
    this.services = const [],
  });

  final String id;
  final String firstName;
  final String secondName;
  final String firstSurname;
  final String secondSurname;
  final String phone;
  final String email;
  final String role;
  final bool active;
  final String password;
  final String document;
  final String documentType;
  final String position;
  final List<String> specialties;
  final String createdAt;
  final List<String> permissions;
  final List<String> services;

  bool get isEmployee => isEmployeeRole(role);

  String get fullName => [
        firstName,
        secondName,
        firstSurname,
        secondSurname,
      ].where((part) => part.trim().isNotEmpty).join(' ');

  EkoUserModel copyWith({
    String? id,
    String? firstName,
    String? secondName,
    String? firstSurname,
    String? secondSurname,
    String? phone,
    String? email,
    String? role,
    bool? active,
    String? password,
    String? document,
    String? documentType,
    String? position,
    List<String>? specialties,
    String? createdAt,
    List<String>? permissions,
    List<String>? services,
  }) {
    return EkoUserModel(
      id: id ?? this.id,
      firstName: firstName ?? this.firstName,
      secondName: secondName ?? this.secondName,
      firstSurname: firstSurname ?? this.firstSurname,
      secondSurname: secondSurname ?? this.secondSurname,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      role: role ?? this.role,
      active: active ?? this.active,
      password: password ?? this.password,
      document: document ?? this.document,
      documentType: documentType ?? this.documentType,
      position: position ?? this.position,
      specialties: specialties ?? this.specialties,
      createdAt: createdAt ?? this.createdAt,
      permissions: permissions ?? this.permissions,
      services: services ?? this.services,
    );
  }
}

List<EkoUserModel> buildInitialMockUsers() {
  return [
    const EkoUserModel(
      id: 'U-001',
      firstName: 'Administrador',
      secondName: '',
      firstSurname: 'EKO+',
      secondSurname: '',
      phone: '3000000000',
      email: 'admin@ekoplus.co',
      role: 'Administrador',
      active: true,
      password: 'admin123',
      document: '',
      position: '',
      specialties: [],
      createdAt: '02/12/2026',
    ),
    const EkoUserModel(
      id: 'U-002',
      firstName: 'Valentina',
      secondName: '',
      firstSurname: 'Gómez',
      secondSurname: '',
      phone: '3001112233',
      email: 'empleado@ekoplus.co',
      role: 'Empleado',
      active: true,
      password: '123456',
      document: '',
      position: 'Manicurista',
      specialties: ['Manicure', 'Pedicure'],
      createdAt: '02/12/2026',
    ),
    const EkoUserModel(
      id: 'U-003',
      firstName: 'Mariana',
      secondName: '',
      firstSurname: 'Torres',
      secondSurname: '',
      phone: '3001113344',
      email: 'mariana@ekoplus.co',
      role: 'Empleado',
      active: true,
      password: '123456',
      document: '',
      position: 'Pedicurista',
      specialties: ['Pedicure', 'Uñas acrílicas'],
      createdAt: '02/12/2026',
    ),
  ];
}
