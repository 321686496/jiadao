import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/theme.dart';

/// 品牌标识：一道弯（J 形弯道）
class BrandMark extends StatelessWidget {
  final double size;
  final bool glow;
  const BrandMark({super.key, this.size = 40, this.glow = true});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _MarkPainter(glow: glow)),
    );
  }
}

class _MarkPainter extends CustomPainter {
  final bool glow;
  _MarkPainter({required this.glow});

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 1024.0;
    canvas.save();
    canvas.scale(s);

    final rect = Rect.fromLTWH(0, 0, 1024, 1024);
    final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(232));

    // 底色
    final bgPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF192531), C.ink, Color(0xFF070B0F)],
        stops: [0, .52, 1],
      ).createShader(rect);
    canvas.drawRRect(rrect, bgPaint);

    canvas.save();
    canvas.clipRRect(rrect);
    if (glow) {
      // 右上角车灯光晕
      final amberGlow = Paint()
        ..shader = RadialGradient(
          colors: [C.amber.withOpacity(.42), C.amber.withOpacity(0)],
        ).createShader(Rect.fromCircle(center: const Offset(880, 150), radius: 520));
      canvas.drawRect(rect, amberGlow);
      // 左下薄荷光
      final mintGlow = Paint()
        ..shader = RadialGradient(
          colors: [C.mint.withOpacity(.20), C.mint.withOpacity(0)],
        ).createShader(Rect.fromCircle(center: const Offset(180, 880), radius: 460));
      canvas.drawRect(rect, mintGlow);
    }
    canvas.restore();

    // 发夹弯主体
    final path = Path()
      ..moveTo(676, 268)
      ..lineTo(676, 580)
      ..cubicTo(676, 762, 372, 780, 352, 596);
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 104
      ..strokeCap = StrokeCap.round
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [C.amberSoft, C.amber, C.amberDeep],
      ).createShader(rect);
    // 阴影层
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 112
        ..strokeCap = StrokeCap.round
        ..color = Colors.black.withOpacity(.35)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18),
    );
    canvas.drawPath(path, stroke);

    // 道路中线（虚线）
    final dash = Paint()
      ..color = C.ink.withOpacity(.85)
      ..strokeWidth = 12
      ..strokeCap = StrokeCap.round;
    for (double y = 336; y < 560; y += 60) {
      canvas.drawLine(Offset(676, y), Offset(676, y + 34), dash);
    }

    // 起点：薄荷圆点
    canvas.drawCircle(const Offset(676, 262), 36, Paint()..color = C.mint);
    canvas.drawCircle(
      const Offset(676, 262),
      52,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 8
        ..color = C.mint.withOpacity(.28),
    );

    // 内圈装饰弧
    canvas.drawArc(
      Rect.fromCircle(center: const Offset(514, 592), radius: 252),
      0.12 * math.pi,
      0.68 * math.pi,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..color = Colors.white.withOpacity(.13),
    );

    // 右下 45° 反光
    canvas.save();
    canvas.translate(790, 800);
    canvas.rotate(math.pi / 4);
    canvas.drawLine(
      const Offset(-90, 0),
      const Offset(90, 0),
      Paint()
        ..strokeWidth = 3
        ..color = Colors.white.withOpacity(.22),
    );
    canvas.restore();

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _MarkPainter oldDelegate) => oldDelegate.glow != glow;
}

class BrandWordmark extends StatelessWidget {
  final bool dark;
  final double markSize;
  final bool slogan;
  const BrandWordmark({super.key, this.dark = false, this.markSize = 36, this.slogan = false});

  @override
  Widget build(BuildContext context) {
    final titleColor = dark ? C.darkText : Pal.of(context).text;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        BrandMark(size: markSize),
        const SizedBox(width: 9),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '驾道',
              style: TextStyle(
                fontSize: markSize * .52,
                height: 1.05,
                fontWeight: FontWeight.w800,
                letterSpacing: -.8,
                color: titleColor,
              ),
            ),
            if (slogan)
              Text(
                '从考场到路口，一路有解',
                style: TextStyle(
                  fontSize: markSize * .22,
                  height: 1.3,
                  letterSpacing: .4,
                  color: (dark ? C.darkText : Pal.of(context).text).withOpacity(.55),
                ),
              )
            else
              Text(
                'J I A D A O',
                style: TextStyle(
                  fontSize: markSize * .18,
                  height: 1.2,
                  letterSpacing: 2.2,
                  fontWeight: FontWeight.w600,
                  color: (dark ? C.darkText : Pal.of(context).text).withOpacity(.45),
                ),
              ),
          ],
        ),
      ],
    );
  }
}
