import 'dart:math';
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Живой фон: мягкие туманности и мерцающие звёзды за содержимым экрана.
class StarfieldBackground extends StatefulWidget {
  final Widget child;
  const StarfieldBackground({super.key, required this.child});

  @override
  State<StarfieldBackground> createState() => _StarfieldBackgroundState();
}

class _Star {
  final double x;
  final double y;
  final double radius;
  final double phase;
  final double speed;
  const _Star(this.x, this.y, this.radius, this.phase, this.speed);
}

class _StarfieldBackgroundState extends State<StarfieldBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final List<_Star> _stars;

  @override
  void initState() {
    super.initState();
    final random = Random(7);
    _stars = List.generate(
      60,
      (_) => _Star(
        random.nextDouble(),
        random.nextDouble(),
        0.4 + random.nextDouble() * 1.0,
        random.nextDouble() * pi * 2,
        1 + random.nextInt(3).toDouble(),
      ),
    );
    _controller = AnimationController(vsync: this, duration: const Duration(seconds: 12))..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        const ColoredBox(color: AppColors.bgDark),
        Positioned.fill(
          child: IgnorePointer(
            child: RepaintBoundary(
              child: AnimatedBuilder(
                animation: _controller,
                builder: (context, child) => CustomPaint(
                  painter: _StarfieldPainter(_stars, _controller.value),
                ),
              ),
            ),
          ),
        ),
        widget.child,
      ],
    );
  }
}

class _StarfieldPainter extends CustomPainter {
  final List<_Star> stars;
  final double t;
  _StarfieldPainter(this.stars, this.t);

  @override
  void paint(Canvas canvas, Size size) {
    // Туманности: большие мягкие радиальные пятна.
    void nebula(Offset center, double radius, Color color) {
      final paint = Paint()
        ..shader = RadialGradient(
          colors: [color, color.withOpacity(0.0)],
        ).createShader(Rect.fromCircle(center: center, radius: radius));
      canvas.drawCircle(center, radius, paint);
    }

    nebula(Offset(size.width * 0.15, size.height * 0.18), size.width * 0.9,
        const Color(0xFF4A2A9A).withOpacity(0.32));
    nebula(Offset(size.width * 0.95, size.height * 0.55), size.width * 0.8,
        const Color(0xFF2E1A6E).withOpacity(0.30));
    nebula(Offset(size.width * 0.35, size.height * 1.0), size.width * 0.9,
        const Color(0xFF9A6A1A).withOpacity(0.16));

    // Звёзды: мерцают с разной скоростью и фазой.
    for (final s in stars) {
      final twinkle = 0.5 + 0.5 * sin(t * pi * 2 * s.speed + s.phase);
      final alpha = 0.12 + 0.6 * twinkle;
      final center = Offset(s.x * size.width, s.y * size.height);
      if (s.radius > 1.15) {
        canvas.drawCircle(
          center,
          s.radius * 2.4,
          Paint()..color = const Color(0xFFF4C430).withOpacity(alpha * 0.10),
        );
      }
      canvas.drawCircle(
        center,
        s.radius,
        Paint()..color = Colors.white.withOpacity(alpha),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _StarfieldPainter old) => old.t != t;
}
