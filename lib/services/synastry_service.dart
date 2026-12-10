import 'dart:math';
import '../data/natal_interpretations.dart';
import '../data/synastry_texts.dart';
import 'natal_chart_service.dart';

/// Аспект между точкой карты первого человека и точкой карты второго.
class SynastryAspect {
  final PlanetPosition a; // у первого человека
  final PlanetPosition b; // у второго человека
  final AspectType type;
  final double deviation;
  final double importance;
  final String key;

  /// true, если в аспекте участвует Луна человека с неизвестным временем
  /// рождения: её положение приблизительное (до нескольких градусов).
  final bool approximate;

  const SynastryAspect({
    required this.a,
    required this.b,
    required this.type,
    required this.deviation,
    required this.importance,
    required this.key,
    this.approximate = false,
  });

  bool get isSoft => type.angle.round() == 60 || type.angle.round() == 120;
  bool get isHard => type.angle.round() == 90 || type.angle.round() == 180;
  bool get isConjunction => !isSoft && !isHard;
}

class SynastryCategory {
  final String name;
  final double score; // 0..100
  final String text;

  /// false, если между картами нет ни одного аспекта этой сферы: тогда
  /// оценки нет, и в общий индекс сфера не входит.
  final bool hasData;

  /// Сколько аспектов учтено в этой сфере.
  final int aspectCount;

  const SynastryCategory(
    this.name,
    this.score,
    this.text, {
    this.hasData = true,
    this.aspectCount = 0,
  });
}

class SynastryResult {
  final List<SynastryCategory> categories;
  final int overall; // 5..98
  final String label;
  final List<SynastryAspect> strengths;
  final List<SynastryAspect> challenges;
  final List<SynastryAspect> all;

  /// Известно ли время рождения (а значит, есть ли Асцендент и MC) у каждого.
  final bool firstHasAngles;
  final bool secondHasAngles;

  const SynastryResult({
    required this.categories,
    required this.overall,
    required this.label,
    required this.strengths,
    required this.challenges,
    required this.all,
    required this.firstHasAngles,
    required this.secondHasAngles,
  });
}

/// Совместимость двух карт по аспектам между ними. Индекс гармонии — простая
/// прозрачная формула для развлечения, а не общепринятый астрологический
/// показатель: у профессиональной синастрии единого процента нет.
class SynastryService {
  static const _weights = {
    'Солнце': 1.0,
    'Луна': 1.0,
    'Меркурий': 0.8,
    'Венера': 1.0,
    'Марс': 0.9,
    'Юпитер': 0.7,
    'Сатурн': 0.8,
    'Уран': 0.4,
    'Нептун': 0.4,
    'Плутон': 0.5,
    'Асцендент': 0.8,
    'Середина неба (MC)': 0.5,
  };

  /// Пары планет, относящиеся к каждой сфере, и их вес.
  static const List<Map<String, double>> _categoryPairs = [
    // Эмоции
    {
      'Луна|Луна': 1.0,
      'Солнце|Луна': 1.0,
      'Луна|Венера': 1.0,
      'Луна|Марс': 0.6,
      'Луна|Нептун': 0.5,
      'Луна|Плутон': 0.5,
      'Луна|Асцендент': 0.6,
    },
    // Притяжение
    {
      'Венера|Марс': 1.2,
      'Солнце|Венера': 0.8,
      'Солнце|Марс': 0.6,
      'Венера|Венера': 0.6,
      'Марс|Марс': 0.5,
      'Венера|Плутон': 0.6,
      'Марс|Плутон': 0.5,
      'Венера|Асцендент': 0.7,
      'Марс|Асцендент': 0.5,
      'Солнце|Асцендент': 0.6,
    },
    // Общение
    {
      'Меркурий|Меркурий': 1.0,
      'Солнце|Меркурий': 0.8,
      'Луна|Меркурий': 0.8,
      'Меркурий|Венера': 0.8,
      'Меркурий|Марс': 0.6,
      'Меркурий|Юпитер': 0.6,
      'Меркурий|Сатурн': 0.5,
      'Меркурий|Уран': 0.4,
      'Меркурий|Нептун': 0.4,
    },
    // Опора и долгосрочность
    {
      'Солнце|Сатурн': 1.0,
      'Луна|Сатурн': 1.0,
      'Венера|Сатурн': 1.0,
      'Сатурн|Асцендент': 0.7,
      'Солнце|Солнце': 0.8,
      'Сатурн|Сатурн': 0.4,
      'Марс|Сатурн': 0.5,
    },
    // Рост и поддержка
    {
      'Солнце|Юпитер': 1.0,
      'Луна|Юпитер': 0.8,
      'Венера|Юпитер': 1.0,
      'Марс|Юпитер': 0.6,
      'Юпитер|Юпитер': 0.4,
      'Юпитер|Асцендент': 0.6,
    },
  ];

  /// Вклад каждой сферы в общий индекс (сумма равна 1).
  static const _categoryShare = [0.25, 0.20, 0.15, 0.25, 0.15];

  static bool _isAngle(PlanetPosition p) => p.emoji == 'ASC' || p.emoji == 'MC';

  static bool _isGenerational(PlanetPosition p) =>
      p.planetName == 'Уран' || p.planetName == 'Нептун' || p.planetName == 'Плутон';

  static double _tanh(double x) {
    final e = exp(2 * x);
    return (e - 1) / (e + 1);
  }

  /// Знак вклада аспекта: мягкие поддерживают, напряжённые мешают,
  /// соединение зависит от планет.
  static double _sign(SynastryAspect aspect) {
    if (aspect.type.angle.round() == 120) return 1.0;
    if (aspect.type.angle.round() == 60) return 0.7;
    if (aspect.isHard) return aspect.key == 'Венера|Марс' ? -0.1 : -0.6;
    if (aspect.key == 'Венера|Марс' || aspect.key == 'Марс|Юпитер') return 0.8;
    const heavy = {'Сатурн', 'Марс', 'Плутон'};
    return aspect.key.split('|').any((p) => heavy.contains(p)) ? 0.2 : 0.8;
  }

  static SynastryResult compute(NatalChart first, NatalChart second) {
    final pointsA = <PlanetPosition>[
      ...first.planets,
      if (first.ascendant != null) first.ascendant!,
      if (first.midheaven != null) first.midheaven!,
    ];
    final pointsB = <PlanetPosition>[
      ...second.planets,
      if (second.ascendant != null) second.ascendant!,
      if (second.midheaven != null) second.midheaven!,
    ];

    // Без времени рождения карта считается на полдень: Луна приблизительная.
    final approxA = !first.hasHouses;
    final approxB = !second.hasHouses;

    final found = <SynastryAspect>[];
    for (final pa in pointsA) {
      for (final pb in pointsB) {
        if (_isAngle(pa) && _isAngle(pb)) continue;
        if (_isGenerational(pa) && _isGenerational(pb)) continue;

        var diff = (pa.longitude - pb.longitude).abs();
        if (diff > 180) diff = 360 - diff;

        for (final type in aspectTypes) {
          // В синастрии орбисы берём чуть уже, чем в натальной карте.
          final orbMax = type.orb * 0.75;
          final deviation = (diff - type.angle).abs();
          if (deviation <= orbMax) {
            final wa = _weights[pa.planetName] ?? 0.5;
            final wb = _weights[pb.planetName] ?? 0.5;
            final approximate = (approxA && pa.planetName == 'Луна') ||
                (approxB && pb.planetName == 'Луна');
            found.add(SynastryAspect(
              a: pa,
              b: pb,
              type: type,
              deviation: deviation,
              // Приблизительные аспекты Луны вносят меньший вклад.
              importance: sqrt(wa * wb) * (1 - deviation / orbMax) * (approximate ? 0.6 : 1.0),
              key: synastryPairKey(pa.planetName, pb.planetName),
              approximate: approximate,
            ));
            break;
          }
        }
      }
    }
    found.sort((x, y) => y.importance.compareTo(x.importance));

    // Сферы совместимости.
    final categories = <SynastryCategory>[];
    var weightedSum = 0.0;
    var shareSum = 0.0;
    for (var i = 0; i < _categoryPairs.length; i++) {
      final pairs = _categoryPairs[i];
      final texts = synastryCategoryTexts[i];
      var raw = 0.0;
      var any = false;
      var count = 0;
      for (final aspect in found) {
        final weight = pairs[aspect.key];
        if (weight == null) continue;
        any = true;
        count++;
        raw += aspect.importance * weight * _sign(aspect);
      }
      final score = any ? 50 + 45 * _tanh(raw / 1.6) : 50.0;
      final text = !any
          ? texts.none
          : score >= 65
              ? texts.strong
              : score >= 40
                  ? texts.mixed
                  : texts.low;
      categories.add(SynastryCategory(texts.name, score, text, hasData: any, aspectCount: count));
      // Сфера без аспектов в общий индекс не входит (иначе она тянула бы его к 50).
      if (any) {
        weightedSum += score * _categoryShare[i];
        shareSum += _categoryShare[i];
      }
    }
    final overall = shareSum > 0 ? weightedSum / shareSum : 50.0;
    final percent = overall.round().clamp(5, 98).toInt();

    final significant = found.where((a) => a.importance >= 0.12).toList();
    final strengths = significant
        .where((a) => a.isSoft || (a.isConjunction && _sign(a) > 0.5))
        .take(6)
        .toList();
    final challenges = significant
        .where((a) => a.isHard || (a.isConjunction && _sign(a) <= 0.5))
        .take(6)
        .toList();

    return SynastryResult(
      categories: categories,
      overall: percent,
      label: synastryLabel(percent),
      strengths: strengths,
      challenges: challenges,
      all: found,
      firstHasAngles: first.hasHouses,
      secondHasAngles: second.hasHouses,
    );
  }
}
