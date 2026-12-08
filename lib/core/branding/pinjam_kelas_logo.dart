import 'package:flutter/material.dart';

/// Ikon logo orisinal PinjamKelas yang selaras dengan
/// `assets/branding/pinjam_kelas_icon.svg`.
class PinjamKelasLogoIcon extends StatelessWidget {
  const PinjamKelasLogoIcon({
    super.key,
    this.size = 32,
  });

  final double size;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Logo PinjamKelas',
      image: true,
      child: SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          painter: _PinjamKelasIconPainter(),
        ),
      ),
    );
  }
}

/// Versi logo dengan teks (wordmark) yang selaras dengan
/// `assets/branding/pinjam_kelas_wordmark.svg`.
class PinjamKelasWordmark extends StatelessWidget {
  const PinjamKelasWordmark({
    super.key,
    this.iconSize = 36,
    this.showSubtitle = true,
  });

  final double iconSize;
  final bool showSubtitle;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        PinjamKelasLogoIcon(size: iconSize),
        const SizedBox(width: 10),
        Flexible(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: 'Pinjam',
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: colorScheme.onSurface,
                        letterSpacing: -0.3,
                      ),
                    ),
                    TextSpan(
                      text: 'Kelas',
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: colorScheme.primary,
                        letterSpacing: -0.3,
                      ),
                    ),
                  ],
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              if (showSubtitle)
                Text(
                  'Inventaris & Peminjaman',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.labelSmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _PinjamKelasIconPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 128.0;
    canvas.save();
    canvas.scale(s, s);

    // Squircle background
    final bgRect = RRect.fromRectAndRadius(
      const Rect.fromLTWH(6, 6, 116, 116),
      const Radius.circular(28),
    );
    final bgPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF3552B8), Color(0xFF1E347D)],
      ).createShader(const Rect.fromLTWH(6, 6, 116, 116));
    canvas.drawRRect(bgRect, bgPaint);

    // Subtle inner rim
    final rimPaint = Paint()
      ..color = const Color(0x29FFFFFF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(8, 8, 112, 112),
        const Radius.circular(26),
      ),
      rimPaint,
    );

    // Classroom card
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(28, 30, 52, 44),
        const Radius.circular(10),
      ),
      Paint()..color = Colors.white,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(38, 42, 22, 5),
        const Radius.circular(2.5),
      ),
      Paint()..color = const Color(0xFF2B4499),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(38, 53, 32, 5),
        const Radius.circular(2.5),
      ),
      Paint()..color = const Color(0xFF94A3B8),
    );

    // Borrow & return teal badge
    const badgeCenter = Offset(84, 84);
    final badgeFill = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF2DD4BF), Color(0xFF0F8B8D)],
      ).createShader(const Rect.fromLTWH(62, 62, 44, 44));
    canvas.drawCircle(badgeCenter, 22, badgeFill);
    canvas.drawCircle(
      badgeCenter,
      22,
      Paint()
        ..color = const Color(0xFF1E347D)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4,
    );

    // Swap arrows
    final arrowPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final topArrow = Path()
      ..moveTo(76, 80)
      ..lineTo(91, 80)
      ..lineTo(87, 76);
    canvas.drawPath(topArrow, arrowPaint);

    final bottomArrow = Path()
      ..moveTo(92, 88)
      ..lineTo(77, 88)
      ..lineTo(81, 92);
    canvas.drawPath(bottomArrow, arrowPaint);

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
