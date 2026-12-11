import 'dart:convert';

import 'package:eko_mobile/core/network/api_client.dart';
import 'package:eko_mobile/core/state/eko_app_state.dart';
import 'package:eko_mobile/core/widgets/eko_widgets.dart';
import 'package:eko_mobile/features/auth/presentation/screens/login_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

Finder _formField(String label) => find.descendant(
      of: find.byWidgetPredicate(
        (widget) => widget is EkoFormField && widget.label == label,
      ),
      matching: find.byType(TextField),
    );

Finder _passwordField(String label) => find.descendant(
      of: find.byWidgetPredicate(
        (widget) => widget is EkoPasswordField && widget.label == label,
      ),
      matching: find.byType(TextField),
    );

void main() {
  testWidgets('recuperación de contraseña usa un flujo de dos pasos', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    Map<String, dynamic>? resetBody;
    final client = ApiClient(
      baseUrl: 'http://example.test',
      client: MockClient((request) async {
        if (request.url.path == '/api/auth/forgot-password') {
          return http.Response(
            jsonEncode({
              'ok': true,
              'message':
                  'Si el correo existe y está activo, recibirás un código de restablecimiento.',
            }),
            200,
          );
        }
        if (request.url.path == '/api/auth/reset-password') {
          resetBody = jsonDecode(request.body) as Map<String, dynamic>;
          return http.Response(jsonEncode({'ok': true}), 200);
        }
        fail('Ruta inesperada: ${request.url.path}');
      }),
    );
    addTearDown(client.close);

    final appState = EkoAppState(
      apiClient: client,
      useMockData: false,
    );
    addTearDown(appState.dispose);

    await tester.pumpWidget(
      MaterialApp(home: LoginScreen(appState: appState)),
    );
    await tester.enterText(
      _formField('Correo electrónico'),
      'cliente@example.com',
    );
    await tester.tap(find.text('¿Olvidaste tu contraseña?'));
    await tester.pumpAndSettle();

    expect(find.text('Enviar código al correo'), findsOneWidget);
    await tester.tap(find.text('Enviar código al correo'));
    await tester.pumpAndSettle();

    expect(
      find.textContaining('Código de 6 dígitos', findRichText: true),
      findsOneWidget,
    );
    expect(
      find.textContaining('Nueva contraseña', findRichText: true),
      findsOneWidget,
    );
    expect(
      find.textContaining('Confirmar contraseña', findRichText: true),
      findsOneWidget,
    );
    expect(find.text('Reenviar código'), findsOneWidget);

    await tester.tap(find.text('Restablecer contraseña'));
    await tester.pump();
    expect(find.text('Ingresa el código de 6 dígitos'), findsOneWidget);

    await tester.enterText(_formField('Código de 6 dígitos'), '482913');
    await tester.enterText(
      _passwordField('Nueva contraseña'),
      'nueva-segura',
    );
    await tester.enterText(
      _passwordField('Confirmar contraseña'),
      'distinta',
    );
    await tester.tap(find.text('Restablecer contraseña'));
    await tester.pump();
    expect(find.text('Las contraseñas no coinciden'), findsOneWidget);

    await tester.enterText(
      _passwordField('Confirmar contraseña'),
      'nueva-segura',
    );
    await tester.tap(find.text('Restablecer contraseña'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));

    expect(
      resetBody,
      {
        'email': 'cliente@example.com',
        'token': '482913',
        'newPassword': 'nueva-segura',
        'confirmPassword': 'nueva-segura',
      },
    );
    expect(find.text('Recuperar contraseña'), findsNothing);
    expect(
      find.text('Contraseña restablecida correctamente.'),
      findsOneWidget,
    );
  });
}
