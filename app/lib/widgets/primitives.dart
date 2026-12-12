import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/theme.dart';

class AppBreakpoints {
  static const double tablet = 720;
  static const double wideContent = 1120;
  static const double sheet = 720;

  static bool isTablet(BuildContext context) =>
      MediaQuery.of(context).size.width >= tablet;
}

/// 线性图标（自绘，24 网格，1.8 描边）
enum AppIconKind {
  home,
  book,
  wheel,
  road,
  user,
  wrong,
  star,
  clock,
  chart,
  settings,
  left,
  right,
  arrowRight,
  check,
  close,
  flag,
  trophy,
  flame,
  car,
  play,
  target,
  light,
  refresh,
  plus,
  moon,
  info,
  search,
  trash,
  lock,
}

class AppIcon extends StatelessWidget {
  final AppIconKind kind;
  final double size;
  final Color? color;
  final double stroke;
  const AppIcon(this.kind,
      {super.key, this.size = 22, this.color, this.stroke = 1.8});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _IconPainter(kind, color ?? Pal.of(context).text, stroke),
      ),
    );
  }
}

class _IconPainter extends CustomPainter {
  final AppIconKind kind;
  final Color color;
  final double stroke;
  _IconPainter(this.kind, this.color, this.stroke);

  @override
  void paint(Canvas canvas, Size size) {
    final u = size.width / 24.0;
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = color;
    final f = Paint()..color = color;

    Path path(List<List<double>> pts, {bool close = false}) {
      final q = Path()..moveTo(pts[0][0] * u, pts[0][1] * u);
      for (var i = 1; i < pts.length; i++) {
        q.lineTo(pts[i][0] * u, pts[i][1] * u);
      }
      if (close) q.close();
      return q;
    }

    switch (kind) {
      case AppIconKind.home:
        canvas.drawPath(
          path([
            [4, 10.4],
            [12, 3.6],
            [20, 10.4],
            [20, 20.2],
            [14.4, 20.2],
            [14.4, 14.2],
            [9.6, 14.2],
            [9.6, 20.2],
            [4, 20.2],
          ], close: true),
          p,
        );
        break;
      case AppIconKind.book:
        canvas.drawPath(
          path([
            [4.2, 5.4],
            [4.2, 20.4],
            [17.4, 20.4],
            [20, 18.2],
            [20, 3.6],
            [6.4, 3.6],
          ], close: true),
          p,
        );
        canvas.drawLine(Offset(5.6 * u, 16.6 * u), Offset(20 * u, 16.6 * u), p);
        canvas.drawLine(Offset(8.2 * u, 7.4 * u), Offset(16.2 * u, 7.4 * u), p);
        break;
      case AppIconKind.wheel:
        canvas.drawCircle(Offset(12 * u, 12 * u), 8.2 * u, p);
        canvas.drawCircle(Offset(12 * u, 12 * u), 2.4 * u, p);
        canvas.drawLine(Offset(12 * u, 9.6 * u), Offset(12 * u, 4 * u), p);
        canvas.drawLine(
            Offset(9.9 * u, 12.9 * u), Offset(4.4 * u, 15.2 * u), p);
        canvas.drawLine(
            Offset(14.1 * u, 12.9 * u), Offset(19.6 * u, 15.2 * u), p);
        break;
      case AppIconKind.road:
        canvas.drawPath(
            path([
              [7.2, 3],
              [4.4, 21]
            ]),
            p);
        canvas.drawPath(
            path([
              [16.8, 3],
              [19.6, 21]
            ]),
            p);
        for (double y = 4.5; y < 20; y += 4.2) {
          canvas.drawLine(
              Offset(12 * u, y * u), Offset(12 * u, (y + 2) * u), p);
        }
        break;
      case AppIconKind.user:
        canvas.drawCircle(Offset(12 * u, 8 * u), 3.6 * u, p);
        canvas.drawPath(
          Path()
            ..moveTo(4.8 * u, 20.4 * u)
            ..cubicTo(5.6 * u, 16 * u, 8.4 * u, 14.2 * u, 12 * u, 14.2 * u)
            ..cubicTo(15.6 * u, 14.2 * u, 18.4 * u, 16 * u, 19.2 * u, 20.4 * u),
          p,
        );
        break;
      case AppIconKind.wrong:
        canvas.drawCircle(Offset(12 * u, 12 * u), 8.6 * u, p);
        canvas.drawLine(
            Offset(9.2 * u, 9.2 * u), Offset(14.8 * u, 14.8 * u), p);
        canvas.drawLine(
            Offset(14.8 * u, 9.2 * u), Offset(9.2 * u, 14.8 * u), p);
        break;
      case AppIconKind.star:
        final star = Path();
        for (var i = 0; i < 10; i++) {
          final r = i.isEven ? 8.4 : 3.7;
          final a = -math.pi / 2 + i * math.pi / 5;
          final x = 12 + r * math.cos(a);
          final y = 12 + r * math.sin(a);
          if (i == 0) {
            star.moveTo(x * u, y * u);
          } else {
            star.lineTo(x * u, y * u);
          }
        }
        star.close();
        canvas.drawPath(star, p);
        break;
      case AppIconKind.clock:
        canvas.drawCircle(Offset(12 * u, 12 * u), 8.4 * u, p);
        canvas.drawLine(Offset(12 * u, 7.2 * u), Offset(12 * u, 12.2 * u), p);
        canvas.drawLine(Offset(12 * u, 12.2 * u), Offset(15.6 * u, 14 * u), p);
        break;
      case AppIconKind.chart:
        canvas.drawLine(
            Offset(3.6 * u, 20.2 * u), Offset(20.4 * u, 20.2 * u), p);
        canvas.drawLine(
            Offset(6.4 * u, 20.2 * u), Offset(6.4 * u, 13.4 * u), p);
        canvas.drawLine(Offset(12 * u, 20.2 * u), Offset(12 * u, 7.4 * u), p);
        canvas.drawLine(
            Offset(17.6 * u, 20.2 * u), Offset(17.6 * u, 10.6 * u), p);
        break;
      case AppIconKind.settings:
        canvas.drawCircle(Offset(12 * u, 12 * u), 3.2 * u, p);
        canvas.drawCircle(Offset(12 * u, 12 * u), 8.2 * u, p);
        for (var i = 0; i < 8; i++) {
          final a = i * math.pi / 4;
          canvas.drawLine(
            Offset((12 + 8.2 * math.cos(a)) * u, (12 + 8.2 * math.sin(a)) * u),
            Offset((12 + 10 * math.cos(a)) * u, (12 + 10 * math.sin(a)) * u),
            p,
          );
        }
        break;
      case AppIconKind.left:
        canvas.drawPath(
            path([
              [14.6, 5.6],
              [8, 12],
              [14.6, 18.4]
            ]),
            p);
        break;
      case AppIconKind.right:
        canvas.drawPath(
            path([
              [9.4, 5.6],
              [16, 12],
              [9.4, 18.4]
            ]),
            p);
        break;
      case AppIconKind.arrowRight:
        canvas.drawLine(Offset(4 * u, 12 * u), Offset(19.6 * u, 12 * u), p);
        canvas.drawPath(
            path([
              [14, 6.4],
              [19.6, 12],
              [14, 17.6]
            ]),
            p);
        break;
      case AppIconKind.check:
        canvas.drawPath(
            path([
              [5, 12.8],
              [9.8, 17.4],
              [19, 6.8]
            ]),
            p);
        break;
      case AppIconKind.close:
        canvas.drawLine(
            Offset(6.4 * u, 6.4 * u), Offset(17.6 * u, 17.6 * u), p);
        canvas.drawLine(
            Offset(17.6 * u, 6.4 * u), Offset(6.4 * u, 17.6 * u), p);
        break;
      case AppIconKind.flag:
        canvas.drawLine(Offset(6 * u, 3.4 * u), Offset(6 * u, 21 * u), p);
        canvas.drawPath(
          path([
            [6, 4.4],
            [18.6, 4.4],
            [15.4, 8.4],
            [18.6, 12.4],
            [6, 12.4]
          ]),
          p,
        );
        break;
      case AppIconKind.trophy:
        canvas.drawPath(
          path([
            [7.4, 4],
            [16.6, 4],
            [16.6, 10.4],
            [12, 14],
            [7.4, 10.4]
          ], close: true),
          p,
        );
        canvas.drawPath(
            path([
              [7.4, 5.4],
              [4.4, 5.4],
              [4.6, 9.4],
              [7.8, 10.4]
            ]),
            p);
        canvas.drawPath(
            path([
              [16.6, 5.4],
              [19.6, 5.4],
              [19.4, 9.4],
              [16.2, 10.4]
            ]),
            p);
        canvas.drawLine(Offset(12 * u, 14 * u), Offset(12 * u, 18 * u), p);
        canvas.drawLine(
            Offset(7.8 * u, 20.4 * u), Offset(16.2 * u, 20.4 * u), p);
        break;
      case AppIconKind.flame:
        canvas.drawPath(
          Path()
            ..moveTo(12 * u, 3.2 * u)
            ..cubicTo(15.6 * u, 8 * u, 18.4 * u, 10.2 * u, 18.4 * u, 14.2 * u)
            ..cubicTo(18.4 * u, 17.9 * u, 15.6 * u, 20.6 * u, 12 * u, 20.6 * u)
            ..cubicTo(8.4 * u, 20.6 * u, 5.6 * u, 17.9 * u, 5.6 * u, 14.2 * u)
            ..cubicTo(5.6 * u, 11.6 * u, 7.2 * u, 9.6 * u, 9 * u, 7.6 * u)
            ..cubicTo(9.6 * u, 9.6 * u, 10 * u, 10.4 * u, 11 * u, 10.8 * u)
            ..cubicTo(11.2 * u, 7.6 * u, 11.4 * u, 5.2 * u, 12 * u, 3.2 * u),
          p,
        );
        break;
      case AppIconKind.car:
        canvas.drawPath(
          Path()
            ..moveTo(4.4 * u, 14.4 * u)
            ..lineTo(5.4 * u, 10.2 * u)
            ..cubicTo(5.8 * u, 8.6 * u, 6.8 * u, 7.8 * u, 8.2 * u, 7.8 * u)
            ..lineTo(15.8 * u, 7.8 * u)
            ..cubicTo(17.2 * u, 7.8 * u, 18.2 * u, 8.6 * u, 18.6 * u, 10.2 * u)
            ..lineTo(19.6 * u, 14.4 * u),
          p,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(3.4 * u, 14.2 * u, 17.2 * u, 4.4 * u),
            Radius.circular(1.6 * u),
          ),
          p,
        );
        canvas.drawCircle(Offset(7.4 * u, 18.8 * u), 1.5 * u, p);
        canvas.drawCircle(Offset(16.6 * u, 18.8 * u), 1.5 * u, p);
        break;
      case AppIconKind.play:
        canvas.drawPath(
            path([
              [8.4, 4.8],
              [19, 12],
              [8.4, 19.2]
            ], close: true),
            p);
        break;
      case AppIconKind.target:
        canvas.drawCircle(Offset(12 * u, 12 * u), 8.4 * u, p);
        canvas.drawCircle(Offset(12 * u, 12 * u), 4.4 * u, p);
        canvas.drawCircle(Offset(12 * u, 12 * u), 1.4 * u, f);
        break;
      case AppIconKind.light:
        canvas.drawPath(
          Path()
            ..moveTo(9.2 * u, 15 * u)
            ..cubicTo(7.8 * u, 13.6 * u, 7.2 * u, 12.4 * u, 7.2 * u, 10.4 * u)
            ..cubicTo(7.2 * u, 7.4 * u, 9.4 * u, 5 * u, 12 * u, 5 * u)
            ..cubicTo(14.6 * u, 5 * u, 16.8 * u, 7.4 * u, 16.8 * u, 10.4 * u)
            ..cubicTo(16.8 * u, 12.4 * u, 16.2 * u, 13.6 * u, 14.8 * u, 15 * u)
            ..lineTo(14.8 * u, 17 * u)
            ..lineTo(9.2 * u, 17 * u)
            ..close(),
          p,
        );
        canvas.drawLine(Offset(9.8 * u, 20 * u), Offset(14.2 * u, 20 * u), p);
        break;
      case AppIconKind.refresh:
        canvas.drawArc(
          Rect.fromCircle(center: Offset(12 * u, 12 * u), radius: 7.6 * u),
          -math.pi * .35,
          math.pi * 1.6,
          false,
          p,
        );
        canvas.drawPath(
            path([
              [16.2, 3.2],
              [19.4, 6.6],
              [15.4, 8.2]
            ]),
            p);
        break;
      case AppIconKind.plus:
        canvas.drawLine(Offset(12 * u, 5 * u), Offset(12 * u, 19 * u), p);
        canvas.drawLine(Offset(5 * u, 12 * u), Offset(19 * u, 12 * u), p);
        break;
      case AppIconKind.moon:
        canvas.drawPath(
          Path()
            ..moveTo(19 * u, 14.6 * u)
            ..cubicTo(14 * u, 16.6 * u, 8.4 * u, 11 * u, 10.4 * u, 6 * u)
            ..cubicTo(6 * u, 6.6 * u, 3.6 * u, 10.6 * u, 4.6 * u, 14.4 * u)
            ..cubicTo(5.8 * u, 18.6 * u, 10.4 * u, 21 * u, 14.6 * u, 19.4 * u)
            ..cubicTo(16.4 * u, 18.8 * u, 18 * u, 17.2 * u, 19 * u, 14.6 * u)
            ..close(),
          p,
        );
        break;
      case AppIconKind.info:
        canvas.drawCircle(Offset(12 * u, 12 * u), 8.4 * u, p);
        canvas.drawLine(Offset(12 * u, 11 * u), Offset(12 * u, 16.4 * u), p);
        canvas.drawCircle(Offset(12 * u, 7.8 * u), .9 * u, f);
        break;
      case AppIconKind.search:
        canvas.drawCircle(Offset(10.4 * u, 10.4 * u), 6.4 * u, p);
        canvas.drawLine(Offset(15.2 * u, 15.2 * u), Offset(20 * u, 20 * u), p);
        break;
      case AppIconKind.trash:
        canvas.drawLine(Offset(4.6 * u, 6.8 * u), Offset(19.4 * u, 6.8 * u), p);
        canvas.drawPath(
            path([
              [6.4, 6.8],
              [7.6, 20.2],
              [16.4, 20.2],
              [17.6, 6.8]
            ]),
            p);
        canvas.drawPath(
            path([
              [9.2, 6.4],
              [9.6, 4],
              [14.4, 4],
              [14.8, 6.4]
            ]),
            p);
        break;
      case AppIconKind.lock:
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(5.2 * u, 10.4 * u, 13.6 * u, 10 * u),
            Radius.circular(2.4 * u),
          ),
          p,
        );
        canvas.drawPath(
          Path()
            ..moveTo(8.4 * u, 10.2 * u)
            ..lineTo(8.4 * u, 7.6 * u)
            ..cubicTo(8.4 * u, 5.4 * u, 10 * u, 3.8 * u, 12 * u, 3.8 * u)
            ..cubicTo(14 * u, 3.8 * u, 15.6 * u, 5.4 * u, 15.6 * u, 7.6 * u)
            ..lineTo(15.6 * u, 10.2 * u),
          p,
        );
        break;
    }
  }

  @override
  bool shouldRepaint(covariant _IconPainter old) =>
      old.kind != kind || old.color != color || old.stroke != stroke;
}

/// 出口缩放入场
class Reveal extends StatefulWidget {
  final Widget child;
  final int index;
  final Duration duration;
  final double offset;
  const Reveal(this.child,
      {super.key,
      this.index = 0,
      this.duration = const Duration(milliseconds: 460),
      this.offset = 16});

  @override
  State<Reveal> createState() => _RevealState();
}

class _RevealState extends State<Reveal> {
  bool _show = false;

  @override
  void initState() {
    super.initState();
    final delay = 40 * widget.index;
    Future<void>.delayed(Duration(milliseconds: delay), () {
      if (mounted) setState(() => _show = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedOpacity(
      opacity: _show ? 1 : 0,
      duration: widget.duration,
      curve: Curves.easeOutCubic,
      child: AnimatedSlide(
        offset: Offset(0, _show ? 0 : widget.offset / 100),
        duration: widget.duration,
        curve: Curves.easeOutCubic,
        child: widget.child,
      ),
    );
  }
}

/// 按压缩放
class Pressable extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final BorderRadius? radius;
  const Pressable({super.key, required this.child, this.onTap, this.radius});

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _down = true),
      onTapCancel: () => setState(() => _down = false),
      onTapUp: (_) => setState(() => _down = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _down ? .97 : 1,
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOutCubic,
        child: widget.child,
      ),
    );
  }
}

/// 深色渐变卡（含双光晕）
class InkCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final bool glow;
  final VoidCallback? onTap;
  final Gradient? gradient;
  const InkCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.radius = R.hero,
    this.glow = true,
    this.onTap,
    this.gradient,
  });

  @override
  Widget build(BuildContext context) {
    final body = ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(radius),
          gradient: gradient ??
              const LinearGradient(
                begin: Alignment(-.8, -1),
                end: Alignment(.7, 1),
                colors: [Color(0xFF18222B), C.ink, Color(0xFF080C10)],
                stops: [0, .55, 1],
              ),
          border: Border.all(color: Colors.white.withOpacity(.06), width: 1),
        ),
        child: Stack(
          children: [
            if (glow) ...[
              Positioned(
                right: -70,
                top: -80,
                child: IgnorePointer(
                  child: Container(
                    width: 240,
                    height: 240,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(colors: [
                        C.amber.withOpacity(.30),
                        C.amber.withOpacity(0),
                      ]),
                    ),
                  ),
                ),
              ),
              Positioned(
                left: -60,
                bottom: -90,
                child: IgnorePointer(
                  child: Container(
                    width: 220,
                    height: 220,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(colors: [
                        C.mint.withOpacity(.16),
                        C.mint.withOpacity(0),
                      ]),
                    ),
                  ),
                ),
              ),
            ],
            Padding(padding: padding, child: child),
          ],
        ),
      ),
    );
    if (onTap == null) return body;
    return Pressable(onTap: onTap, child: body);
  }
}

/// 双层嵌套卡（外壳 + 内核）
class BezelCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry innerPadding;
  final double radius;
  final VoidCallback? onTap;
  final Color? color;
  final bool shadow;
  const BezelCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(4),
    this.innerPadding = const EdgeInsets.all(14),
    this.radius = R.card,
    this.onTap,
    this.color,
    this.shadow = true,
  });

  @override
  Widget build(BuildContext context) {
    final pal = Pal.of(context);
    final body = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: pal.tint,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: pal.line),
      ),
      child: Container(
        padding: innerPadding,
        decoration: BoxDecoration(
          color: color ?? pal.surface,
          borderRadius: BorderRadius.circular(radius - 4),
          boxShadow: shadow && Theme.of(context).brightness == Brightness.light
              ? [
                  BoxShadow(
                      color: const Color(0x0A0C1116),
                      blurRadius: 2,
                      offset: const Offset(0, 1)),
                  BoxShadow(
                      color: const Color(0x140C1116),
                      blurRadius: 24,
                      offset: const Offset(0, 10)),
                ]
              : null,
        ),
        child: child,
      ),
    );
    if (onTap == null) return body;
    return Pressable(onTap: onTap, child: body);
  }
}

class SectionHeader extends StatelessWidget {
  final String title;
  final String? action;
  final VoidCallback? onAction;
  final EdgeInsetsGeometry padding;
  const SectionHeader(this.title,
      {super.key,
      this.action,
      this.onAction,
      this.padding = const EdgeInsets.fromLTRB(2, 18, 2, 10)});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: Row(
        children: [
          Text(title, style: Txt.h3(context)),
          const Spacer(),
          if (action != null)
            GestureDetector(
              onTap: onAction,
              behavior: HitTestBehavior.opaque,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                child: Row(
                  children: [
                    Text(action!,
                        style: Txt.small(context).copyWith(color: C.amberDeep)),
                    const SizedBox(width: 3),
                    const AppIcon(AppIconKind.right,
                        size: 13, color: C.amberDeep),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

enum PillTone { amber, ink, ghost, mint, red }

class PillButton extends StatelessWidget {
  final String label;
  final AppIconKind? icon;
  final VoidCallback? onTap;
  final PillTone tone;
  final double height;
  final bool expand;
  const PillButton(
    this.label, {
    super.key,
    this.icon,
    this.onTap,
    this.tone = PillTone.amber,
    this.height = 48,
    this.expand = false,
  });

  @override
  Widget build(BuildContext context) {
    final pal = Pal.of(context);
    Color bg;
    Color fg;
    switch (tone) {
      case PillTone.amber:
        bg = C.amber;
        fg = C.ink;
        break;
      case PillTone.ink:
        bg = pal.text;
        fg = Theme.of(context).brightness == Brightness.dark
            ? C.ink
            : Colors.white;
        break;
      case PillTone.mint:
        bg = C.mint;
        fg = C.ink;
        break;
      case PillTone.red:
        bg = C.red;
        fg = Colors.white;
        break;
      case PillTone.ghost:
        bg = pal.tint;
        fg = pal.text;
        break;
    }
    final iconCircle = tone == PillTone.ghost
        ? pal.text.withOpacity(.10)
        : (tone == PillTone.amber || tone == PillTone.mint
            ? C.ink.withOpacity(.10)
            : Colors.white.withOpacity(.18));

    final child = Container(
      height: height,
      padding: EdgeInsets.only(
          left: icon == null ? 20 : 20, right: icon == null ? 20 : 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(R.pill),
        boxShadow: tone == PillTone.amber
            ? [
                BoxShadow(
                    color: C.amber.withOpacity(.35),
                    blurRadius: 22,
                    offset: const Offset(0, 8))
              ]
            : null,
      ),
      child: Row(
        mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: height >= 46 ? 13.5 : 12.5,
              height: 1,
              fontWeight: FontWeight.w700,
              letterSpacing: .2,
              color: fg,
            ),
          ),
          if (icon != null) ...[
            const SizedBox(width: 10),
            Container(
              width: height - 18,
              height: height - 18,
              decoration:
                  BoxDecoration(color: iconCircle, shape: BoxShape.circle),
              child: Center(
                  child: AppIcon(icon!,
                      size: height * .36, color: fg, stroke: 1.9)),
            ),
          ],
        ],
      ),
    );
    final wrapped = SizedBox(
      width: expand ? double.infinity : null,
      child: Pressable(onTap: onTap, child: child),
    );
    return wrapped;
  }
}

enum ChipTone { neutral, amber, mint, red, dark }

class TagChip extends StatelessWidget {
  final String label;
  final ChipTone tone;
  final AppIconKind? icon;
  const TagChip(this.label,
      {super.key, this.tone = ChipTone.neutral, this.icon});

  @override
  Widget build(BuildContext context) {
    final pal = Pal.of(context);
    Color bg;
    Color fg;
    switch (tone) {
      case ChipTone.amber:
        bg = C.amber.withOpacity(.24);
        fg = const Color(0xFF7A5700);
        break;
      case ChipTone.mint:
        bg = C.mint.withOpacity(.16);
        fg = C.mintDeep;
        break;
      case ChipTone.red:
        bg = C.red.withOpacity(.12);
        fg = C.red;
        break;
      case ChipTone.dark:
        bg = Colors.white.withOpacity(.12);
        fg = C.amberSoft;
        break;
      case ChipTone.neutral:
        bg = pal.tint;
        fg = pal.sub;
        break;
    }
    return Container(
      height: 26,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration:
          BoxDecoration(color: bg, borderRadius: BorderRadius.circular(R.pill)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            AppIcon(icon!, size: 12, color: fg, stroke: 2),
            const SizedBox(width: 5),
          ],
          Text(label,
              style: TextStyle(
                  fontSize: 10.5,
                  height: 1,
                  fontWeight: FontWeight.w600,
                  color: fg)),
        ],
      ),
    );
  }
}

class ProgressRing extends StatelessWidget {
  final double value;
  final double size;
  final double stroke;
  final Color? color;
  final Color? track;
  final Widget? center;
  const ProgressRing({
    super.key,
    required this.value,
    this.size = 78,
    this.stroke = 5.5,
    this.color,
    this.track,
    this.center,
  });

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: Size(size, size),
            painter: _RingPainter(
              value: value.clamp(0.0, 1.0),
              stroke: stroke,
              color: color ?? C.amber,
              track: track ?? (dark ? Colors.white.withOpacity(.12) : C.line),
            ),
          ),
          center ??
              Text(
                '${(value.clamp(0, 1) * 100).round()}%',
                style: Txt.num(context, size * .24, w: FontWeight.w800),
              ),
        ],
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  final double value;
  final double stroke;
  final Color color;
  final Color track;
  _RingPainter(
      {required this.value,
      required this.stroke,
      required this.color,
      required this.track});

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(
        stroke / 2, stroke / 2, size.width - stroke, size.height - stroke);
    canvas.drawArc(
      rect,
      -math.pi / 2,
      math.pi * 2,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round
        ..color = track,
    );
    if (value <= 0) return;
    canvas.drawArc(
      rect,
      -math.pi / 2,
      math.pi * 2 * value,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round
        ..shader =
            LinearGradient(colors: [color, C.amberDeep]).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) =>
      old.value != value ||
      old.color != color ||
      old.track != track ||
      old.stroke != stroke;
}

class StatCell extends StatelessWidget {
  final String value;
  final String label;
  final Color? valueColor;
  final bool center;
  const StatCell(this.value, this.label,
      {super.key, this.valueColor, this.center = true});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment:
          center ? CrossAxisAlignment.center : CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(value, style: Txt.num(context, 21, color: valueColor)),
        const SizedBox(height: 3),
        Text(label, style: Txt.micro(context)),
      ],
    );
  }
}

class AppBarRow extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final bool back;
  final EdgeInsetsGeometry padding;
  const AppBarRow({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
    this.back = true,
    this.padding = const EdgeInsets.fromLTRB(20, 6, 20, 6),
  });

  @override
  Widget build(BuildContext context) {
    final pal = Pal.of(context);
    return Padding(
      padding: padding,
      child: Row(
        children: [
          if (back) ...[
            Pressable(
              onTap: () => Navigator.of(context).maybePop(),
              child: Container(
                width: 38,
                height: 38,
                decoration:
                    BoxDecoration(color: pal.tint, shape: BoxShape.circle),
                child: Center(
                    child:
                        AppIcon(AppIconKind.left, size: 19, color: pal.text)),
              ),
            ),
            const SizedBox(width: 12),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(title,
                    style: Txt.h3(context),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis),
                if (subtitle != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 1),
                    child: Text(subtitle!,
                        style: Txt.micro(context),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis),
                  ),
              ],
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  final AppIconKind icon;
  final String title;
  final String? desc;
  final Widget? action;
  const EmptyState(
      {super.key,
      this.icon = AppIconKind.book,
      required this.title,
      this.desc,
      this.action});

  @override
  Widget build(BuildContext context) {
    final pal = Pal.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration:
                  BoxDecoration(color: pal.tint, shape: BoxShape.circle),
              child: Center(child: AppIcon(icon, size: 28, color: pal.muted)),
            ),
            const SizedBox(height: 14),
            Text(title, style: Txt.title(context)),
            if (desc != null) ...[
              const SizedBox(height: 6),
              Text(desc!,
                  style: Txt.small(context), textAlign: TextAlign.center),
            ],
            if (action != null) ...[const SizedBox(height: 16), action!],
          ],
        ),
      ),
    );
  }
}

void toast(BuildContext context, String message) {
  final messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null) return;
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message,
            style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: Colors.white)),
        behavior: SnackBarBehavior.floating,
        backgroundColor: C.ink,
        margin: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        duration: const Duration(milliseconds: 1600),
      ),
    );
}

/// 通用滚动容器：限制最大宽度，适配平板 / 桌面
class PageScroll extends StatelessWidget {
  final List<Widget> children;
  final EdgeInsets? padding;
  final bool safeTop;
  final ScrollController? controller;
  const PageScroll({
    super.key,
    required this.children,
    this.padding,
    this.safeTop = true,
    this.controller,
  });

  @override
  Widget build(BuildContext context) {
    final tablet = AppBreakpoints.isTablet(context);
    final effectivePadding = padding ??
        EdgeInsets.fromLTRB(
          tablet ? 32 : 20,
          6,
          tablet ? 32 : 20,
          26,
        );
    return SafeArea(
      top: safeTop,
      bottom: false,
      child: Center(
        child: ConstrainedBox(
          key: const Key('page-content'),
          constraints: BoxConstraints(
            maxWidth: tablet ? AppBreakpoints.wideContent : 560,
          ),
          child: ListView(
            controller: controller,
            padding: effectivePadding,
            physics: const BouncingScrollPhysics(
                parent: AlwaysScrollableScrollPhysics()),
            children: children,
          ),
        ),
      ),
    );
  }
}
