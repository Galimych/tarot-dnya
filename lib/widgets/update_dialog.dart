import 'package:flutter/material.dart';
import '../services/update_service.dart';
import '../theme/app_theme.dart';

/// Окно «Вышла новая версия». Если обновление обязательное, закрыть окно
/// нельзя, пока пользователь не обновится.
Future<void> showUpdateDialog(BuildContext context, UpdateInfo info) async {
  await showDialog<void>(
    context: context,
    barrierDismissible: !info.forced,
    builder: (dialogContext) => PopScope(
      canPop: !info.forced,
      child: AlertDialog(
        backgroundColor: AppColors.bgMid,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: AppColors.gold.withOpacity(0.5)),
        ),
        title: const Row(
          children: [
            Icon(Icons.auto_awesome, color: AppColors.goldBright, size: 22),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'Вышла новая версия',
                style: TextStyle(color: AppColors.goldBright, fontSize: 18),
              ),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                info.latestVersion.isEmpty
                    ? 'Новая версия уже в RuStore. Обновите приложение, чтобы получить все улучшения.'
                    : 'Версия ${info.latestVersion} уже в RuStore. Обновите приложение, чтобы получить все улучшения.',
                style: const TextStyle(color: AppColors.textWarm, fontSize: 14, height: 1.4),
              ),
              if (info.notes.isNotEmpty) ...[
                const SizedBox(height: 12),
                for (final note in info.notes)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 5),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('✦ ', style: TextStyle(color: AppColors.gold, fontSize: 13)),
                        Expanded(
                          child: Text(
                            note,
                            style: const TextStyle(color: AppColors.textMuted, fontSize: 13, height: 1.35),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
              if (info.forced) ...[
                const SizedBox(height: 10),
                const Text(
                  'Это важное обновление: без него приложение может работать неправильно.',
                  style: TextStyle(color: AppColors.goldBright, fontSize: 12, fontStyle: FontStyle.italic),
                ),
              ],
            ],
          ),
        ),
        actions: [
          if (!info.forced)
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Позже'),
            ),
          ElevatedButton(
            onPressed: () {
              UpdateService.openStore(info);
              if (!info.forced) Navigator.of(dialogContext).pop();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.gold,
              foregroundColor: AppColors.bgDark,
            ),
            child: const Text('Обновить'),
          ),
        ],
      ),
    ),
  );
  // Любое закрытие необязательного окна считаем «отложено»: напомним позже.
  if (!info.forced) {
    await UpdateService.markDismissed(info);
  }
}
