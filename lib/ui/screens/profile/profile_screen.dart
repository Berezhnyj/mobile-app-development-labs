import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:my_project/app/app_routes.dart';
import 'package:my_project/domain/exceptions/app_exception.dart';
import 'package:my_project/domain/models/user.dart';
import 'package:my_project/domain/repositories/auth_repository.dart';
import 'package:my_project/domain/repositories/device_repository.dart';
import 'package:my_project/domain/services/network_monitor.dart';
import 'package:my_project/ui/screens/profile/edit_name_dialog.dart';
import 'package:my_project/ui/screens/profile/profile_body.dart';
import 'package:my_project/ui/widgets/confirm_dialog.dart';
import 'package:my_project/ui/widgets/error_view.dart';
import 'package:my_project/ui/widgets/loading_view.dart';
import 'package:my_project/ui/widgets/offline_aware_body.dart';
import 'package:my_project/ui/widgets/snackbar_extension.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({
    required this.authRepository,
    required this.deviceRepository,
    required this.networkMonitor,
    super.key,
  });

  final IAuthRepository authRepository;
  final IDeviceRepository deviceRepository;
  final INetworkMonitor networkMonitor;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

/// Дані екрана профілю: користувач і кількість його пристроїв.
typedef _ProfileData = ({User user, int deviceCount});

class _ProfileScreenState extends State<ProfileScreen> {
  /// Профіль приходить із сервера (або кешу) — стани малює FutureBuilder.
  late Future<_ProfileData> _future = _load();

  Future<_ProfileData> _load() async {
    final user = await widget.authRepository.currentUser();
    if (user == null) {
      if (mounted) unawaited(_goToLogin());
      throw const AuthException('Сесія завершилась. Увійдіть знову');
    }
    final devices = await widget.deviceRepository.fetchAll(user.email);
    return (user: user, deviceCount: devices.length);
  }

  void _reload() {
    // Блок {}, а не =>: setState не повинен повертати Future.
    setState(() {
      _future = _load();
    });
  }

  Future<void> _editName(_ProfileData data) async {
    final name = await showEditNameDialog(context, initialName: data.user.name);
    if (name == null) return;
    try {
      final updated = await widget.authRepository.updateName(name);
      // Вже готове значення: FutureBuilder одразу покаже нове ім'я.
      final next = (user: updated, deviceCount: data.deviceCount);
      if (!mounted) return;
      setState(() {
        _future = Future.value(next);
      });
    } on AppException catch (e) {
      if (mounted) context.showMessage(e.message);
    }
  }

  Future<void> _logout() async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Вийти з акаунта?',
      message: 'Щоб повернутися, потрібно буде знову ввести пароль.',
      confirmLabel: 'Вийти',
    );
    if (!confirmed) return;
    await widget.authRepository.logout();
    if (mounted) await _goToLogin();
  }

  Future<void> _goToLogin() {
    return Navigator.pushNamedAndRemoveUntil(
      context,
      AppRoutes.login,
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Профіль')),
      body: OfflineAwareBody(
        monitor: widget.networkMonitor,
        builder: (context, _) => FutureBuilder<_ProfileData>(
          future: _future,
          builder: (context, snapshot) => switch (snapshot) {
            AsyncSnapshot(:final error?) => ErrorView(
              error: error,
              onRetry: _reload,
            ),
            AsyncSnapshot(:final data?) => ProfileBody(
              user: data.user,
              deviceCount: data.deviceCount,
              onEditName: () => _editName(data),
              onLogout: _logout,
            ),
            _ => const LoadingView(),
          },
        ),
      ),
    );
  }
}
