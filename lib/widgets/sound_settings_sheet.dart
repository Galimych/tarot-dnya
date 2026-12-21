import 'package:flutter/material.dart';
import '../services/sound_service.dart';
import '../theme/app_theme.dart';

/// Окно с настройками звука: эффекты и фоновая музыка.
void showSoundSettings(BuildContext context) {
  showModalBottomSheet<void>(
    context: context,
    backgroundColor: AppColors.bgMid,
    builder: (_) => const _SoundSheet(),
  );
}

class _SoundSheet extends StatefulWidget {
  const _SoundSheet();

  @override
  State<_SoundSheet> createState() => _SoundSheetState();
}

class _SoundSheetState extends State<_SoundSheet> {
  bool _effects = SoundService.instance.effectsOn;
  bool _music = SoundService.instance.musicOn;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Звук', style: TextStyle(color: AppColors.goldBright, fontSize: 18)),
            const SizedBox(height: 6),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              activeColor: AppColors.gold,
              title: const Text('Звуковые эффекты',
                  style: TextStyle(color: AppColors.textWarm, fontSize: 15)),
              subtitle: const Text('Шелест и звон при открытии карты',
                  style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
              value: _effects,
              onChanged: (value) {
                setState(() => _effects = value);
                SoundService.instance.setEffects(value);
              },
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              activeColor: AppColors.gold,
              title: const Text('Фоновая музыка',
                  style: TextStyle(color: AppColors.textWarm, fontSize: 15)),
              subtitle: const Text('Спокойная мелодия, пока вы в приложении',
                  style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
              value: _music,
              onChanged: (value) {
                setState(() => _music = value);
                SoundService.instance.setMusic(value);
              },
            ),
          ],
        ),
      ),
    );
  }
}
