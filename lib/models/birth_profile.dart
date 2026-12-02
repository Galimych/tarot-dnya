import '../services/natal_chart_service.dart';

/// Человек, для которого можно построить натальную карту: себя, партнёра,
/// друга. Хранится только на устройстве.
class BirthProfile {
  final String id;
  final String name;
  final int year;
  final int month;
  final int day;
  final int hour;
  final int minute;
  final bool timeKnown;
  final String placeName;
  final double latitude;
  final double longitude;

  /// Зона из базы IANA (для городов из списка) или null при ручном вводе.
  final String? timeZoneId;

  /// Смещение от UTC в часах: запасное для городов, основное для ручного ввода.
  final double fallbackOffset;
  final int houseSystemIndex;

  const BirthProfile({
    required this.id,
    required this.name,
    required this.year,
    required this.month,
    required this.day,
    required this.hour,
    required this.minute,
    required this.timeKnown,
    required this.placeName,
    required this.latitude,
    required this.longitude,
    required this.timeZoneId,
    required this.fallbackOffset,
    required this.houseSystemIndex,
  });

  DateTime get birthDate => DateTime(year, month, day);

  /// Местное время рождения; если время неизвестно — полдень.
  DateTime get localBirth =>
      DateTime(year, month, day, timeKnown ? hour : 12, timeKnown ? minute : 0);

  BirthPlace get place => BirthPlace(
        name: placeName,
        latitude: latitude,
        longitude: longitude,
        timeZoneId: timeZoneId,
        fallbackOffset: fallbackOffset,
      );

  HouseSystemOption get houseSystem {
    if (houseSystemIndex >= 0 && houseSystemIndex < HouseSystemOption.values.length) {
      return HouseSystemOption.values[houseSystemIndex];
    }
    return HouseSystemOption.placidus;
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'year': year,
        'month': month,
        'day': day,
        'hour': hour,
        'minute': minute,
        'timeKnown': timeKnown,
        'placeName': placeName,
        'latitude': latitude,
        'longitude': longitude,
        'timeZoneId': timeZoneId,
        'fallbackOffset': fallbackOffset,
        'houseSystemIndex': houseSystemIndex,
      };

  factory BirthProfile.fromJson(Map<String, dynamic> json) {
    return BirthProfile(
      id: json['id'] as String,
      name: json['name'] as String? ?? 'Без имени',
      year: json['year'] as int,
      month: json['month'] as int,
      day: json['day'] as int,
      hour: json['hour'] as int? ?? 12,
      minute: json['minute'] as int? ?? 0,
      timeKnown: json['timeKnown'] as bool? ?? true,
      placeName: json['placeName'] as String? ?? '',
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
      timeZoneId: json['timeZoneId'] as String?,
      fallbackOffset: (json['fallbackOffset'] as num?)?.toDouble() ?? 0,
      houseSystemIndex: json['houseSystemIndex'] as int? ?? 0,
    );
  }
}
