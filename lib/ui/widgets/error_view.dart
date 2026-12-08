import 'package:material_ui/material_ui.dart';
import 'package:my_project/domain/exceptions/app_exception.dart';
import 'package:my_project/ui/theme/app_colors.dart';
import 'package:my_project/ui/theme/app_spacing.dart';

/// Стан «Error» для FutureBuilder: пояснення та кнопка повтору.
class ErrorView extends StatelessWidget {
  const ErrorView({required this.error, required this.onRetry, super.key});

  final Object? error;
  final VoidCallback onRetry;

  /// Очікувані помилки мають текст для людини; решта — загальний.
  String get _message => switch (error) {
    final AppException e => e.message,
    _ => 'Щось пішло не так. Спробуйте ще раз',
  };

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off, size: 56, color: AppColors.offline),
            const SizedBox(height: AppSpacing.m),
            Text(
              'Не вдалося завантажити дані',
              textAlign: TextAlign.center,
              style: textTheme.titleMedium,
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              _message,
              textAlign: TextAlign.center,
              style: textTheme.bodyMedium?.copyWith(color: AppColors.textMuted),
            ),
            const SizedBox(height: AppSpacing.l),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Спробувати знову'),
            ),
          ],
        ),
      ),
    );
  }
}
