import 'package:eko_mobile/core/state/eko_app_state.dart';
import 'package:eko_mobile/core/utils/eko_date_format.dart';
import 'package:eko_mobile/core/widgets/eko_widgets.dart';
import 'package:eko_mobile/features/services/data/services_mock_data.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('classifies toast messages by their product outcome', () {
    expect(
      inferEkoToastKind('Cita creada correctamente.'),
      EkoToastKind.success,
    );
    expect(
      inferEkoToastKind('Usuario activado.'),
      EkoToastKind.success,
    );
    expect(
      inferEkoToastKind('Usuario inactivado.'),
      EkoToastKind.warning,
    );
    expect(
      inferEkoToastKind('Usuario actualizado correctamente.'),
      EkoToastKind.warning,
    );
    expect(
      inferEkoToastKind('Usuario eliminado correctamente.'),
      EkoToastKind.error,
    );
  });

  group('EKO+ date formatting', () {
    test('converts UTC timestamps to local readable date and time', () {
      const timestamp = '2026-12-10T04:21:20.248Z';
      final local = DateTime.parse(timestamp).toLocal();
      final hour = local.hour % 12 == 0 ? 12 : local.hour % 12;
      final period = local.hour < 12 ? 'a. m.' : 'p. m.';
      final expected =
          '${local.day.toString().padLeft(2, '0')}/${local.month.toString().padLeft(2, '0')}/${local.year} · ${hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')} $period';

      expect(formatEkoDateTime(timestamp), expected);
      expect(formatEkoDateTime(timestamp), isNot(contains('T')));
      expect(formatEkoDateTime(timestamp), isNot(contains('Z')));
    });

    test('keeps date-only values stable and formats local times', () {
      expect(formatEkoDate('2026-12-10'), '10/12/2026');
      expect(formatEkoDateTime('2026-12-10'), '10/12/2026');
      expect(formatEkoTime('14:05:00'), '02:05 p. m.');
      expect(formatEkoDateTime('not-a-date'), '—');
    });
  });

  test('tracks, reads and dismisses notifications', () {
    final state = EkoAppState(useMockData: false);
    addTearDown(state.api.close);

    state.recordSuccessfulAction('Servicio "Corte" creado correctamente.');
    expect(state.notifications, hasLength(1));
    expect(state.notifications.first.category, 'service');
    expect(state.unreadNotificationCount, 1);

    state.markNotificationsRead();
    expect(state.unreadNotificationCount, 0);

    final id = state.notifications.first.id;
    state.dismissNotification(id);
    expect(state.notifications, isEmpty);
  });

  test('does not turn validation or API errors into business notifications',
      () {
    final state = EkoAppState(useMockData: false);
    addTearDown(state.api.close);

    state.recordSuccessfulAction('Selecciona un horario disponible.');
    state.recordSuccessfulAction('No se pudo guardar el servicio.');

    expect(state.notifications, isEmpty);
  });

  test('creates and remembers dismissals for upcoming scheduled appointments',
      () {
    final state = EkoAppState(useMockData: false);
    addTearDown(state.api.close);
    final tomorrow = DateTime.now().add(const Duration(days: 1));
    state.appointments = [
      EkoAppointmentModel(
        id: 'appointment-1',
        clientName: 'Cliente',
        clientPhone: '',
        services: const [],
        date:
            '${tomorrow.year.toString().padLeft(4, '0')}-${tomorrow.month.toString().padLeft(2, '0')}-${tomorrow.day.toString().padLeft(2, '0')}',
        time: '10:00',
        status: 'Programada',
        paymentStatus: 'Pendiente',
      ),
    ];

    state.syncBusinessNotifications();
    expect(state.notifications, hasLength(1));
    expect(state.notifications.first.title, 'Cita pendiente por confirmar');

    final id = state.notifications.first.id;
    state.dismissNotification(id);
    state.syncBusinessNotifications();
    expect(state.notifications, isEmpty);
  });
}
