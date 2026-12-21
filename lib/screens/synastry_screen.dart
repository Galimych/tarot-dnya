import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import '../data/app_links.dart';
import '../data/synastry_texts.dart';
import '../models/birth_profile.dart';
import '../services/natal_chart_service.dart';
import '../services/synastry_service.dart';
import '../theme/app_theme.dart';
import '../widgets/aspect_grid.dart';
import '../widgets/starfield_background.dart';

/// Совместимость двух людей: индекс гармонии по пяти сферам, сильные стороны
/// и то, что требует внимания.
class SynastryScreen extends StatefulWidget {
  final BirthProfile first;
  final BirthProfile second;
  const SynastryScreen({super.key, required this.first, required this.second});

  @override
  State<SynastryScreen> createState() => _SynastryScreenState();
}

class _SynastryScreenState extends State<SynastryScreen> {
  SynastryResult? _result;
  String? _error;
  bool _showAll = false;

  @override
  void initState() {
    super.initState();
    _compute();
  }

  Future<void> _compute() async {
    try {
      final chartA = await NatalChartService.calculate(
        localBirth: widget.first.localBirth,
        place: widget.first.place,
        system: widget.first.houseSystem,
        timeKnown: widget.first.timeKnown,
      );
      final chartB = await NatalChartService.calculate(
        localBirth: widget.second.localBirth,
        place: widget.second.place,
        system: widget.second.houseSystem,
        timeKnown: widget.second.timeKnown,
      );
      if (!mounted) return;
      setState(() => _result = SynastryService.compute(chartA, chartB));
    } catch (e) {
      if (mounted) setState(() => _error = 'Не удалось рассчитать совместимость: $e');
    }
  }

  String _shareText(SynastryResult r) {
    final best = [...r.categories]..sort((x, y) => y.score.compareTo(x.score));
    return 'Совместимость: ${widget.first.name} и ${widget.second.name} — ${r.overall}% (${r.label}).\n'
        'Сильнее всего: ${best.first.name.toLowerCase()} (${best.first.score.round()}%).\n'
        'Проверь свою пару в приложении «Таро дня»: $appStoreUrl';
  }

  Color _scoreColor(double score) {
    if (score >= 65) return AppColors.gold;
    if (score >= 40) return AppColors.indigo;
    return const Color(0xFFE88B8B);
  }

  @override
  Widget build(BuildContext context) {
    final result = _result;
    return StarfieldBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Text('${widget.first.name} и ${widget.second.name}',
            overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.titleLarge),
      ),
      body: _error != null
          ? Padding(
              padding: const EdgeInsets.all(24),
              child: Text(_error!, style: const TextStyle(color: Colors.redAccent, fontSize: 13)),
            )
          : result == null
              ? const Center(child: CircularProgressIndicator(color: AppColors.gold))
              : _buildContent(result),
    ),
    );
  }

  Widget _buildContent(SynastryResult r) {
    final shown = {...r.strengths, ...r.challenges};
    final remaining = r.all.where((a) => !shown.contains(a)).toList();
    final missingTime = <String>[
      if (!r.firstHasAngles) widget.first.name,
      if (!r.secondHasAngles) widget.second.name,
    ];
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Общий индекс.
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              color: AppColors.gold.withOpacity(0.08),
              border: Border.all(color: AppColors.gold.withOpacity(0.35)),
            ),
            child: Column(
              children: [
                Text('${widget.first.name}  ✦  ${widget.second.name}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: AppColors.textWarm, fontSize: 15)),
                const SizedBox(height: 10),
                Text('${r.overall}%',
                    style: const TextStyle(color: AppColors.goldBright, fontSize: 48, height: 1.1)),
                const SizedBox(height: 4),
                Text(r.label, style: const TextStyle(color: AppColors.goldBright, fontSize: 15)),
                const SizedBox(height: 10),
                const Text(
                  'Индекс гармонии — развлекательная оценка по аспектам между вашими картами, а не точный прогноз отношений.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.textMuted, fontSize: 11, height: 1.4),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () => Share.share(_shareText(r)),
              icon: const Icon(Icons.ios_share, size: 18),
              label: const Text('Поделиться результатом'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.goldBright,
                side: BorderSide(color: AppColors.gold.withOpacity(0.5)),
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
          ),

          // Сферы совместимости.
          const SizedBox(height: 26),
          const Text('Сферы совместимости',
              style: TextStyle(color: AppColors.goldBright, fontSize: 16)),
          const SizedBox(height: 12),
          for (final c in r.categories) _buildCategory(c),

          if (missingTime.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 4, bottom: 4),
              child: Text(
                'Время рождения неизвестно у: ${missingTime.join(', ')}. Асцендент и Середина неба этих карт не учитываются, а положение Луны приблизительное.',
                style: const TextStyle(color: AppColors.textMuted, fontSize: 11, fontStyle: FontStyle.italic),
              ),
            ),

          // Сильные стороны и трудности.
          if (r.strengths.isNotEmpty) ...[
            const SizedBox(height: 22),
            const Text('Сильные стороны', style: TextStyle(color: AppColors.goldBright, fontSize: 16)),
            const SizedBox(height: 12),
            for (final a in r.strengths) _buildAspect(a),
          ],
          if (r.challenges.isNotEmpty) ...[
            const SizedBox(height: 22),
            const Text('Что требует внимания', style: TextStyle(color: AppColors.goldBright, fontSize: 16)),
            const SizedBox(height: 12),
            for (final a in r.challenges) _buildAspect(a),
          ],
          if (r.strengths.isEmpty && r.challenges.isEmpty) ...[
            const SizedBox(height: 22),
            const Text(
              'Заметных связей между вашими картами немного: отношения будут складываться скорее по вашим решениям, чем по звёздному «сценарию».',
              style: TextStyle(color: AppColors.textMuted, fontSize: 13, height: 1.4),
            ),
          ],

          // Остальные аспекты: всё, что найдено между картами и не вошло в списки выше.
          if (remaining.isNotEmpty) ...[
            const SizedBox(height: 16),
            TextButton(
              onPressed: () => setState(() => _showAll = !_showAll),
              child: Text(_showAll
                  ? 'Скрыть остальные аспекты'
                  : 'Показать остальные аспекты (${remaining.length})'),
            ),
            if (_showAll) ...[for (final a in remaining) _buildAspect(a)],
          ],

          // Как считается.
          const SizedBox(height: 20),
          Text(
            'Как считается индекс. Между вашими картами найдено аспектов: ${r.all.length}. Мы распределяем их по пяти сферам. Мягкие аспекты (трин, секстиль) повышают оценку, напряжённые (квадрат, оппозиция) понижают, соединение зависит от планет. Чем точнее аспект и важнее планеты, тем сильнее его вклад. Планеты Уран, Нептун и Плутон между собой не учитываются: они общие для целых поколений.',
            style: TextStyle(color: AppColors.textMuted, fontSize: 11, height: 1.45),
          ),
          const SizedBox(height: 8),
          const Text(
            'Толкования носят развлекательный характер и не заменяют разговор между вами.',
            style: TextStyle(color: AppColors.textMuted, fontSize: 11, fontStyle: FontStyle.italic),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildCategory(SynastryCategory c) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(c.name, style: const TextStyle(color: AppColors.textWarm, fontSize: 14)),
              ),
              Text(c.hasData ? '${c.score.round()}%' : 'нет данных',
                  style: TextStyle(
                    color: c.hasData ? AppColors.goldBright : AppColors.textMuted,
                    fontSize: 13,
                  )),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: c.hasData ? (c.score / 100).clamp(0.0, 1.0).toDouble() : 0.0,
              minHeight: 8,
              backgroundColor: Colors.white.withOpacity(0.07),
              valueColor: AlwaysStoppedAnimation(_scoreColor(c.score)),
            ),
          ),
          const SizedBox(height: 6),
          Text(c.text, style: const TextStyle(color: AppColors.textMuted, fontSize: 12, height: 1.4)),
          if (c.hasData)
            Padding(
              padding: const EdgeInsets.only(top: 3),
              child: Text('Учтено аспектов: ${c.aspectCount}',
                  style: const TextStyle(color: AppColors.textMuted, fontSize: 10)),
            ),
        ],
      ),
    );
  }

  Widget _buildAspect(SynastryAspect a) {
    final tight = a.deviation < 1.0 && !a.approximate;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Container(
        width: double.infinity,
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
                AspectSymbol(angle: a.type.angle, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${a.a.planetName} (${widget.first.name}) — ${a.type.name} — ${a.b.planetName} (${widget.second.name})',
                    style: const TextStyle(color: AppColors.textWarm, fontSize: 13),
                  ),
                ),
                const SizedBox(width: 8),
                Text('орбис ${NatalChartService.formatDegrees(a.deviation)}',
                    style: const TextStyle(color: AppColors.textMuted, fontSize: 10)),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              synastryDescription(a.a.planetName, a.b.planetName, a.type.name),
              style: const TextStyle(color: AppColors.textMuted, fontSize: 12, height: 1.4),
            ),
            if (tight) ...[
              const SizedBox(height: 4),
              const Text('Точный аспект: влияние выражено особенно сильно.',
                  style: TextStyle(color: AppColors.goldBright, fontSize: 11, fontStyle: FontStyle.italic)),
            ],
            if (a.approximate) ...[
              const SizedBox(height: 4),
              const Text('Положение Луны приблизительное: время рождения неизвестно.',
                  style: TextStyle(color: AppColors.textMuted, fontSize: 11, fontStyle: FontStyle.italic)),
            ],
          ],
        ),
      ),
    );
  }
}
