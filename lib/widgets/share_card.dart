import 'dart:math';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/tarot_card.dart';
import '../theme/app_theme.dart';
import 'tarot_card_art.dart';

/// Открытка «Карта дня» для отправки друзьям: размер 360 x 450 (4:5),
/// при сохранении увеличивается в 3 раза (1080 x 1350).
class ShareCardView extends StatelessWidget {
  final TarotCard card;
  final DateTime date;

  const ShareCardView({super.key, required this.card, required this.date});

  static const double width = 360;
  static const double height = 450;

  @override
  Widget build(BuildContext context) {
    final dateText = DateFormat('d MMMM y', 'ru').format(date);
    return SizedBox(
      width: width,
      height: height,
      child: Stack(
        fit: StackFit.expand,
        children: [
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFF16093F), Color(0xFF0D0221), Color(0xFF1C0F30)],
              ),
            ),
          ),
          const CustomPaint(painter: _SkyPainter()),
          // Тонкая золотая рамка.
          Container(
            margin: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.gold.withOpacity(0.55), width: 1),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(26, 24, 26, 20),
            child: Column(
              children: [
                const Text(
                  'ТАРО ДНЯ',
                  style: TextStyle(
                    fontFamily: 'NunitoSans',
                    fontSize: 11,
                    letterSpacing: 4,
                    color: AppColors.gold,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  dateText,
                  style: const TextStyle(
                    fontFamily: 'NunitoSans',
                    fontSize: 11,
                    color: Color(0xFFB4A9D6),
                  ),
                ),
                const SizedBox(height: 12),
                TarotCardArt(number: card.number, width: 128),
                Expanded(
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          card.name,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontFamily: 'CormorantGaramond',
                            fontStyle: FontStyle.italic,
                            fontSize: 26,
                            color: AppColors.textWarm,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          '«${card.keyMessage}»',
                          textAlign: TextAlign.center,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontFamily: 'NunitoSans',
                            fontSize: 12.5,
                            height: 1.4,
                            color: Color(0xFFB4A9D6),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Container(height: 1, color: AppColors.gold.withOpacity(0.4)),
                const SizedBox(height: 8),
                const Text(
                  'Таро дня: карта дня и натальная карта',
                  style: TextStyle(fontFamily: 'NunitoSans', fontSize: 10.5, color: Color(0xFFB4A9D6)),
                ),
                const SizedBox(height: 2),
                const Text(
                  'Ищи в RuStore',
                  style: TextStyle(fontFamily: 'NunitoSans', fontSize: 10.5, color: AppColors.goldBright),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Неподвижное звёздное небо для открытки.
class _SkyPainter extends CustomPainter {
  const _SkyPainter();

  @override
  void paint(Canvas canvas, Size size) {
    void nebula(Offset center, double radius, Color color) {
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..shader = RadialGradient(colors: [color, color.withOpacity(0.0)])
              .createShader(Rect.fromCircle(center: center, radius: radius)),
      );
    }

    nebula(Offset(size.width * 0.1, size.height * 0.2), size.width * 0.9,
        const Color(0xFF4A2A9A).withOpacity(0.32));
    nebula(Offset(size.width * 0.95, size.height * 0.6), size.width * 0.8,
        const Color(0xFF2E1A6E).withOpacity(0.30));
    nebula(Offset(size.width * 0.4, size.height * 1.0), size.width * 0.9,
        const Color(0xFF9A6A1A).withOpacity(0.18));

    final random = Random(11);
    for (var i = 0; i < 70; i++) {
      final center = Offset(random.nextDouble() * size.width, random.nextDouble() * size.height);
      final radius = 0.4 + random.nextDouble() * 1.0;
      final alpha = 0.2 + random.nextDouble() * 0.6;
      // Не рисуем звёзды за шапкой и за текстом: надписи должны читаться чисто.
      if (center.dy < 64 || center.dy > 318) continue;
      if (radius > 1.1) {
        canvas.drawCircle(
          center,
          radius * 2.4,
          Paint()..color = const Color(0xFFF4C430).withOpacity(alpha * 0.10),
        );
      }
      canvas.drawCircle(center, radius, Paint()..color = Colors.white.withOpacity(alpha));
    }
  }

  @override
  bool shouldRepaint(covariant _SkyPainter oldDelegate) => false;
}
