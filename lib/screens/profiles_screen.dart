import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/birth_profile.dart';
import '../services/profiles_service.dart';
import '../theme/app_theme.dart';
import 'natal_chart_screen.dart';
import 'profile_edit_screen.dart';
import 'synastry_screen.dart';
import '../widgets/starfield_background.dart';

/// Список людей: у каждого своя натальная карта, любых двоих можно сравнить.
class ProfilesScreen extends StatefulWidget {
  const ProfilesScreen({super.key});

  @override
  State<ProfilesScreen> createState() => _ProfilesScreenState();
}

class _ProfilesScreenState extends State<ProfilesScreen> {
  ProfilesService? _service;
  List<BirthProfile> _profiles = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final service = await ProfilesService.load();
    if (!mounted) return;
    setState(() {
      _service = service;
      _profiles = service.getAll();
    });
  }

  void _refresh() {
    final service = _service;
    if (service == null) return;
    setState(() => _profiles = service.getAll());
  }

  Future<void> _add() async {
    final service = _service;
    if (service == null) return;
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ProfileEditScreen(profiles: service, isFirst: _profiles.isEmpty),
      ),
    );
    _refresh();
  }

  Future<void> _open(BirthProfile profile) async {
    final service = _service;
    if (service == null) return;
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => NatalChartScreen(profile: profile, profiles: service)),
    );
    _refresh();
  }

  Future<void> _edit(BirthProfile profile) async {
    final service = _service;
    if (service == null) return;
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => ProfileEditScreen(profiles: service, profile: profile)),
    );
    _refresh();
  }

  Future<void> _delete(BirthProfile profile) async {
    final service = _service;
    if (service == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.bgMid,
        title: Text('Удалить «${profile.name}»?',
            style: const TextStyle(color: AppColors.textWarm, fontSize: 16)),
        content: const Text('Данные этого человека будут удалены с телефона.',
            style: TextStyle(color: AppColors.textMuted, fontSize: 13)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Отмена')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Удалить')),
        ],
      ),
    );
    if (confirmed == true) {
      await service.delete(profile.id);
      _refresh();
    }
  }

  Future<void> _compare(BirthProfile first) async {
    final others = _profiles.where((p) => p.id != first.id).toList();
    if (others.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Добавь ещё одного человека, чтобы сравнить')),
      );
      return;
    }
    final second = await showModalBottomSheet<BirthProfile>(
      context: context,
      backgroundColor: AppColors.bgMid,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text('Сравнить ${first.name} с…',
                    style: const TextStyle(color: AppColors.goldBright, fontSize: 15)),
              ),
            ),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                children: [
                  for (final p in others)
                    ListTile(
                      title: Text(p.name, style: const TextStyle(color: AppColors.textWarm)),
                      subtitle: Text(
                        DateFormat('d MMMM y', 'ru').format(p.birthDate),
                        style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
                      ),
                      onTap: () => Navigator.pop(sheetContext, p),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
    if (second != null && mounted) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => SynastryScreen(first: first, second: second)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final service = _service;
    return StarfieldBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Text('Люди и карты', style: Theme.of(context).textTheme.titleLarge),
      ),
      floatingActionButton: service == null
          ? null
          : FloatingActionButton.extended(
              onPressed: _add,
              backgroundColor: AppColors.gold,
              foregroundColor: AppColors.bgDark,
              icon: const Icon(Icons.person_add_alt_1),
              label: Text(_profiles.isEmpty ? 'Добавить себя' : 'Добавить человека'),
            ),
      body: service == null
          ? const Center(child: CircularProgressIndicator(color: AppColors.gold))
          : _profiles.isEmpty
              ? _buildEmpty()
              : ListView(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 90),
                  children: [
                    const Text(
                      'Добавь себя и близких: у каждого будет своя натальная карта, а любых двоих можно сравнить на совместимость. Все данные хранятся только на этом телефоне.',
                      style: TextStyle(color: AppColors.textMuted, fontSize: 12, height: 1.4),
                    ),
                    const SizedBox(height: 14),
                    for (final p in _profiles) _buildCard(p, service.myId == p.id),
                  ],
                ),
    ),
    );
  }

  Widget _buildEmpty() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: const [
            Icon(Icons.auto_awesome, color: AppColors.goldBright, size: 40),
            SizedBox(height: 16),
            Text(
              'Здесь будут твои натальные карты и карты близких людей.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textWarm, fontSize: 15),
            ),
            SizedBox(height: 8),
            Text(
              'Начни с себя, потом добавь партнёра или друга и узнай вашу совместимость.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textMuted, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCard(BirthProfile p, bool isMe) {
    final initial = p.name.isEmpty ? '?' : p.name.substring(0, 1).toUpperCase();
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => _open(p),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            color: Colors.white.withOpacity(0.03),
            border: Border.all(color: AppColors.gold.withOpacity(0.25)),
          ),
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: AppColors.gold.withOpacity(0.18),
                child: Text(initial, style: const TextStyle(color: AppColors.goldBright)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(p.name,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(color: AppColors.textWarm, fontSize: 15)),
                        ),
                        if (isMe) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppColors.indigo.withOpacity(0.3),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Text('это я',
                                style: TextStyle(color: AppColors.textMuted, fontSize: 10)),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      DateFormat('d MMMM y', 'ru').format(p.birthDate),
                      style: const TextStyle(color: AppColors.textMuted, fontSize: 11),
                    ),
                    Text(
                      p.placeName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: AppColors.textMuted, fontSize: 11),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Совместимость',
                icon: const Icon(Icons.favorite_border, color: AppColors.goldBright, size: 22),
                onPressed: () => _compare(p),
              ),
              PopupMenuButton<String>(
                color: AppColors.bgMid,
                icon: const Icon(Icons.more_vert, color: AppColors.textMuted, size: 20),
                onSelected: (value) {
                  if (value == 'edit') _edit(p);
                  if (value == 'delete') _delete(p);
                },
                itemBuilder: (context) => const [
                  PopupMenuItem(value: 'edit', child: Text('Изменить')),
                  PopupMenuItem(value: 'delete', child: Text('Удалить')),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
