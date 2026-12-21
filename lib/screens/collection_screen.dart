import 'package:flutter/material.dart';
import '../data/cards_data.dart';
import '../models/tarot_card.dart';
import '../services/storage_service.dart';
import '../theme/app_theme.dart';
import '../widgets/tarot_card_art.dart';
import '../widgets/starfield_background.dart';

class CollectionScreen extends StatelessWidget {
  final StorageService storage;
  const CollectionScreen({super.key, required this.storage});

  @override
  Widget build(BuildContext context) {
    final discovered = storage.getDiscoveredCardNumbers();
    final total = allCards.length;
    final openedCount = discovered.length;
    final progress = total == 0 ? 0.0 : openedCount / total;

    return StarfieldBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Text('Коллекция', style: Theme.of(context).textTheme.titleLarge),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Открыто $openedCount из $total карт',
                      style: const TextStyle(color: AppColors.textWarm, fontSize: 14),
                    ),
                    Text(
                      '${(progress * 100).round()}%',
                      style: const TextStyle(color: AppColors.goldBright, fontSize: 14),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 8,
                    backgroundColor: Colors.white.withOpacity(0.08),
                    valueColor: const AlwaysStoppedAnimation(AppColors.gold),
                  ),
                ),
                if (openedCount == total) ...[
                  const SizedBox(height: 12),
                  const Text(
                    '✨ Ты собрал всю колоду!',
                    style: TextStyle(color: AppColors.goldBright, fontSize: 13, fontStyle: FontStyle.italic),
                  ),
                ],
              ],
            ),
          ),
          Expanded(
            child: GridView.builder(
              padding: const EdgeInsets.all(16),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 4,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 0.5674,
              ),
              itemCount: allCards.length,
              itemBuilder: (context, index) {
                final card = allCards[index];
                final isOpen = discovered.contains(card.number);
                return GestureDetector(
                  onTap: isOpen ? () => _showCard(context, card) : null,
                  child: _CollectionCell(number: card.number, isOpen: isOpen),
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

class _CollectionCell extends StatelessWidget {
  final int number;
  final bool isOpen;
  const _CollectionCell({required this.number, required this.isOpen});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        if (isOpen) {
          return TarotCardArt(number: number, width: width, glow: false);
        }
        return Stack(
          alignment: Alignment.center,
          children: [
            Opacity(opacity: 0.28, child: CardBackArt(width: width, pulse: 0)),
            Text(
              '?',
              style: TextStyle(color: AppColors.goldBright.withOpacity(0.75), fontSize: 22),
            ),
          ],
        );
      },
    );
  }
}

/// Открытая карта крупным планом: иллюстрация, название и главное послание.
void _showCard(BuildContext context, TarotCard card) {
  showDialog<void>(
    context: context,
    builder: (_) => Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(24),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TarotCardArt(number: card.number, width: 230),
            const SizedBox(height: 16),
            Text(
              card.name,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 8),
            Text(
              card.keyMessage,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.textMuted, fontSize: 13, height: 1.4),
            ),
          ],
        ),
      ),
    ),
  );
}
