import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:eko_mobile/core/state/eko_app_state.dart';
import 'package:eko_mobile/core/widgets/eko_widgets.dart';
import 'package:eko_mobile/features/auth/presentation/screens/login_screen.dart';
import 'package:eko_mobile/features/roles/data/roles_mock_data.dart';
import 'package:eko_mobile/features/roles/presentation/screens/roles_screen.dart';
import 'package:eko_mobile/features/sales/clients_screen.dart';
import 'package:eko_mobile/features/sales/sales_screen.dart';
import 'package:eko_mobile/features/sales/widgets/client_form_sheet.dart';
import 'package:eko_mobile/features/services/appointments_screen.dart';
import 'package:eko_mobile/features/services/data/services_mock_data.dart';
import 'package:eko_mobile/features/services/schedules_screen.dart';
import 'package:eko_mobile/features/services/services_catalog_screen.dart';
import 'package:eko_mobile/features/services/widgets/appointment_form_sheet.dart';
import 'package:eko_mobile/features/users/presentation/screens/access_management_screen.dart';
import 'package:eko_mobile/features/users/presentation/screens/users_screen.dart';
import 'package:eko_mobile/features/users/data/users_mock_data.dart';
import 'package:eko_mobile/features/users/presentation/widgets/user_form_sheet.dart';
import 'package:eko_mobile/main.dart';

Future<void> _openUsersDestination(
  WidgetTester tester,
  String destination,
) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(const EkoMobileApp(useMockData: true));
  await tester.enterText(find.byType(TextField).at(0), 'admin@ekoplus.co');
  await tester.enterText(find.byType(TextField).at(1), 'admin123');
  await tester.tap(find.text('Iniciar sesión').last);
  await tester.pumpAndSettle();

  await tester.tap(find.byTooltip('Abrir menú'));
  await tester.pumpAndSettle();
  await tester.tap(find.text(destination).last);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('el formulario conserva los datos y muestra errores del servidor',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ClientFormSheet(
            onSubmit: (_) async => {
              'phone': 'Este número ya está asociado a otro cliente.',
            },
          ),
        ),
      ),
    );

    await tester.enterText(
      find.byWidgetPredicate(
        (widget) =>
            widget is TextField && widget.decoration?.hintText == 'Ej. María',
      ),
      'Laura',
    );
    await tester.enterText(
      find.byWidgetPredicate(
        (widget) =>
            widget is TextField && widget.decoration?.hintText == 'Ej. López',
      ),
      'Gómez',
    );
    await tester.enterText(
      find.byWidgetPredicate(
        (widget) =>
            widget is TextField && widget.decoration?.hintText == '3000000000',
      ),
      '3001234567',
    );
    await tester.ensureVisible(find.text('Crear'));
    await tester.tap(find.text('Crear'));
    await tester.pumpAndSettle();

    expect(find.text('Este número ya está asociado a otro cliente.'),
        findsOneWidget);
    expect(find.text('Laura'), findsOneWidget);
    expect(find.text('Gómez'), findsOneWidget);
    expect(find.text('Nuevo Cliente'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('el rol Empleada se reconoce como empleado para los selectores', () {
    final appState = EkoAppState(useMockData: true);
    addTearDown(appState.dispose);
    final employee = appState.users.last.copyWith(role: 'Empleada');
    appState.users = [appState.users.first, employee];

    expect(isEmployeeRole('Empleada'), isTrue);
    expect(appState.employeeOptions, contains(employee.fullName));
  });

  testWidgets('se puede asignar el primer horario a una Empleada', (
    WidgetTester tester,
  ) async {
    final appState = EkoAppState(useMockData: true);
    addTearDown(appState.dispose);
    final administrator = appState.users.first;
    final employee = appState.users.last.copyWith(
      firstName: 'Ana',
      firstSurname: 'López',
      role: 'Empleada',
    );
    appState.users = [administrator, employee];
    appState.schedules = [];
    appState.setCurrentUser(administrator);

    await tester.pumpWidget(
      MaterialApp(home: SchedulesScreen(appState: appState)),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Asignar Horario'));
    await tester.pumpAndSettle();

    expect(find.text('Ana López'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('el formulario nuevo selecciona por defecto el rol Empleada', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: UserFormSheet(
            roleOptions: ['Administrador', 'Empleada'],
            specialtyOptions: ['Manicure'],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Cargo', findRichText: true), findsOneWidget);
    expect(find.text('Servicios asignados', findRichText: true), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('la lista de empleadas para citas reconoce el rol Empleada', (
    WidgetTester tester,
  ) async {
    final appState = EkoAppState(useMockData: true);
    addTearDown(appState.dispose);
    final administrator = appState.users.first;
    final employee = appState.users.last.copyWith(
      firstName: 'Ana',
      firstSurname: 'López',
      role: 'Empleada',
    );
    appState.users = [administrator, employee];
    appState.schedules = [];
    appState.appointments = [];
    appState.setCurrentUser(administrator);

    await tester.pumpWidget(
      MaterialApp(home: AppointmentsScreen(appState: appState)),
    );
    await tester.pumpAndSettle();

    expect(find.text('Ana López'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('el selector filtra empleados por servicio y permite varios', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final appState = EkoAppState(useMockData: true);
    addTearDown(appState.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AppointmentFormSheet(
            servicesCatalog: appState.services,
            schedules: const [],
            clients: const [
              EkoClientMockOption(
                  name: 'Cliente de prueba', phone: '3000000000'),
            ],
            employees: appState.users,
            canChangeStatus: false,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byType(DropdownButtonFormField<String>).at(1));
    await tester.pumpAndSettle();
    expect(find.text('Valentina Gómez'), findsOneWidget);
    expect(find.text('Mariana Torres'), findsNothing);
    await tester.tap(find.text('Valentina Gómez'));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(Checkbox).at(1));
    await tester.pumpAndSettle();
    expect(find.text('2 seleccionados'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('EKO+ abre la pantalla de inicio de sesión', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const EkoMobileApp(useMockData: true));

    expect(find.text('Iniciar sesión'), findsWidgets);
    expect(find.byIcon(Icons.visibility_outlined), findsOneWidget);
  });

  testWidgets('El inicio de sesión abre el Dashboard', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const EkoMobileApp(useMockData: true));
    await tester.enterText(find.byType(TextField).at(0), 'admin@ekoplus.co');
    await tester.enterText(find.byType(TextField).at(1), 'admin123');
    await tester.tap(find.text('Iniciar sesión').last);
    await tester.pumpAndSettle();

    expect(find.text('Dashboard'), findsOneWidget);
    expect(find.text('Hola, Administrador'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('El inicio de sesión rechaza credenciales incorrectas', (
    WidgetTester tester,
  ) async {
    final appState = EkoAppState(useMockData: true);
    addTearDown(appState.dispose);

    await tester.pumpWidget(
      MaterialApp(home: LoginScreen(appState: appState)),
    );
    await tester.enterText(find.byType(TextField).at(0), 'admin@ekoplus.co');
    await tester.enterText(find.byType(TextField).at(1), 'incorrecta');
    await tester.tap(find.text('Iniciar sesión').last);
    await tester.pumpAndSettle();

    expect(
      find.text(
        'No existe un usuario activo con ese correo o la contraseña es incorrecta.',
      ),
      findsOneWidget,
    );
    expect(appState.currentUserId, isNull);
  });

  testWidgets('La sesión y el menú reflejan el usuario empleado', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final appState = EkoAppState(useMockData: true);
    addTearDown(appState.dispose);

    await tester.pumpWidget(
      MaterialApp(home: LoginScreen(appState: appState)),
    );
    await tester.enterText(find.byType(TextField).at(0), 'empleado@ekoplus.co');
    await tester.enterText(find.byType(TextField).at(1), '123456');
    await tester.tap(find.text('Iniciar sesión').last);
    await tester.pumpAndSettle();

    expect(appState.currentUser.id, 'U-002');
    expect(find.text('Dashboard'), findsNothing);
    expect(find.text('Valentina Gómez'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Mi perfil comprueba y actualiza la contraseña en memoria', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final appState = EkoAppState(useMockData: true);
    addTearDown(appState.dispose);

    await tester.pumpWidget(
      MaterialApp(home: LoginScreen(appState: appState)),
    );
    await tester.enterText(find.byType(TextField).at(0), 'admin@ekoplus.co');
    await tester.enterText(find.byType(TextField).at(1), 'admin123');
    await tester.tap(find.text('Iniciar sesión').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Abrir menú'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mi perfil').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Editar perfil y contraseña'));
    await tester.pumpAndSettle();

    Future<void> enterPassword(String label, String password) async {
      final field = find.byWidgetPredicate(
        (widget) => widget is EkoFormField && widget.label == label,
      );
      final textField = find.descendant(
        of: field,
        matching: find.byType(TextField),
      );
      await tester.ensureVisible(textField);
      await tester.enterText(textField, password);
    }

    Future<void> saveProfile() async {
      tester.testTextInput.hide();
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Guardar cambios'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Guardar cambios'));
      await tester.pumpAndSettle();
    }

    await enterPassword('Contraseña actual', 'incorrecta');
    await enterPassword('Nueva contraseña', 'nueva123');
    await enterPassword('Confirmar contraseña', 'nueva123');
    await saveProfile();
    expect(appState.currentUser.password, 'admin123');

    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await enterPassword('Contraseña actual', 'admin123');
    await saveProfile();
    expect(appState.currentUser.password, 'nueva123');
  });

  testWidgets('Gestión de Usuarios muestra tarjetas y abre el formulario', (
    WidgetTester tester,
  ) async {
    await _openUsersDestination(tester, 'Gestión de Usuarios');

    expect(find.text('Administrador EKO+'), findsOneWidget);
    expect(find.text('Valentina Gómez'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Nuevo Usuario'));
    await tester.pumpAndSettle();

    expect(find.text('Cancelar'), findsOneWidget);
    expect(find.text('Primer nombre *', findRichText: true), findsOneWidget);
    expect(find.text('Contraseña *', findRichText: true), findsOneWidget);
    expect(find.text('Especialidad *', findRichText: true), findsOneWidget);

    final phoneField = find.descendant(
      of: find.byWidgetPredicate(
        (widget) => widget is EkoFormField && widget.label == 'Teléfono',
      ),
      matching: find.byType(TextField),
    );
    await tester.enterText(phoneField, '12345678901');
    await tester.pump();

    expect(
      find.text('El teléfono no puede superar 10 dígitos'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('Mi perfil alterna entre cuenta e historial', (
    WidgetTester tester,
  ) async {
    await _openUsersDestination(tester, 'Mi perfil');

    expect(find.text('Mi perfil'), findsWidgets);
    expect(find.text('Rol asignado'), findsOneWidget);
    expect(find.text('Estado de cuenta'), findsOneWidget);

    await tester.tap(find.text('Historial de acceso'));
    await tester.pumpAndSettle();

    expect(find.text('Actividad reciente de mi cuenta'), findsOneWidget);
    expect(find.text('No hay eventos de acceso disponibles.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'Mi perfil acepta tipos de documento fuera de las opciones comunes', (
    WidgetTester tester,
  ) async {
    final appState = EkoAppState(useMockData: true);
    addTearDown(appState.dispose);
    appState.users = [
      appState.users.first.copyWith(documentType: 'Interno'),
      ...appState.users.skip(1),
    ];
    appState.setCurrentUser(appState.users.first);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AccessManagementScreen(appState: appState),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Editar perfil y contraseña'));
    await tester.pumpAndSettle();

    final dropdown = tester.widget<DropdownButton<String>>(
      find.byType(DropdownButton<String>).first,
    );
    expect(dropdown.value, 'Interno');
    expect(find.text('Interno'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('El filtro de citas solo muestra Todas sin empleadas reales', (
    WidgetTester tester,
  ) async {
    final appState = EkoAppState(useMockData: true);
    addTearDown(appState.dispose);
    final administrator = appState.users.first;
    appState.users = [administrator];
    appState.appointments = [];
    appState.services = [];
    appState.schedules = [];
    appState.setCurrentUser(administrator);

    await tester.pumpWidget(
      MaterialApp(home: AppointmentsScreen(appState: appState)),
    );
    await tester.pumpAndSettle();

    expect(find.text('Todas'), findsOneWidget);
    expect(find.text('Valentina'), findsNothing);
    expect(find.text('Mariana'), findsNothing);
    expect(find.text('Exportar CSV'), findsNothing);
    expect(find.text('Exportar Excel'), findsNothing);
    expect(find.text('Guardar PDF'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Un rol de solo lectura no muestra acciones de escritura', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final appState = EkoAppState(useMockData: true);
    addTearDown(appState.dispose);

    const readPermissions = [
      'Ver usuarios',
      'Ver roles',
      'Ver servicios',
      'Ver empleados',
      'Ver disponibilidad',
      'Ver citas',
      'Ver clientes',
      'Ver ventas',
    ];
    const readOnlyRole = EkoRoleModel(
      id: 'R-READONLY',
      name: 'Solo lectura',
      usersCount: 1,
      active: true,
      permissions: readPermissions,
    );
    final user = appState.users.first.copyWith(role: readOnlyRole.name);
    appState.roles = [...appState.roles, readOnlyRole];
    appState.users = [user, ...appState.users.skip(1)];
    appState.setCurrentUser(user);

    Future<void> pumpScreen(Widget screen) async {
      await tester.pumpWidget(MaterialApp(home: screen));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }

    await pumpScreen(UsersScreen(appState: appState));
    expect(find.text('Nuevo Usuario'), findsNothing);
    expect(find.byTooltip('Editar usuario'), findsNothing);
    expect(find.byTooltip('Eliminar usuario'), findsNothing);
    expect(find.byType(EkoStatusSwitch), findsNothing);

    await pumpScreen(RolesScreen(appState: appState));
    expect(find.text('Nuevo Rol'), findsNothing);
    expect(find.byTooltip('Editar rol'), findsNothing);
    expect(find.byTooltip('Eliminar rol'), findsNothing);
    expect(find.byType(EkoStatusSwitch), findsNothing);

    await pumpScreen(ServicesCatalogScreen(appState: appState));
    expect(find.text('Nuevo Servicio'), findsNothing);
    expect(find.text('Gestionar especialidades'), findsNothing);
    expect(find.byTooltip('Editar servicio'), findsNothing);
    expect(find.byTooltip('Eliminar del catálogo'), findsNothing);
    expect(find.byType(EkoStatusSwitch), findsNothing);

    await pumpScreen(SchedulesScreen(appState: appState));
    expect(find.text('Asignar Horario'), findsNothing);
    expect(find.byTooltip('Editar horario'), findsNothing);

    await pumpScreen(AppointmentsScreen(appState: appState));
    expect(find.text('Nueva Cita'), findsNothing);
    expect(find.byTooltip('Editar cita'), findsNothing);

    await pumpScreen(ClientsScreen(appState: appState));
    expect(find.text('Nuevo Cliente'), findsNothing);
    expect(find.byTooltip('Editar cliente'), findsNothing);
    expect(find.byTooltip('Eliminar cliente'), findsNothing);
    expect(find.byType(EkoStatusSwitch), findsNothing);

    await pumpScreen(SalesScreen(appState: appState));
    expect(find.text('Registrar pago'), findsNothing);
    expect(find.text('Métodos de pago'), findsNothing);
    expect(find.text('Abonar'), findsNothing);
    expect(find.byType(EkoStatusSwitch), findsNothing);
  });
}
