import 'dart:math';
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Соотношение сторон карты (ширина / высота): 480 x 846.
const double kCardAspect = 480 / 846;

/// Файл с иллюстрацией карты по её номеру 0..77.
String cardAsset(int number) => 'assets/cards/c${number.toString().padLeft(2, '0')}.webp';

/// Иллюстрация карты в золотой рамке со свечением.
///
/// Иллюстрации: колода Райдера-Уэйта-Смит (Памела Колман Смит, 1909),
/// общественное достояние; сканы с сайта steve-p.org.
class TarotCardArt extends StatelessWidget {
  final int number;
  final double width;
  final bool glow;

  const TarotCardArt({
    super.key,
    required this.number,
    this.width = 200,
    this.glow = true,
  });

  @override
  Widget build(BuildContext context) {
    final dpr = MediaQuery.of(context).devicePixelRatio;
    final decodeWidth = min(480, (width * dpr).ceil());
    return _FramedCard(
      width: width,
      glowOpacity: glow ? 0.35 : 0.0,
      child: Image.asset(
        cardAsset(number),
        fit: BoxFit.cover,
        cacheWidth: decodeWidth,
        errorBuilder: (context, error, stack) => Container(
          color: AppColors.cardGradientTop,
          alignment: Alignment.center,
          child: Text(
            '$number',
            style: const TextStyle(color: AppColors.goldBright, fontSize: 24),
          ),
        ),
      ),
    );
  }
}

/// Рубашка карты. [pulse] (0..1) меняет силу свечения для «дыхания».
class CardBackArt extends StatelessWidget {
  final double width;
  final double pulse;

  const CardBackArt({super.key, required this.width, this.pulse = 0.5});

  @override
  Widget build(BuildContext context) {
    final dpr = MediaQuery.of(context).devicePixelRatio;
    final decodeWidth = min(480, (width * dpr).ceil());
    return _FramedCard(
      width: width,
      glowOpacity: 0.2 + 0.25 * pulse,
      child: Image.asset(
        'assets/cards/back.webp',
        fit: BoxFit.cover,
        cacheWidth: decodeWidth,
        errorBuilder: (context, error, stack) => Container(
          color: AppColors.cardGradientTop,
          alignment: Alignment.center,
          child: const Icon(Icons.star, color: AppColors.goldBright, size: 36),
        ),
      ),
    );
  }
}

class _FramedCard extends StatelessWidget {
  final double width;
  final double glowOpacity;
  final Widget child;

  const _FramedCard({
    required this.width,
    required this.glowOpacity,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final height = width / kCardAspect;
    final radius = BorderRadius.circular(width * 0.05 + 2);
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: [
          if (glowOpacity > 0)
            BoxShadow(
              color: AppColors.gold.withOpacity(glowOpacity),
              blurRadius: 30,
              spreadRadius: 2,
            ),
          BoxShadow(
            color: Colors.black.withOpacity(0.45),
            blurRadius: 14,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: Stack(
          fit: StackFit.expand,
          children: [
            child,
            // Лёгкий блик, как на глянцевой карте.
            IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Colors.white.withOpacity(0.16),
                      Colors.transparent,
                      Colors.transparent,
                    ],
                    stops: const [0.0, 0.35, 1.0],
                  ),
                ),
              ),
            ),
            // Золотая рамка.
            IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: radius,
                  border: Border.all(color: AppColors.gold, width: width > 120 ? 2 : 1),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
