import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/tarot_card.dart';
import '../services/sound_service.dart';
import 'tarot_card_art.dart';

/// Карта, которая переворачивается от рубашки к лицевой стороне.
/// [isRevealed] управляет состоянием снаружи, [onTap] вызывается при нажатии
/// на закрытую карту.
class FlipCardWidget extends StatefulWidget {
  final TarotCard card;
  final bool isRevealed;
  final VoidCallback onTap;

  const FlipCardWidget({
    super.key,
    required this.card,
    required this.isRevealed,
    required this.onTap,
  });

  @override
  State<FlipCardWidget> createState() => _FlipCardWidgetState();
}

class _FlipCardWidgetState extends State<FlipCardWidget> with TickerProviderStateMixin {
  late final AnimationController _controller;
  late final AnimationController _idle;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    if (widget.isRevealed) _controller.value = 1;
    // Мягкое «парение» и дыхание свечения: приглашает нажать на карту.
    _idle = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2800),
    )..repeat(reverse: true);
  }

  @override
  void didUpdateWidget(covariant FlipCardWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isRevealed && !oldWidget.isRevealed) {
      HapticFeedback.mediumImpact();
      SoundService.instance.playFlip();
      Future.delayed(const Duration(milliseconds: 420), SoundService.instance.playChime);
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _idle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Размер карты подстраивается под высоту экрана: на главном экране под
    // картой должны поместиться название, послание и кнопки.
    final size = MediaQuery.of(context).size;
    final width = max(150.0, min(min(size.width * 0.6, size.height * 0.4 * kCardAspect), 250.0));
    return GestureDetector(
      onTap: widget.isRevealed ? null : widget.onTap,
      child: AnimatedBuilder(
        animation: Listenable.merge([_controller, _idle]),
        builder: (context, child) {
          final t = Curves.easeInOutCubic.transform(_controller.value);
          final angle = t * pi;
          final showFront = angle > pi / 2;
          // «Пружинка»: в середине переворота карта слегка вырастает.
          final pop = 1 + 0.07 * sin(t * pi);
          final float = sin(_idle.value * pi) * 6 - 3;
          return Transform.translate(
            offset: Offset(0, float),
            child: Transform.scale(
              scale: pop,
              child: Transform(
                alignment: Alignment.center,
                transform: Matrix4.identity()
                  ..setEntry(3, 2, 0.0012)
                  ..rotateY(angle),
                child: showFront
                    ? Transform(
                        alignment: Alignment.center,
                        transform: Matrix4.identity()..rotateY(pi),
                        child: TarotCardArt(number: widget.card.number, width: width),
                      )
                    : CardBackArt(width: width, pulse: _idle.value),
              ),
            ),
          );
        },
      ),
    );
  }
}
