import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../data/natal_interpretations.dart';
import '../data/natal_texts.dart';
import '../models/birth_profile.dart';
import '../services/natal_chart_service.dart';
import '../services/profiles_service.dart';
import '../theme/app_theme.dart';
import '../widgets/aspect_grid.dart';
import '../widgets/natal_wheel.dart';
import 'profile_edit_screen.dart';
import '../widgets/starfield_background.dart';

/// Натальная карта выбранного человека (профиля).
class NatalChartScreen extends StatefulWidget {
  final BirthProfile profile;
  final ProfilesService profiles;
  const NatalChartScreen({super.key, required this.profile, required this.profiles});

  @override
  State<NatalChartScreen> createState() => _NatalChartScreenState();
}

class _NatalChartScreenState extends State<NatalChartScreen> {
  late BirthProfile _profile;
  NatalChart? _chart;
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _profile = widget.profile;
    _calculate();
  }

  Future<void> _calculate() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final chart = await NatalChartService.calculate(
        localBirth: _profile.localBirth,
        place: _profile.place,
        system: _profile.houseSystem,
        timeKnown: _profile.timeKnown,
      );
      if (!mounted) return;
      setState(() => _chart = chart);
    } catch (e) {
      if (mounted) setState(() => _error = 'Не удалось рассчитать карту: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _edit() async {
    final updated = await Navigator.push<BirthProfile>(
      context,
      MaterialPageRoute(
        builder: (_) => ProfileEditScreen(profiles: widget.profiles, profile: _profile),
      ),
    );
    if (updated != null && mounted) {
      setState(() => _profile = updated);
      _calculate();
    }
  }

  String get _summary {
    final date = DateFormat('d MMMM y', 'ru').format(_profile.birthDate);
    final time = _profile.timeKnown
        ? '${_profile.hour.toString().padLeft(2, '0')}:${_profile.minute.toString().padLeft(2, '0')}'
        : 'время неизвестно';
    return '$date, $time\n${_profile.placeName}';
  }

  @override
  Widget build(BuildContext context) {
    return StarfieldBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Text(_profile.name, style: Theme.of(context).textTheme.titleLarge),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(),
            if (_isLoading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 40),
                child: Center(child: CircularProgressIndicator(color: AppColors.gold)),
              ),
            if (_error != null) ...[
              const SizedBox(height: 16),
              Text(_error!, style: const TextStyle(color: Colors.redAccent, fontSize: 13)),
            ],
            if (_chart != null && !_isLoading) ..._buildChart(_chart!),
          ],
        ),
      ),
    ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.gold.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Данные рождения', style: TextStyle(color: AppColors.textMuted, fontSize: 11)),
                const SizedBox(height: 3),
                Text(_summary, style: const TextStyle(color: AppColors.textWarm, fontSize: 13, height: 1.4)),
              ],
            ),
          ),
          TextButton(onPressed: _edit, child: const Text('Изменить')),
        ],
      ),
    );
  }

  String _signSummary(NatalChart chart, PlanetPosition p) {
    final uncertain = chart.uncertainSigns[p.planetName];
    return uncertain != null
        ? '${p.planetName}: $uncertain'
        : '${p.planetName} в знаке ${signGenitive[p.signIndex]}';
  }

  String _signLabel(PlanetPosition p) {
    final uncertain = _chart?.uncertainSigns[p.planetName];
    if (uncertain == null) return 'В знаке ${signGenitive[p.signIndex]}. ';
    return 'Знак зависит от времени рождения ($uncertain). Для полудня: в знаке ${signGenitive[p.signIndex]}. ';
  }

  /// Текст про преобладающую стихию; при ничьей описываются все лидеры.
  String _dominantText(List<int> leaders) {
    if (leaders.length == 1) return elementMeaning[leaders.first];
    final names = leaders.map((i) => elementNames[i]).join(' и ');
    final parts = leaders.map((i) {
      final text = elementMeaning[i];
      final cut = text.indexOf(': ');
      return '${elementNames[i]}: ${cut >= 0 ? text.substring(cut + 2) : text}';
    }).join(' ');
    return 'Поровну лидируют: $names. $parts';
  }

  String _modalityText(List<int> leaders) {
    if (leaders.length == 1) return modalityMeaning[leaders.first];
    final names = leaders.map((i) => modalityNames[i].toLowerCase()).join(' и ');
    final parts = leaders.map((i) {
      final text = modalityMeaning[i];
      final cut = text.indexOf(': ');
      return '${modalityNames[i]}: ${cut >= 0 ? text.substring(cut + 2) : text}';
    }).join(' ');
    return 'Поровну лидируют: $names. $parts';
  }

  List<Widget> _buildChart(NatalChart chart) {
    final sun = chart.planets[0];
    final moon = chart.planets[1];
    final asc = chart.ascendant;
    final mc = chart.midheaven;
    final maxCount = chart.elementCounts.reduce((a, b) => a > b ? a : b);
    // Если несколько стихий делят первое место, выделяем и описываем все.
    final dominantList = [
      for (var i = 0; i < 4; i++)
        if (chart.elementCounts[i] == maxCount) i,
    ];
    final uncertainText =
        chart.uncertainSigns.entries.map((e) => '${e.key} — ${e.value}').join('; ');
    final hasRetro = chart.planets.any((p) => p.retrograde) ||
        chart.extras.any((p) => p.retrograde);

    return [
      const SizedBox(height: 20),
      NatalWheel(chart: chart),
      const SizedBox(height: 20),

      // Главное в нескольких строках.
      Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          color: AppColors.gold.withOpacity(0.08),
          border: Border.all(color: AppColors.gold.withOpacity(0.3)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(_signSummary(chart, sun),
                style: const TextStyle(color: AppColors.goldBright, fontSize: 15)),
            const SizedBox(height: 4),
            Text(_signSummary(chart, moon),
                style: const TextStyle(color: AppColors.goldBright, fontSize: 15)),
            if (asc != null) ...[
              const SizedBox(height: 4),
              Text('Асцендент в знаке ${signGenitive[asc.signIndex]}',
                  style: const TextStyle(color: AppColors.goldBright, fontSize: 15)),
            ],
            const SizedBox(height: 8),
            Text(
              asc != null
                  ? 'Солнце — твоя суть, Луна — твои чувства, Асцендент — то, как тебя видят другие.'
                  : 'Солнце показывает, кто ты по сути, а Луна — что ты чувствуешь и в чём находишь покой.',
              style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
            ),
          ],
        ),
      ),

      if (chart.uncertainSigns.isNotEmpty) ...[
        const SizedBox(height: 10),
        Text(
          'Время рождения неизвестно, поэтому знак этих планет определяется неоднозначно: $uncertainText. Укажи время рождения, и карта станет точной.',
          style: const TextStyle(color: AppColors.textMuted, fontSize: 11, fontStyle: FontStyle.italic, height: 1.4),
        ),
      ],

      // Оси карты.
      if (asc != null && mc != null) ...[
        const SizedBox(height: 24),
        const Text('Оси карты', style: TextStyle(color: AppColors.goldBright, fontSize: 16)),
        const SizedBox(height: 12),
        _buildAngleCard(
          title: 'Асцендент (ASC)',
          point: asc,
          general: ascendantGeneral,
          specific: ascendantMeaning[asc.zodiacSign] ?? '',
        ),
        _buildAngleCard(
          title: 'Середина неба (MC)',
          point: mc,
          general: midheavenGeneral,
          specific: midheavenInSign[mc.signIndex],
        ),
        Text(
          'Десцендент (DSC) — ${NatalChartService.zodiacSigns[(asc.signIndex + 6) % 12]}, '
          'Imum Coeli (IC) — ${NatalChartService.zodiacSigns[(mc.signIndex + 6) % 12]}.',
          style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
        ),
      ],

      ..._buildKeyFeatures(chart),

      // Баланс стихий.
      const SizedBox(height: 24),
      const Text('Баланс стихий', style: TextStyle(color: AppColors.goldBright, fontSize: 16)),
      const SizedBox(height: 12),
      for (var i = 0; i < 4; i++)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(
            children: [
              SizedBox(width: 26, child: Text(elementEmoji[i])),
              SizedBox(
                width: 64,
                child: Text(elementNames[i],
                    style: const TextStyle(color: AppColors.textWarm, fontSize: 13)),
              ),
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: maxCount == 0 ? 0 : chart.elementCounts[i] / maxCount,
                    minHeight: 8,
                    backgroundColor: Colors.white.withOpacity(0.07),
                    valueColor: AlwaysStoppedAnimation(
                      dominantList.contains(i) ? AppColors.gold : AppColors.indigo,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Text('${chart.elementCounts[i]}',
                  style: const TextStyle(color: AppColors.textMuted, fontSize: 13)),
            ],
          ),
        ),
      const SizedBox(height: 4),
      Text(_dominantText(dominantList),
          style: const TextStyle(color: AppColors.textMuted, fontSize: 12, height: 1.4)),
      if (chart.uncertainSigns.isNotEmpty)
        const Padding(
          padding: EdgeInsets.only(top: 6),
          child: Text(
            'Баланс приблизительный: знак Луны (а иногда и Солнца) зависит от времени рождения.',
            style: TextStyle(color: AppColors.textMuted, fontSize: 11, fontStyle: FontStyle.italic),
          ),
        ),
      ..._buildModalities(chart),

      // Планеты.
      const SizedBox(height: 28),
      const Text('Планеты в знаках и домах',
          style: TextStyle(color: AppColors.goldBright, fontSize: 16)),
      const SizedBox(height: 12),
      ...chart.planets.map(_buildPlanetCard),
      const SizedBox(height: 4),
      const Text(generationalNote,
          style: TextStyle(color: AppColors.textMuted, fontSize: 11, fontStyle: FontStyle.italic)),
      if (hasRetro) ...[
        const SizedBox(height: 4),
        const Text(retrogradeNote,
            style: TextStyle(color: AppColors.textMuted, fontSize: 11, fontStyle: FontStyle.italic)),
      ],

      // Дополнительные точки.
      if (chart.extras.isNotEmpty || chart.warnings.isNotEmpty) ...[
        const SizedBox(height: 24),
        const Text('Дополнительные точки',
            style: TextStyle(color: AppColors.goldBright, fontSize: 16)),
        const SizedBox(height: 12),
        ...chart.extras.map(_buildExtraCard),
        for (final warning in chart.warnings)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              'Не удалось рассчитать — $warning',
              style: const TextStyle(color: AppColors.textMuted, fontSize: 11, fontStyle: FontStyle.italic),
            ),
          ),
      ],

      // Дома.
      if (chart.hasHouses) ...[
        const SizedBox(height: 24),
        Text('Дома (система: ${chart.houseSystemLabel})',
            style: const TextStyle(color: AppColors.goldBright, fontSize: 16)),
        if (chart.houseNote != null) ...[
          const SizedBox(height: 6),
          Text(chart.houseNote!,
              style: const TextStyle(color: AppColors.textMuted, fontSize: 11, fontStyle: FontStyle.italic)),
        ],
        const SizedBox(height: 12),
        for (var i = 0; i < 12; i++) _buildHouseRow(i, chart),
      ],

      // Аспекты.
      const SizedBox(height: 24),
      const Text('Аспекты', style: TextStyle(color: AppColors.goldBright, fontSize: 16)),
      const SizedBox(height: 6),
      const Text(
        'Аспекты — это углы между планетами и осями карты. Они показывают, как разные части твоей личности взаимодействуют друг с другом. Орбис — отклонение от точного угла: чем он меньше, тем сильнее аспект.',
        style: TextStyle(color: AppColors.textMuted, fontSize: 12, height: 1.4),
      ),
      const SizedBox(height: 12),
      _buildAspectLegend(),
      if (chart.aspects.isNotEmpty) ...[
        const SizedBox(height: 8),
        const Text('Таблица аспектов', style: TextStyle(color: AppColors.goldBright, fontSize: 14)),
        const SizedBox(height: 8),
        AspectGrid(chart: chart),
        const SizedBox(height: 18),
        const Text('Все аспекты', style: TextStyle(color: AppColors.goldBright, fontSize: 14)),
        const SizedBox(height: 8),
        ...chart.aspects.map(_buildAspectTile),
      ] else
        const Text('Заметных аспектов не найдено.',
            style: TextStyle(color: AppColors.textMuted, fontSize: 13)),

      const SizedBox(height: 20),
      Text(
        chart.hasHouses
            ? 'Положения рассчитаны по времени и месту рождения; точность асцендента и домов целиком зависит от точности введённого времени. Толкования носят развлекательный характер.'
            : 'Время рождения не указано, поэтому дома и асцендент не рассчитаны. Положение Луны приблизительное. Толкования носят развлекательный характер.',
        style: const TextStyle(color: AppColors.textMuted, fontSize: 11, fontStyle: FontStyle.italic),
      ),
      const SizedBox(height: 10),
      const Text(
        'Положения планет рассчитаны с помощью Swiss Ephemeris (Astrodienst AG, лицензия AGPL). Исходный код приложения: github.com/galimych/tarot-dnya',
        style: TextStyle(color: AppColors.textMuted, fontSize: 10),
      ),
      const SizedBox(height: 24),
    ];
  }

  Widget _card({required Widget child}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          color: Colors.white.withOpacity(0.03),
          border: Border.all(color: AppColors.gold.withOpacity(0.2)),
        ),
        child: child,
      ),
    );
  }

  Widget _buildAngleCard({
    required String title,
    required PlanetPosition point,
    required String general,
    required String specific,
  }) {
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(title, style: const TextStyle(color: AppColors.textWarm, fontSize: 15)),
              ),
              Text(
                '${point.zodiacSign} ${NatalChartService.formatDegrees(point.degreeInSign)}',
                style: const TextStyle(color: AppColors.goldBright, fontSize: 13),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(general, style: const TextStyle(color: AppColors.textWarm, fontSize: 12, height: 1.45)),
          const SizedBox(height: 6),
          Text(specific, style: const TextStyle(color: AppColors.textMuted, fontSize: 12, height: 1.45)),
        ],
      ),
    );
  }

  Widget _buildPlanetCard(PlanetPosition p) {
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(p.emoji, style: const TextStyle(fontSize: 20, color: AppColors.goldBright)),
              const SizedBox(width: 10),
              Expanded(
                child: Row(
                  children: [
                    Text(p.planetName, style: const TextStyle(color: AppColors.textWarm, fontSize: 15)),
                    if (p.retrograde) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppColors.indigo.withOpacity(0.3),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Text('ретроградна',
                            style: TextStyle(color: AppColors.textMuted, fontSize: 10)),
                      ),
                    ],
                  ],
                ),
              ),
              Text(
                '${p.zodiacSign} ${NatalChartService.formatDegrees(p.degreeInSign)}',
                style: const TextStyle(color: AppColors.goldBright, fontSize: 13),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(planetMeaning[p.planetName] ?? '',
              style: const TextStyle(color: AppColors.textMuted, fontSize: 11, height: 1.4, fontStyle: FontStyle.italic)),
          const SizedBox(height: 8),
          Text.rich(
            TextSpan(children: [
              TextSpan(
                text: _signLabel(p),
                style: const TextStyle(color: AppColors.goldBright),
              ),
              TextSpan(text: planetInSign[p.planetName]?[p.signIndex] ?? ''),
            ]),
            style: const TextStyle(color: AppColors.textWarm, fontSize: 12, height: 1.45),
          ),
          if (p.house > 0) ...[
            const SizedBox(height: 8),
            Text.rich(
              TextSpan(children: [
                TextSpan(
                  text: 'В ${p.house} доме (${houseThemes[p.house - 1]}). ',
                  style: const TextStyle(color: AppColors.goldBright),
                ),
                TextSpan(text: planetInHouse[p.planetName]?[p.house - 1] ?? ''),
              ]),
              style: const TextStyle(color: AppColors.textWarm, fontSize: 12, height: 1.45),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildExtraCard(PlanetPosition p) {
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Row(
                  children: [
                    Text(p.planetName, style: const TextStyle(color: AppColors.textWarm, fontSize: 15)),
                    if (p.retrograde) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppColors.indigo.withOpacity(0.3),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Text('ретроградна',
                            style: TextStyle(color: AppColors.textMuted, fontSize: 10)),
                      ),
                    ],
                  ],
                ),
              ),
              Text(
                '${p.zodiacSign} ${NatalChartService.formatDegrees(p.degreeInSign)}',
                style: const TextStyle(color: AppColors.goldBright, fontSize: 13),
              ),
            ],
          ),
          if (p.house > 0) ...[
            const SizedBox(height: 6),
            Text('В ${p.house} доме: ${houseThemes[p.house - 1]}.',
                style: const TextStyle(color: AppColors.goldBright, fontSize: 12, height: 1.4)),
          ],
          const SizedBox(height: 8),
          Text(extraMeaning[p.planetName] ?? '',
              style: const TextStyle(color: AppColors.textMuted, fontSize: 12, height: 1.45)),
          if (_extraSignText(p) != null) ...[
            const SizedBox(height: 6),
            Text(_extraSignText(p)!,
                style: const TextStyle(color: AppColors.textWarm, fontSize: 12, height: 1.45)),
          ],
        ],
      ),
    );
  }

  Widget _buildHouseRow(int index, NatalChart chart) {
    final cusp = chart.houseCusps![index];
    final signIndex = (cusp / 30).floor() % 12;
    final inHouse = chart.planets.where((p) => p.house == index + 1).map((p) => p.planetName).toList();

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.gold.withOpacity(0.15)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text('${index + 1} дом',
                      style: const TextStyle(color: AppColors.textWarm, fontSize: 13)),
                ),
                Text(
                  '${NatalChartService.zodiacSigns[signIndex]} ${NatalChartService.formatDegrees(cusp % 30)}',
                  style: const TextStyle(color: AppColors.goldBright, fontSize: 12),
                ),
              ],
            ),
            const SizedBox(height: 3),
            Text(houseThemes[index],
                style: const TextStyle(color: AppColors.textMuted, fontSize: 12, height: 1.4)),
            const SizedBox(height: 3),
            Text('Сфера проявляется ${houseCuspFlavor[signIndex]}.',
                style: const TextStyle(color: AppColors.textMuted, fontSize: 11, height: 1.4, fontStyle: FontStyle.italic)),
            if (inHouse.isNotEmpty) ...[
              const SizedBox(height: 3),
              Text('Здесь: ${inHouse.join(', ')}',
                  style: const TextStyle(color: AppColors.textWarm, fontSize: 12)),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildAspectTile(ChartAspect aspect) {
    // При неизвестном времени рождения Луна определена только приблизительно.
    final moonApprox = (aspect.a.planetName == 'Луна' || aspect.b.planetName == 'Луна') &&
        _chart != null &&
        !_chart!.hasHouses;
    final isTight = aspect.deviation < 1.0 && !moonApprox;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.gold.withOpacity(0.15)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                AspectSymbol(angle: aspect.type.angle, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${aspect.a.planetName} — ${aspect.type.name} — ${aspect.b.planetName}',
                    style: const TextStyle(color: AppColors.textWarm, fontSize: 13),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  'орбис ${NatalChartService.formatDegrees(aspect.deviation)}',
                  style: const TextStyle(color: AppColors.textMuted, fontSize: 10),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              aspectDescription(aspect.a.planetName, aspect.b.planetName, aspect.type.name),
              style: const TextStyle(color: AppColors.textMuted, fontSize: 12, height: 1.4),
            ),
            if (isTight) ...[
              const SizedBox(height: 4),
              const Text(
                'Точный аспект: его влияние выражено особенно сильно.',
                style: TextStyle(color: AppColors.goldBright, fontSize: 11, fontStyle: FontStyle.italic),
              ),
            ],
            if (moonApprox) ...[
              const SizedBox(height: 4),
              const Text(
                'Положение Луны приблизительное: время рождения неизвестно.',
                style: TextStyle(color: AppColors.textMuted, fontSize: 11, fontStyle: FontStyle.italic),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildAspectLegend() {
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final t in aspectTypes)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AspectSymbol(angle: t.angle, size: 22),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text.rich(
                      TextSpan(children: [
                        TextSpan(
                          text: '${t.name} (${t.angle.round()}°, орбис до ${t.orb.round()}°). ',
                          style: const TextStyle(color: AppColors.goldBright),
                        ),
                        TextSpan(text: aspectTypeLine[t.name] ?? ''),
                      ]),
                      style: const TextStyle(color: AppColors.textMuted, fontSize: 11, height: 1.4),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  String? _extraSignText(PlanetPosition p) {
    switch (p.planetName) {
      case 'Северный узел':
        return northNodeInSign[p.signIndex];
      case 'Южный узел':
        return southNodeInSign[p.signIndex];
      case 'Лилит':
        return lilithInSign[p.signIndex];
      case 'Хирон':
        return chironInSign[p.signIndex];
    }
    return null;
  }

  /// Модальности: кардинальные, фиксированные, мутабельные знаки.
  List<Widget> _buildModalities(NatalChart chart) {
    final counts = [0, 0, 0];
    for (final p in chart.planets) {
      counts[p.signIndex % 3]++;
    }
    final maxCount = counts.reduce((a, b) => a > b ? a : b);
    final dominantList = [
      for (var i = 0; i < 3; i++)
        if (counts[i] == maxCount) i,
    ];

    return [
      const SizedBox(height: 22),
      const Text('Модальности', style: TextStyle(color: AppColors.goldBright, fontSize: 16)),
      const SizedBox(height: 12),
      for (var i = 0; i < 3; i++)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(
            children: [
              SizedBox(
                width: 112,
                child: Text(modalityNames[i],
                    style: const TextStyle(color: AppColors.textWarm, fontSize: 13)),
              ),
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: maxCount == 0 ? 0 : counts[i] / maxCount,
                    minHeight: 8,
                    backgroundColor: Colors.white.withOpacity(0.07),
                    valueColor: AlwaysStoppedAnimation(
                      dominantList.contains(i) ? AppColors.gold : AppColors.indigo,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Text('${counts[i]}', style: const TextStyle(color: AppColors.textMuted, fontSize: 13)),
            ],
          ),
        ),
      const SizedBox(height: 4),
      Text(_modalityText(dominantList),
          style: const TextStyle(color: AppColors.textMuted, fontSize: 12, height: 1.4)),
    ];
  }

  Widget _keyItem(String title, String text) {
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(color: AppColors.goldBright, fontSize: 14)),
          const SizedBox(height: 6),
          Text(text, style: const TextStyle(color: AppColors.textWarm, fontSize: 12, height: 1.45)),
        ],
      ),
    );
  }

  /// Ключевые особенности: управитель асцендента и скопления планет.
  List<Widget> _buildKeyFeatures(NatalChart chart) {
    final items = <Widget>[];

    final asc = chart.ascendant;
    if (asc != null) {
      final rulers = signRulers[asc.signIndex];
      for (var i = 0; i < rulers.length; i++) {
        final found = chart.planets.where((p) => p.planetName == rulers[i]);
        if (found.isEmpty) continue;
        final ruler = found.first;
        final kind = rulers.length > 1 ? (i == 0 ? ' (традиционный)' : ' (современный)') : '';
        final where = ruler.house > 0
            ? ', в ${ruler.house} доме (${houseThemes[ruler.house - 1]})'
            : '';
        items.add(_keyItem(
          'Управитель асцендента$kind: ${ruler.planetName}',
          '${ruler.planetName} стоит в знаке ${signGenitive[ruler.signIndex]}$where. '
          'Это ключевая планета карты: сфера её дома показывает, куда направлена твоя жизненная энергия.',
        ));
      }
    }

    // Скопления: три и более планеты в одном знаке или в одном доме.
    final bySign = <int, List<PlanetPosition>>{};
    final byHouse = <int, List<PlanetPosition>>{};
    for (final p in chart.planets) {
      bySign.putIfAbsent(p.signIndex, () => []).add(p);
      if (p.house > 0) byHouse.putIfAbsent(p.house, () => []).add(p);
    }
    bySign.forEach((signIndex, list) {
      if (list.length >= 3) {
        items.add(_keyItem(
          'Скопление в знаке ${signGenitive[signIndex]}: ${list.map((p) => p.planetName).join(', ')}',
          'Несколько планет в одном знаке: черты этого знака выражены в тебе особенно сильно и окрашивают целые сферы жизни.',
        ));
      }
    });
    byHouse.forEach((house, list) {
      if (list.length >= 3) {
        items.add(_keyItem(
          'Скопление в $house доме: ${list.map((p) => p.planetName).join(', ')}',
          'Много планет в одном доме: сфера «${houseThemes[house - 1]}» одна из главных тем твоей жизни, сюда направлено много энергии.',
        ));
      }
    });

    if (items.isEmpty) return [];
    return [
      const SizedBox(height: 24),
      const Text('Ключевые особенности карты',
          style: TextStyle(color: AppColors.goldBright, fontSize: 16)),
      const SizedBox(height: 12),
      ...items,
    ];
  }
}
