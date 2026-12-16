import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:my_project/app/app_routes.dart';
import 'package:my_project/domain/exceptions/app_exception.dart';
import 'package:my_project/domain/models/user.dart';
import 'package:my_project/domain/repositories/auth_repository.dart';
import 'package:my_project/domain/repositories/device_repository.dart';
import 'package:my_project/domain/services/network_monitor.dart';
import 'package:my_project/domain/services/telemetry_service.dart';
import 'package:my_project/ui/screens/dashboard/dashboard_app_bar.dart';
import 'package:my_project/ui/screens/dashboard/dashboard_body.dart';
import 'package:my_project/ui/screens/dashboard/device_crud_mixin.dart';
import 'package:my_project/ui/widgets/error_view.dart';
import 'package:my_project/ui/widgets/loading_view.dart';
import 'package:my_project/ui/widgets/offline_aware_body.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({
    required this.authRepository,
    required this.deviceRepository,
    required this.networkMonitor,
    required this.telemetryService,
    super.key,
  });

  final IAuthRepository authRepository;
  final IDeviceRepository deviceRepository;
  final INetworkMonitor networkMonitor;
  final ITelemetryService telemetryService;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen>
    with DeviceCrudMixin {
  /// Поточний запит. FutureBuilder сам відображає його стани:
  /// очікування → індикатор, помилка → ErrorView, дані → екран.
  late Future<User> _future = _load();
  User? _user;

  @override
  IDeviceRepository get deviceRepository => widget.deviceRepository;

  @override
  String? get ownerId => _user?.email;

  /// Read: користувач сесії та його пристрої (з сервера або з кешу).
  Future<User> _load() async {
    final user = await widget.authRepository.currentUser();
    if (user == null) {
      if (mounted) {
        unawaited(Navigator.pushReplacementNamed(context, AppRoutes.login));
      }
      throw const AuthException('Сесія завершилась. Увійдіть знову');
    }
    final loaded = await deviceRepository.fetchAll(user.email);
    // Без setState: коли Future завершиться, FutureBuilder перебудує екран.
    _user = user;
    devices = loaded;
    return user;
  }

  /// «Спробувати знову» та pull-to-refresh: новий запит у FutureBuilder.
  Future<void> _reload() async {
    final future = _load();
    setState(() {
      _future = future;
    });
    try {
      await future;
    } on Object {
      // Помилку вже показує FutureBuilder (ErrorView).
    }
  }

  Future<void> _openProfile() async {
    await Navigator.pushNamed(context, AppRoutes.profile);
    // Ім'я могло змінитися на екрані профілю — перечитуємо дані.
    if (mounted) await _reload();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<User>(
      future: _future,
      builder: (context, snapshot) {
        final user = snapshot.hasError ? null : snapshot.data;
        return Scaffold(
          appBar: DashboardAppBar(
            isBusy: isBusy,
            onProfile: user == null ? null : _openProfile,
          ),
          floatingActionButton: user == null
              ? null
              : FloatingActionButton.extended(
                  onPressed: isBusy ? null : addDevice,
                  icon: const Icon(Icons.add),
                  label: const Text('Додати пристрій'),
                ),
          body: OfflineAwareBody(
            monitor: widget.networkMonitor,
            builder: (context, isOnline) => switch (snapshot) {
              AsyncSnapshot(:final error?) => ErrorView(
                error: error,
                onRetry: _reload,
              ),
              _ when user == null => const LoadingView(),
              _ => DashboardBody(
                user: user,
                devices: devices,
                telemetryService: widget.telemetryService,
                isOnline: isOnline,
                onRefresh: _reload,
                onOpen: openDevice,
                onToggle: (device, isOn) =>
                    saveDevice(device.copyWith(isOn: isOn)),
              ),
            },
          ),
        );
      },
    );
  }
}
