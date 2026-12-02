import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/birth_profile.dart';

/// Список профилей (людей) на устройстве. Данные никуда не отправляются.
class ProfilesService {
  static const _kProfiles = 'profiles_v1';
  static const _kMyId = 'profiles_my_id';

  final SharedPreferences _prefs;
  ProfilesService._(this._prefs);

  static Future<ProfilesService> load() async {
    final prefs = await SharedPreferences.getInstance();
    final service = ProfilesService._(prefs);
    await service._migrateLegacy();
    return service;
  }

  List<BirthProfile> getAll() {
    final raw = _prefs.getString(_kProfiles);
    if (raw == null) return [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list.map((e) => BirthProfile.fromJson(e as Map<String, dynamic>)).toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> _write(List<BirthProfile> list) async {
    await _prefs.setString(_kProfiles, jsonEncode(list.map((p) => p.toJson()).toList()));
  }

  String? get myId => _prefs.getString(_kMyId);

  Future<void> setMyId(String? id) async {
    if (id == null) {
      await _prefs.remove(_kMyId);
    } else {
      await _prefs.setString(_kMyId, id);
    }
  }

  String newId() => DateTime.now().microsecondsSinceEpoch.toString();

  Future<void> save(BirthProfile profile) async {
    final list = getAll();
    final index = list.indexWhere((p) => p.id == profile.id);
    if (index >= 0) {
      list[index] = profile;
    } else {
      list.add(profile);
    }
    await _write(list);
  }

  Future<void> delete(String id) async {
    final list = getAll()..removeWhere((p) => p.id == id);
    await _write(list);
    if (myId == id) await setMyId(null);
  }

  /// Раньше приложение хранило одну карту в отдельных ключах. Если профилей
  /// ещё нет, переносим её как профиль «Я», чтобы введённые данные не потерялись.
  Future<void> _migrateLegacy() async {
    if (getAll().isNotEmpty) return;
    final dateStr = _prefs.getString('natal_birth_date');
    final placeName = _prefs.getString('natal_place_name');
    final lat = _prefs.getDouble('natal_place_lat');
    final lon = _prefs.getDouble('natal_place_lon');
    if (dateStr == null || placeName == null || lat == null || lon == null) return;
    final date = DateTime.tryParse(dateStr);
    if (date == null) return;

    final tz = _prefs.getString('natal_place_tz');
    final offset = tz == null
        ? (_prefs.getInt('natal_utc_offset') ?? 0).toDouble()
        : (_prefs.getDouble('natal_place_offset') ?? 0);

    final profile = BirthProfile(
      id: newId(),
      name: 'Я',
      year: date.year,
      month: date.month,
      day: date.day,
      hour: _prefs.getInt('natal_birth_hour') ?? 12,
      minute: _prefs.getInt('natal_birth_minute') ?? 0,
      timeKnown: _prefs.getBool('natal_time_known') ?? true,
      placeName: placeName,
      latitude: lat,
      longitude: lon,
      timeZoneId: tz,
      fallbackOffset: offset,
      houseSystemIndex: _prefs.getInt('natal_house_system') ?? 0,
    );
    await save(profile);
    await setMyId(profile.id);
  }
}
