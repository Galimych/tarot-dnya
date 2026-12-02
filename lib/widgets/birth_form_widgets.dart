import 'package:flutter/material.dart';
import '../data/cities_data.dart';
import '../services/natal_chart_service.dart';
import '../theme/app_theme.dart';

class FieldTile extends StatelessWidget {
  final String label;
  final String value;
  final VoidCallback? onTap;
  const FieldTile({required this.label, required this.value, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.gold.withOpacity(enabled ? 0.3 : 0.12)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: const TextStyle(color: AppColors.textMuted, fontSize: 13)),
            Flexible(
              child: Text(
                value,
                textAlign: TextAlign.right,
                style: TextStyle(
                  color: enabled ? AppColors.textWarm : AppColors.textMuted,
                  fontSize: 13,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Окно выбора места рождения: поиск по встроенному списку городов
/// или ввод собственных координат.
class CityPickerSheet extends StatefulWidget {
  const CityPickerSheet();

  @override
  State<CityPickerSheet> createState() => _CityPickerSheetState();
}

class _CityPickerSheetState extends State<CityPickerSheet> {
  String _query = '';

  String _norm(String s) => s.toLowerCase().replaceAll('ё', 'е');

  Future<void> _enterManually() async {
    final latController = TextEditingController();
    final lonController = TextEditingController();

    final result = await showDialog<BirthPlace>(
      context: context,
      builder: (dialogContext) {
        String? error;
        return StatefulBuilder(
          builder: (context, setDialogState) => AlertDialog(
            backgroundColor: AppColors.bgMid,
            title: const Text('Свои координаты',
                style: TextStyle(color: AppColors.textWarm, fontSize: 16)),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Координаты можно узнать на карте: зажми точку и скопируй числа. Север и восток — плюс, юг и запад — минус.',
                  style: TextStyle(color: AppColors.textMuted, fontSize: 12),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: latController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
                  style: const TextStyle(color: AppColors.textWarm),
                  decoration: const InputDecoration(labelText: 'Широта (например, 55.75)'),
                ),
                TextField(
                  controller: lonController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
                  style: const TextStyle(color: AppColors.textWarm),
                  decoration: const InputDecoration(labelText: 'Долгота (например, 37.62)'),
                ),
                if (error != null) ...[
                  const SizedBox(height: 8),
                  Text(error!, style: const TextStyle(color: Colors.redAccent, fontSize: 12)),
                ],
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('Отмена'),
              ),
              TextButton(
                onPressed: () {
                  final lat = double.tryParse(latController.text.trim().replaceAll(',', '.'));
                  final lon = double.tryParse(lonController.text.trim().replaceAll(',', '.'));
                  if (lat == null || lon == null || lat.abs() > 90 || lon.abs() > 180) {
                    setDialogState(() => error =
                        'Проверь числа: широта от -90 до 90, долгота от -180 до 180.');
                    return;
                  }
                  Navigator.pop(
                    dialogContext,
                    BirthPlace(
                      name: 'Координаты ${lat.toStringAsFixed(2)}, ${lon.toStringAsFixed(2)}',
                      latitude: lat,
                      longitude: lon,
                      timeZoneId: null,
                      fallbackOffset: 0,
                    ),
                  );
                },
                child: const Text('Готово'),
              ),
            ],
          ),
        );
      },
    );

    if (result != null && mounted) Navigator.pop(context, result);
  }

  @override
  Widget build(BuildContext context) {
    final q = _norm(_query.trim());
    final filtered = q.isEmpty
        ? cities
        : cities.where((c) => _norm(c.name).contains(q) || _norm(c.country).contains(q)).toList();

    return SizedBox(
      height: MediaQuery.of(context).size.height * 0.85,
      child: Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: TextField(
                autofocus: false,
                style: const TextStyle(color: AppColors.textWarm),
                decoration: const InputDecoration(
                  hintText: 'Найти город',
                  prefixIcon: Icon(Icons.search, color: AppColors.textMuted),
                ),
                onChanged: (value) => setState(() => _query = value),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.edit_location_alt_outlined, color: AppColors.goldBright),
              title: const Text('Моего города нет — ввести координаты',
                  style: TextStyle(color: AppColors.goldBright, fontSize: 14)),
              onTap: _enterManually,
            ),
            const Divider(height: 1),
            Expanded(
              child: filtered.isEmpty
                  ? const Center(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: Text(
                          'Такого города нет в списке. Нажми «Моего города нет» и введи координаты.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: AppColors.textMuted, fontSize: 13),
                        ),
                      ),
                    )
                  : ListView.builder(
                      itemCount: filtered.length,
                      itemBuilder: (context, index) {
                        final city = filtered[index];
                        return ListTile(
                          title: Text(city.name, style: const TextStyle(color: AppColors.textWarm)),
                          subtitle: Text(city.country,
                              style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
                          onTap: () => Navigator.pop(
                            context,
                            BirthPlace(
                              name: '${city.name}, ${city.country}',
                              latitude: city.lat,
                              longitude: city.lon,
                              timeZoneId: city.tz,
                              fallbackOffset: city.offset,
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
