import 'package:flutter/material.dart';
import '../../core/network/api_client.dart';

import '../../core/state/eko_app_state.dart';
import '../../core/theme/eko_colors.dart';
import '../../core/theme/eko_theme.dart';
import '../../core/widgets/eko_widgets.dart';
import '../services/data/services_mock_data.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key, required this.appState});

  final EkoAppState appState;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  Map<String, dynamic> _summary = {};
  bool _isLoading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (!widget.appState.useMockData) _loadSummary();
  }

  Future<void> _loadSummary() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final response = await widget.appState.api.get('/api/dashboard/resumen');
      final summary = response['resumen'];
      if (summary is! Map<String, dynamic>) {
        throw const ApiException(
          statusCode: 0,
          message: 'El servidor no devolvió el resumen del dashboard.',
        );
      }
      if (!mounted) return;
      setState(() {
        _summary = summary;
        _isLoading = false;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final appState = widget.appState;
    final validSales =
        appState.sales.where((sale) => sale.status != 'Anulada').toList();
    final mockReceived =
        validSales.fold<int>(0, (total, sale) => total + sale.paidAmount);
    final mockOutstanding =
        validSales.fold<int>(0, (total, sale) => total + sale.balance);
    final mockPaidCount =
        appState.sales.where((sale) => sale.status == 'Pagada').length;
    final mockVoidedCount =
        appState.sales.where((sale) => sale.status == 'Anulada').length;
    final mockActiveAppointments = appState.appointments
        .where((appointment) =>
            appointment.status == 'Programada' ||
            appointment.status == 'Confirmada')
        .length;
    final mockActiveClients =
        appState.clients.where((client) => client.active).length;
    final mockTotalVisits =
        appState.clients.fold<int>(0, (total, client) => total + client.visits);
    final mockVipClients =
        appState.clients.where((client) => client.visits >= 10).length;
    final mockTotalClients = appState.clients.length;
    final mockActiveUsers = appState.users.where((user) => user.active).length;
    int number(String key, int fallback) =>
        (_summary[key] as num?)?.round() ?? fallback;
    final received = number('ingresosRecibidos', mockReceived);
    final outstanding = number('saldoPendiente', mockOutstanding);
    final paidCount = number('ventasPagadas', mockPaidCount);
    final voidedCount = number('ventasAnuladas', mockVoidedCount);
    final activeAppointments =
        number('citasPorAtender', mockActiveAppointments);
    final activeClients = number('clientesActivos', mockActiveClients);
    final totalVisits = number('totalVisitas', mockTotalVisits);
    final vipClients = number('clientesVip', mockVipClients);
    final totalClients = number('clientesRegistrados', mockTotalClients);
    final activeUsers = number('usuariosActivos', mockActiveUsers);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 28),
      children: [
        if (_isLoading) const LinearProgressIndicator(),
        if (_error != null)
          EkoBanner(kind: EkoBannerKind.error, message: _error!),
        EkoPageHeader(
          title: 'Hola, ${appState.currentUserName.split(' ').first}',
          description: 'Resumen de actividad de EKO+',
        ),
        const SizedBox(height: 18),
        Row(
          children: [
            Expanded(
              child: _DashboardMetric(
                title: 'Ingresos recibidos',
                value: formatCop(received),
                icon: Icons.payments_outlined,
                tint: EkoColors.successBg,
                iconColor: EkoColors.successFg,
                subtitle: '$paidCount pagadas · $voidedCount anuladas',
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _DashboardMetric(
                title: 'Saldo pendiente',
                value: formatCop(outstanding),
                icon: Icons.account_balance_wallet_outlined,
                tint: EkoColors.warningBg,
                iconColor: EkoColors.warningFg,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _DashboardMetric(
                title: 'Citas por atender',
                value: '$activeAppointments',
                icon: Icons.event_available_outlined,
                tint:
                    isDark ? EkoColors.darkPrimarySoft : EkoColors.primarySoft,
                iconColor:
                    isDark ? EkoColors.darkPrimaryText : EkoColors.primary,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _DashboardMetric(
                title: 'Clientes activos',
                value: '$activeClients',
                icon: Icons.people_outline_rounded,
                tint: EkoColors.infoBg,
                iconColor: EkoColors.infoFg,
                subtitle:
                    '$totalClients registradas · $totalVisits visitas · $vipClients VIP',
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        EkoCard(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: isDark
                      ? EkoColors.darkPrimarySoft
                      : EkoColors.primarySoft,
                  borderRadius: BorderRadius.circular(EkoRadius.sm),
                ),
                alignment: Alignment.center,
                child: Icon(
                  Icons.group_outlined,
                  color: isDark ? EkoColors.darkPrimaryText : EkoColors.primary,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Usuarios activos',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Text(
                '$activeUsers',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: isDark
                      ? EkoColors.darkTextPrimary
                      : EkoColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _DashboardMetric extends StatelessWidget {
  const _DashboardMetric({
    required this.title,
    required this.value,
    required this.icon,
    required this.tint,
    required this.iconColor,
    this.subtitle,
  });

  final String title;
  final String value;
  final IconData icon;
  final Color tint;
  final Color iconColor;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return EkoCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: tint,
              borderRadius: BorderRadius.circular(EkoRadius.sm),
            ),
            alignment: Alignment.center,
            child: Icon(icon, size: 18, color: iconColor),
          ),
          const SizedBox(height: 12),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.titleLarge?.copyWith(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: isDark ? EkoColors.darkTextPrimary : EkoColors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(fontSize: 11.5),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 3),
            Text(
              subtitle!,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(fontSize: 10),
            ),
          ],
        ],
      ),
    );
  }
}
