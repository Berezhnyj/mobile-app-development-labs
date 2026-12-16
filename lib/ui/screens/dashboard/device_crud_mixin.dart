import 'package:material_ui/material_ui.dart';
import 'package:my_project/domain/exceptions/app_exception.dart';
import 'package:my_project/domain/models/device.dart';
import 'package:my_project/domain/models/device_list.dart';
import 'package:my_project/domain/repositories/device_repository.dart';
import 'package:my_project/ui/screens/dashboard/device_actions.dart';
import 'package:my_project/ui/screens/dashboard/device_form_result.dart';
import 'package:my_project/ui/screens/dashboard/device_form_sheet.dart';
import 'package:my_project/ui/widgets/snackbar_extension.dart';

/// Create / Update / Delete пристроїв для State головного екрана.
///
/// Винесено в mixin, щоб екран лишався в межах 150 рядків, а логіка
/// змін списку жила окремо від завантаження та розмітки.
mixin DeviceCrudMixin<T extends StatefulWidget> on State<T> {
  IDeviceRepository get deviceRepository;

  /// Власник пристроїв; null, поки дані ще не завантажено.
  String? get ownerId;

  List<Device> devices = const [];
  bool isBusy = false;

  /// Спільна обгортка: індикатор, запит, застосування результату.
  /// Помилка мережі чи сервера показується SnackBar-ом, список не змінюється.
  Future<void> mutate<R>(
    Future<R> Function(String ownerId) request,
    List<Device> Function(R result) apply,
  ) async {
    final owner = ownerId;
    if (owner == null || isBusy) return;
    setState(() => isBusy = true);
    try {
      final result = await request(owner);
      if (mounted) setState(() => devices = apply(result));
    } on AppException catch (e) {
      if (mounted) context.showMessage(e.message);
    } finally {
      if (mounted) setState(() => isBusy = false);
    }
  }

  Future<void> addDevice() async {
    final result = await showDeviceFormSheet(context);
    if (result is! DeviceFormSaved) return;
    await mutate(
      (owner) => deviceRepository.add(
        owner,
        name: result.name,
        location: result.location,
        type: result.type,
      ),
      (device) => [...devices, device],
    );
  }

  Future<void> saveDevice(Device updated) {
    return mutate(
      (owner) => deviceRepository.update(owner, updated),
      (saved) => devices.replacing(saved),
    );
  }

  Future<void> openDevice(Device device) async {
    final result = await showDeviceActions(context, device);
    if (!mounted) return;
    switch (result) {
      case final DeviceFormSaved saved:
        await saveDevice(saved.applyTo(device));
      case DeviceFormDeleted():
        await mutate(
          (owner) => deviceRepository.delete(owner, device.id),
          (_) => devices.without(device.id),
        );
      case null:
        return;
    }
  }
}
