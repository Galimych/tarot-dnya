import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/birth_profile.dart';
import '../services/natal_chart_service.dart';
import '../services/profiles_service.dart';
import '../theme/app_theme.dart';
import '../widgets/birth_form_widgets.dart';
import '../widgets/starfield_background.dart';

/// Создание и редактирование человека: имя, дата, время и место рождения.
class ProfileEditScreen extends StatefulWidget {
  final ProfilesService profiles;

  /// null — создаётся новый профиль.
  final BirthProfile? profile;

  /// Первый профиль по умолчанию помечается как «Это я».
  final bool isFirst;

  const ProfileEditScreen({
    super.key,
    required this.profiles,
    this.profile,
    this.isFirst = false,
  });

  @override
  State<ProfileEditScreen> createState() => _ProfileEditScreenState();
}

class _ProfileEditScreenState extends State<ProfileEditScreen> {
  late final TextEditingController _nameController;
  DateTime? _birthDate;
  TimeOfDay _birthTime = const TimeOfDay(hour: 12, minute: 0);
  bool _timeKnown = true;
  BirthPlace? _place;
  int _utcOffset = DateTime.now().timeZoneOffset.inHours;
  HouseSystemOption _system = HouseSystemOption.placidus;
  bool _isMe = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final p = widget.profile;
    _nameController = TextEditingController(text: p?.name ?? (widget.isFirst ? 'Я' : ''));
    if (p != null) {
      _birthDate = p.birthDate;
      _birthTime = TimeOfDay(hour: p.hour, minute: p.minute);
      _timeKnown = p.timeKnown;
      _place = p.place;
      if (p.timeZoneId == null) _utcOffset = p.fallbackOffset.round();
      _system = p.houseSystem;
      _isMe = widget.profiles.myId == p.id;
    } else {
      _isMe = widget.isFirst;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _birthDate ?? DateTime(2000, 1, 1),
      firstDate: DateTime(1801, 1, 1),
      lastDate: DateTime.now(),
      helpText: 'Дата рождения',
      locale: const Locale('ru'),
    );
    if (picked != null) setState(() => _birthDate = picked);
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _birthTime,
      helpText: 'Время рождения',
    );
    if (picked != null) setState(() => _birthTime = picked);
  }

  Future<void> _pickPlace() async {
    final result = await showModalBottomSheet<BirthPlace>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.bgMid,
      builder: (_) => const CityPickerSheet(),
    );
    if (result != null) setState(() => _place = result);
  }

  void _showUtcOffsetPicker() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.bgMid,
      builder: (context) {
        return SizedBox(
          height: 300,
          child: ListView.builder(
            itemCount: 27,
            itemBuilder: (context, index) {
              final offset = index - 12;
              return ListTile(
                title: Text(
                  offset >= 0 ? 'UTC+$offset' : 'UTC$offset',
                  style: const TextStyle(color: AppColors.textWarm),
                ),
                onTap: () {
                  setState(() => _utcOffset = offset);
                  Navigator.pop(context);
                },
              );
            },
          ),
        );
      },
    );
  }

  void _showSystemPicker() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.bgMid,
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final option in HouseSystemOption.values)
                ListTile(
                  title: Text(option.label, style: const TextStyle(color: AppColors.textWarm)),
                  subtitle: Text(option.description,
                      style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
                  trailing: option == _system
                      ? const Icon(Icons.check, color: AppColors.goldBright)
                      : null,
                  onTap: () {
                    setState(() => _system = option);
                    Navigator.pop(context);
                  },
                ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _save() async {
    final place = _place;
    final date = _birthDate;
    if (date == null || place == null) {
      setState(() => _error = 'Выбери дату и место рождения.');
      return;
    }
    final typed = _nameController.text.trim();
    final isManual = place.timeZoneId == null;

    final profile = BirthProfile(
      id: widget.profile?.id ?? widget.profiles.newId(),
      name: typed.isEmpty ? 'Без имени' : typed,
      year: date.year,
      month: date.month,
      day: date.day,
      hour: _birthTime.hour,
      minute: _birthTime.minute,
      timeKnown: _timeKnown,
      placeName: place.name,
      latitude: place.latitude,
      longitude: place.longitude,
      timeZoneId: place.timeZoneId,
      fallbackOffset: isManual ? _utcOffset.toDouble() : place.fallbackOffset,
      houseSystemIndex: _system.index,
    );

    await widget.profiles.save(profile);
    if (_isMe) {
      await widget.profiles.setMyId(profile.id);
    } else if (widget.profiles.myId == profile.id) {
      await widget.profiles.setMyId(null);
    }
    if (!mounted) return;
    Navigator.pop(context, profile);
  }

  @override
  Widget build(BuildContext context) {
    final isManual = _place != null && _place!.timeZoneId == null;
    final isNew = widget.profile == null;

    return StarfieldBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Text(isNew ? 'Новый человек' : 'Изменить данные',
            style: Theme.of(context).textTheme.titleLarge),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Для полной карты с домами и асцендентом нужны дата, точное время и место рождения. Данные сохраняются только на этом телефоне.',
              style: TextStyle(color: AppColors.textMuted, fontSize: 13),
            ),
            const SizedBox(height: 18),
            TextField(
              controller: _nameController,
              textCapitalization: TextCapitalization.sentences,
              style: const TextStyle(color: AppColors.textWarm),
              decoration: const InputDecoration(labelText: 'Имя'),
            ),
            const SizedBox(height: 14),
            FieldTile(
              label: 'Дата рождения',
              value: _birthDate == null ? 'Не выбрана' : DateFormat('d MMMM y', 'ru').format(_birthDate!),
              onTap: _pickDate,
            ),
            const SizedBox(height: 10),
            FieldTile(
              label: 'Время рождения',
              value: _timeKnown
                  ? '${_birthTime.hour.toString().padLeft(2, '0')}:${_birthTime.minute.toString().padLeft(2, '0')}'
                  : 'Неизвестно',
              onTap: _timeKnown ? _pickTime : null,
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              activeColor: AppColors.gold,
              title: const Text('Время рождения неизвестно',
                  style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
              subtitle: const Text(
                'Тогда дома и асцендент не рассчитываются: без точного времени они были бы неверными.',
                style: TextStyle(color: AppColors.textMuted, fontSize: 11),
              ),
              value: !_timeKnown,
              onChanged: (value) => setState(() => _timeKnown = !value),
            ),
            const SizedBox(height: 6),
            FieldTile(label: 'Место рождения', value: _place?.name ?? 'Не выбрано', onTap: _pickPlace),
            if (isManual) ...[
              const SizedBox(height: 10),
              FieldTile(
                label: 'Часовой пояс (UTC)',
                value: _utcOffset >= 0 ? 'UTC+$_utcOffset' : 'UTC$_utcOffset',
                onTap: _showUtcOffsetPicker,
              ),
            ] else if (_place != null) ...[
              const SizedBox(height: 6),
              Text(
                'Часовой пояс определяется автоматически: ${_place!.timeZoneId} (с учётом летнего времени и исторических изменений).',
                style: const TextStyle(color: AppColors.textMuted, fontSize: 11),
              ),
            ],
            if (_timeKnown) ...[
              const SizedBox(height: 10),
              FieldTile(label: 'Система домов', value: _system.label, onTap: _showSystemPicker),
            ],
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              activeColor: AppColors.gold,
              title: const Text('Это я', style: TextStyle(color: AppColors.textWarm, fontSize: 14)),
              subtitle: const Text('Отметка нужна только для удобства в списке.',
                  style: TextStyle(color: AppColors.textMuted, fontSize: 11)),
              value: _isMe,
              onChanged: (value) => setState(() => _isMe = value),
            ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(_error!, style: const TextStyle(color: Colors.redAccent, fontSize: 13)),
            ],
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _save,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.gold,
                  foregroundColor: AppColors.bgDark,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                child: const Text('Сохранить'),
              ),
            ),
          ],
        ),
      ),
    ),
    );
  }
}
