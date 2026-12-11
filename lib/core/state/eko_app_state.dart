import 'package:flutter/foundation.dart';

import '../network/api_client.dart';
import '../utils/eko_date_format.dart';
import '../../features/roles/data/roles_mock_data.dart';
import '../../features/sales/data/sales_mock_data.dart';
import '../../features/services/data/services_mock_data.dart';
import '../../features/users/data/users_mock_data.dart';

class EkoAppNotification {
  const EkoAppNotification({
    required this.id,
    required this.category,
    required this.title,
    required this.description,
    required this.createdAt,
    this.isRead = false,
    this.isBusinessNotification = false,
  });

  final String id;
  final String category;
  final String title;
  final String description;
  final DateTime createdAt;
  final bool isRead;
  final bool isBusinessNotification;

  EkoAppNotification copyWith({bool? isRead}) {
    return EkoAppNotification(
      id: id,
      category: category,
      title: title,
      description: description,
      createdAt: createdAt,
      isRead: isRead ?? this.isRead,
      isBusinessNotification: isBusinessNotification,
    );
  }
}

class EkoAppState extends ChangeNotifier {
  EkoAppState({
    ApiClient? apiClient,
    this.useMockData = true,
  }) : api = apiClient ?? ApiClient() {
    if (useMockData) {
      clients = buildInitialMockClients();
      users = buildInitialMockUsers();
      roles = buildInitialMockRoles();
      services = buildInitialMockServices();
      schedules = buildInitialMockSchedules();
      appointments = buildInitialMockAppointments();
      sales = buildInitialMockSales();
      paymentMethods = buildInitialPaymentMethods();
      specialties = buildInitialMockSpecialties();
      _syncAppointmentNotifications();
    }
    api.onUnauthorized = clearCurrentUser;
  }

  final ApiClient api;
  final bool useMockData;

  List<EkoClientModel> clients = [];
  List<EkoUserModel> users = [];
  List<EkoRoleModel> roles = [];
  List<EkoServiceModel> services = [];
  List<EkoEmployeeScheduleModel> schedules = [];
  List<EkoAppointmentModel> appointments = [];
  List<EkoSaleModel> sales = [];
  List<String> paymentMethods = [];
  List<EkoSpecialtyModel> specialties = [];
  List<Map<String, dynamic>> paymentMethodRecords = [];

  String? currentUserId;
  bool _apiSession = false;
  final Set<String> _sessionPermissions = {};
  List<Map<String, dynamic>> permissionRecords = [];
  bool isLoading = false;
  String? loadError;

  EkoUserModel? get signedInUser => currentUserId == null
      ? null
      : users.where((user) => user.id == currentUserId).firstOrNull;

  EkoUserModel get currentUser {
    final user = signedInUser;
    if (user == null) throw StateError('No hay un usuario autenticado.');
    return user;
  }

  String get currentUserName => signedInUser?.fullName ?? '';
  String get currentUserEmail => signedInUser?.email ?? '';
  String get currentUserRole => signedInUser?.role ?? '';
  String get currentUserPhone => signedInUser?.phone ?? '';
  String get currentUserDocument => signedInUser?.document ?? '';
  String get currentUserDocumentType => signedInUser?.documentType ?? 'CC';

  bool hasPermission(String permission) {
    final user = signedInUser;
    if (user == null || !user.active) return false;
    if (_apiSession) return _sessionPermissions.contains(permission);
    final role = roles
        .where((item) => item.name == user.role && item.active)
        .firstOrNull;
    return role?.permissions.contains(permission) ?? false;
  }

  void update() {
    _syncAppointmentNotifications();
    notifyListeners();
  }

  void recordSuccessfulAction(String message) {
    final normalized = message.toLowerCase();
    final isFailure = [
      'error',
      'no se pudo',
      'no tienes permiso',
      'no puedes',
      'no existe',
      'ya existe',
      'no hay',
      'inválid',
      'invalíd',
      'ingresa',
      'selecciona',
      'debe tener',
    ].any(normalized.contains);
    if (isFailure) return;

    final isSuccess = [
      'correctamente',
      ' guardado',
      ' guardada',
      ' registrado',
      ' registrada',
      ' creado',
      ' creada',
      ' actualizado',
      ' actualizada',
      ' eliminado',
      ' eliminada',
      ' activado',
      ' activada',
      ' inactivado',
      ' inactivada',
      ' anulada',
      ' restaurada',
      'contraseña restablecida',
      'estado de la cita actualizado',
    ].any(normalized.contains);
    if (!isSuccess) return;

    _syncAppointmentNotifications();
    final category = _notificationCategoryFor(message);
    if (category == 'activity') return;
    addNotification(
      category: category,
      title: _notificationTitleFor(category, normalized),
      description: message,
    );
  }

  void addNotification({
    required String category,
    required String title,
    required String description,
    DateTime? createdAt,
    String? referenceKey,
  }) {
    final id = referenceKey ??
        'action-${(createdAt ?? DateTime.now()).microsecondsSinceEpoch}-${notifications.length}';
    if (notifications.any((item) => item.id == id)) return;
    notifications.insert(
      0,
      EkoAppNotification(
        id: id,
        category: category,
        title: title,
        description: description,
        createdAt: createdAt ?? DateTime.now(),
        isBusinessNotification: referenceKey != null,
      ),
    );
    if (notifications.length > 50) {
      notifications.removeRange(50, notifications.length);
    }
    notifyListeners();
  }

  void dismissNotification(String id) {
    final notification =
        notifications.where((item) => item.id == id).firstOrNull;
    if (notification == null) return;
    if (notification.isBusinessNotification) {
      _dismissedBusinessNotificationKeys.add(id);
    }
    notifications.removeWhere((item) => item.id == id);
    notifyListeners();
  }

  void clearNotifications() {
    _dismissedBusinessNotificationKeys.addAll(
      notifications
          .where((item) => item.isBusinessNotification)
          .map((item) => item.id),
    );
    notifications.clear();
    notifyListeners();
  }

  void markNotificationsRead() {
    var changed = false;
    for (var index = 0; index < notifications.length; index++) {
      if (!notifications[index].isRead) {
        notifications[index] = notifications[index].copyWith(isRead: true);
        changed = true;
      }
    }

    if (changed) notifyListeners();
  }

  void syncBusinessNotifications() {
    _syncAppointmentNotifications();
    notifyListeners();
  }

  void _syncAppointmentNotifications() {
    final activeKeys = <String>{};
    final now = DateTime.now();
    for (final appointment in appointments) {
      if (appointment.status != 'Programada') continue;
      final date = parseEkoDate(appointment.date);
      if (date == null) continue;
      final appointmentDate = DateTime(date.year, date.month, date.day);
      final today = DateTime(now.year, now.month, now.day);
      if (appointmentDate.isBefore(today) ||
          appointmentDate.difference(today).inDays > 7) {
        continue;
      }

      final id = 'appointment-${appointment.id}-pending';
      activeKeys.add(id);
      if (_dismissedBusinessNotificationKeys.contains(id) ||
          notifications.any((item) => item.id == id)) {
        continue;
      }
      addNotification(
        category: 'appointment',
        title: 'Cita pendiente por confirmar',
        description:
            '${appointment.clientName} · ${formatEkoDate(appointment.date)} ${appointment.time}',
        createdAt: now,
        referenceKey: id,
      );
    }

    final staleKeys = notifications
        .where(
          (item) =>
              item.isBusinessNotification &&
              item.category == 'appointment' &&
              !activeKeys.contains(item.id),
        )
        .map((item) => item.id)
        .toList();
    notifications.removeWhere((item) => staleKeys.contains(item.id));
  }

  String _notificationCategoryFor(String message) {
    final normalized = message.toLowerCase();
    if (normalized.contains('cita')) return 'appointment';
    if (normalized.contains('pago') ||
        normalized.contains('abono') ||
        normalized.contains('venta')) {
      return 'payment';
    }
    if (normalized.contains('usuario') || normalized.contains('emplead')) {
      return 'user';
    }
    if (normalized.contains('rol')) return 'role';
    if (normalized.contains('servicio') ||
        normalized.contains('especialidad')) {
      return 'service';
    }
    if (normalized.contains('perfil') ||
        normalized.contains('contraseña') ||
        normalized.contains('cambios guardados')) {
      return 'profile';
    }
    return 'activity';
  }

  String _notificationTitleFor(String category, String message) =>
      switch (category) {
        'appointment' when message.contains('cancel') => 'Cita cancelada',
        'appointment' when message.contains('atendida') => 'Cita atendida',
        'appointment' when message.contains('cread') => 'Cita agendada',
        'appointment' => 'Cita actualizada',
        'payment' => 'Pago registrado',
        'user' => 'Usuarios actualizados',
        'role' => 'Roles y permisos actualizados',
        'service' => 'Catálogo actualizado',
        'profile' => 'Perfil actualizado',
        _ => 'Actividad del sistema',
      };

  List<EkoClientMockOption> get clientOptions => clients
      .where((client) => client.active)
      .map((client) => EkoClientMockOption(
            name: client.fullName,
            phone: client.phone,
          ))
      .toList();

  List<String> get employeeOptions => users
      .where((user) => user.active && user.isEmployee)
      .map((user) => user.fullName.trim())
      .where((name) => name.isNotEmpty)
      .toSet()
      .toList();

  List<EkoPayableAppointmentOption> get payableAppointmentOptions {
    return appointments
        .where((appointment) => appointment.status != 'Cancelada')
        .map((appointment) {
      final amount = appointment.services.fold<int>(0, (total, item) {
        final service = services
            .where((service) => service.name == item.serviceName)
            .firstOrNull;
        return total + (service?.price ?? 0);
      });
      return EkoPayableAppointmentOption(
        appointmentId: appointment.id,
        clientName: appointment.clientName,
        employeeName: appointment.employeeNames.join(', '),
        serviceName: appointment.serviceNames.join(', '),
        date: appointment.date,
        time: appointment.time,
        totalAmount: amount,
      );
    }).toList();
  }

  void setCurrentUser(EkoUserModel user) {
    final storedUser = users.where((item) => item.id == user.id).firstOrNull;
    if (storedUser == null || !storedUser.active) {
      throw StateError(
          'Solo puede iniciar sesión un usuario activo registrado.');
    }
    currentUserId = storedUser.id;
    _apiSession = false;
    notifyListeners();
  }

  Future<void> signIn(String email, String password) async {
    if (useMockData) {
      final normalizedEmail = email.trim().toLowerCase();
      final user = users
          .where((item) => item.email.trim().toLowerCase() == normalizedEmail)
          .firstOrNull;
      if (user == null || !user.active || user.password != password) {
        throw const ApiException(
          statusCode: 401,
          message:
              'No existe un usuario activo con ese correo o la contraseña es incorrecta.',
        );
      }
      setCurrentUser(user);
      return;
    }

    final response = await api.post('/api/auth/login', {
      'email': email.trim(),
      'password': password,
    });
    final token = response['token']?.toString();
    final usuario = response['usuario'];
    if (token == null || token.isEmpty || usuario is! Map<String, dynamic>) {
      throw const ApiException(
        statusCode: 0,
        message: 'El servidor no devolvió una sesión válida.',
      );
    }
    api.token = token;
    _applyAuthenticatedUser(usuario);
  }

  Future<void> refreshProfile() async {
    final response = await api.get('/api/auth/me');
    final usuario = response['usuario'];
    if (usuario is! Map<String, dynamic>) {
      throw const ApiException(
        statusCode: 0,
        message: 'El servidor devolvió un perfil inválido.',
      );
    }
    _applyAuthenticatedUser(usuario);
  }

  Future<void> updateProfile({
    required String firstName,
    required String secondName,
    required String firstSurname,
    required String secondSurname,
    required String email,
    required String phone,
    required String documentType,
    required String document,
  }) async {
    final response = await api.put('/api/auth/me', {
      'primerNombre': firstName,
      'segundoNombre': secondName,
      'primerApellido': firstSurname,
      'segundoApellido': secondSurname,
      'email': email,
      'telefono': phone,
      'tipoDocumento': documentType,
      'documento': document,
    });
    final usuario = response['usuario'];
    if (usuario is! Map<String, dynamic>) {
      throw const ApiException(
        statusCode: 0,
        message: 'El servidor no devolvió el perfil actualizado.',
      );
    }
    _applyAuthenticatedUser(usuario);
  }

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    await api.put('/api/auth/change-password', {
      'currentPassword': currentPassword,
      'newPassword': newPassword,
      'confirmPassword': newPassword,
    });
  }

  Future<Map<String, dynamic>> requestPasswordReset(String email) {
    return api.post('/api/auth/forgot-password', {
      'email': email.trim(),
    });
  }

  Future<void> resetPassword({
    required String email,
    required String token,
    required String newPassword,
    required String confirmPassword,
  }) async {
    await api.post('/api/auth/reset-password', {
      'email': email,
      'token': token,
      'newPassword': newPassword,
      'confirmPassword': confirmPassword,
    });
  }

  void _applyAuthenticatedUser(Map<String, dynamic> data) {
    final rolesData = data['roles'];
    final userRoles = rolesData is List
        ? rolesData
            .whereType<Map<String, dynamic>>()
            .map((role) => role['nombre']?.toString() ?? '')
            .where((name) => name.isNotEmpty)
            .toList()
        : <String>[];
    final specialtiesData = data['especialidades'];
    final specialties = specialtiesData is List
        ? specialtiesData
            .whereType<Map<String, dynamic>>()
            .map((item) => item['nombre']?.toString() ?? '')
            .where((name) => name.isNotEmpty)
            .toList()
        : <String>[];
    final permissionsData = data['permisos'];
    _sessionPermissions
      ..clear()
      ..addAll(permissionsData is List
          ? permissionsData.map((item) => item.toString())
          : const <String>[]);
    final registrationDate = formatEkoDate(data['fechaRegistro'], fallback: '');
    final user = EkoUserModel(
      id: data['id']?.toString() ?? '',
      firstName: data['primerNombre']?.toString() ?? '',
      secondName: data['segundoNombre']?.toString() ?? '',
      firstSurname: data['primerApellido']?.toString() ?? '',
      secondSurname: data['segundoApellido']?.toString() ?? '',
      phone: data['telefono']?.toString() ?? '',
      email: data['email']?.toString() ?? '',
      role: userRoles.isEmpty ? '' : userRoles.first,
      active: data['activo'] == true,
      password: '',
      document: data['documento']?.toString() ?? '',
      documentType: data['tipoDocumento']?.toString() ?? 'CC',
      position: data['cargo']?.toString() ?? '',
      specialties: specialties,
      createdAt: registrationDate,
      permissions: _sessionPermissions.toList(),
    );
    currentUserId = user.id;
    users = [
      user,
      ...users.where((existing) => existing.id != user.id),
    ];
    if (data['historialAcceso'] is List) {
      accessHistory = (data['historialAcceso'] as List)
          .whereType<Map<String, dynamic>>()
          .toList();
    }
    _apiSession = true;
    notifyListeners();
  }

  List<Map<String, dynamic>> accessHistory = [];
  final List<EkoAppNotification> notifications = [];
  final Set<String> _dismissedBusinessNotificationKeys = {};

  int get unreadNotificationCount =>
      notifications.where((notification) => !notification.isRead).length;

  void clearCurrentUser() {
    currentUserId = null;
    _apiSession = false;
    _sessionPermissions.clear();
    api.token = null;
    notifyListeners();
  }

  void updateCurrentUser({
    required String firstName,
    required String secondName,
    required String firstSurname,
    required String secondSurname,
    required String email,
    required String phone,
    required String documentType,
    required String document,
    required String password,
  }) {
    final id = currentUserId;
    if (id == null) throw StateError('No hay un usuario autenticado.');
    if (users.any(
      (user) =>
          user.id != id && user.email.toLowerCase() == email.toLowerCase(),
    )) {
      throw ArgumentError.value(
          email, 'email', 'El correo ya está registrado.');
    }
    users = users.map((user) {
      if (user.id != id) return user;
      return user.copyWith(
        firstName: firstName,
        secondName: secondName,
        firstSurname: firstSurname,
        secondSurname: secondSurname,
        email: email,
        phone: phone,
        documentType: documentType,
        document: document,
        password: password,
      );
    }).toList();
    notifyListeners();
  }
}
