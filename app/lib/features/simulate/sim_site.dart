part of 'engine.dart';

/// 真实驾校考场的地面、道具与氛围。
///
/// 所有坐标都是世界坐标（米），先投影再按深度排序，
/// 因此道具会正确地被车身、路缘遮挡。
extension SimSitePainting on SimPainter {
  void _drawSiteBase(Canvas canvas, SimCamera cam) {
    final sx = engine.scene.startX;
    // 考场外侧草地
    for (final side in const [-1.0, 1.0]) {
      final inner = sx + side * 10.6;
      final outer = sx + side * 34.0;
      _poly(
          canvas,
          cam,
          [
            P3(inner, .004, -22),
            P3(outer, .004, -22),
            P3(outer, .004, 82),
            P3(inner, .004, 82),
          ],
          const Color(0xFF55703F).withOpacity(.92));
    }
    // 草地与水泥地之间的路缘石
    for (final side in const [-1.0, 1.0]) {
      final x = sx + side * 10.6;
      _poly(
          canvas,
          cam,
          [
            P3(x, 0, -22),
            P3(x, .16, -22),
            P3(x, .16, 82),
            P3(x, 0, 82),
          ],
          const Color(0xFFC9CEC9));
      _poly(
          canvas,
          cam,
          [
            P3(x, .16, -22),
            P3(x + side * .34, .16, -22),
            P3(x + side * .34, .16, 82),
            P3(x, .16, 82),
          ],
          const Color(0xFFB4BAB5));
    }
    // 场地远端挡墙
    _poly(
        canvas,
        cam,
        [
          P3(sx - 34, 0, 82),
          P3(sx - 34, 1.1, 82),
          P3(sx + 34, 1.1, 82),
          P3(sx + 34, 0, 82),
        ],
        const Color(0xFFAEB4B0));

    // 胎痕
    for (final mark in engine.skids) {
      final a = cam.project(P3(mark.x1, .012, mark.z1));
      final b = cam.project(P3(mark.x2, .012, mark.z2));
      if (a == null || b == null) continue;
      final d = math.max(cam.depth(P3(mark.x1, 0, mark.z1)), .8);
      canvas.drawLine(
        a,
        b,
        Paint()
          ..color = Colors.black.withOpacity(.30)
          ..strokeCap = StrokeCap.round
          ..strokeWidth = (.16 * 480 / d).clamp(.6, 12.0).toDouble(),
      );
    }
    // 地面油渍
    final rnd = math.Random(engine.scene.id.hashCode ^ 0x2b1);
    for (var i = 0; i < 5; i++) {
      final ox = sx + (rnd.nextDouble() - .5) * 12;
      final oz = 4 + rnd.nextDouble() * 40;
      final c = cam.project(P3(ox, .01, oz));
      if (c == null) continue;
      final d = math.max(cam.depth(P3(ox, 0, oz)), .8);
      final r = (.55 * 480 / d).clamp(1.5, 26.0).toDouble();
      canvas.drawOval(
        Rect.fromCenter(center: c, width: r * 1.7, height: r),
        Paint()..color = Colors.black.withOpacity(.13),
      );
    }
  }

  void _addSiteProps(Canvas canvas, List<_Renderable> items, SimCamera cam) {
    final sc = engine.scene;
    final sx = sc.startX;
    void add(double x, double z, void Function() draw) {
      items.add(_Renderable(cam.depth(P3(x, 0, z)), draw));
    }

    // 考场围栏
    add(sx - 10.9, 30,
        () => _drawFence(canvas, cam, sx - 10.9, -6, sx - 10.9, 74));
    add(sx + 10.9, 30,
        () => _drawFence(canvas, cam, sx + 10.9, -6, sx + 10.9, 74));
    // 考场建筑
    add(
        sx + 20,
        66,
        () => _drawBuilding(canvas, cam, sx + 20, 66, 16, 9, 7.2,
            color: const Color(0xFFD9DCD6), topColor: const Color(0xFFB7BDB6)));
    add(
        sx - 21,
        60,
        () => _drawBuilding(canvas, cam, sx - 21, 60, 12, 8, 4.6,
            color: const Color(0xFFCFD4CE), topColor: const Color(0xFFB0B6B0)));

    switch (sc.id) {
      case 'garage':
        add(sx, -9, () => _drawCanopy(canvas, cam, sx, -9.4, 8.6, 8.4));
        for (final wx in [-2.4, 0.0, 2.4]) {
          add(sx + wx, -14.6,
              () => _drawWheelStop(canvas, cam, sx + wx, -14.6));
        }
        for (final cx in [-3.9, -1.3, 1.3, 3.9]) {
          add(sx + cx, -2.6, () => _drawCone(canvas, cam, sx + cx, -2.6));
        }
        break;
      case 'side':
        add(
            sx + 6.8,
            6.4,
            () => _drawParkedCar(
                canvas, cam, sx + 6.8, 6.4, const Color(0xFFE4E7E3)));
        add(
            sx + 6.8,
            12.6,
            () => _drawParkedCar(
                canvas, cam, sx + 6.8, 12.6, const Color(0xFF31465C)));
        for (final cz in [1.2, 4.2, 7.2, 10.2]) {
          add(sx + 4.0, cz, () => _drawCone(canvas, cam, sx + 4.0, cz));
        }
        break;
      case 'slope':
        add(
            sx - 4.4,
            18,
            () => _drawBox3(canvas, cam, sx - 4.4, 18, .4, 14, .55,
                color: const Color(0xFFB9BEBA)));
        add(
            sx + 4.4,
            18,
            () => _drawBox3(canvas, cam, sx + 4.4, 18, .4, 14, .55,
                color: const Color(0xFFB9BEBA)));
        for (final pz in [21.0, 24.2, 27.4]) {
          add(sx - 3.9, pz, () => _drawPole(canvas, cam, sx - 3.9, pz));
        }
        break;
      case 'rightangle':
        add(
            sx + 12,
            11.6,
            () => _drawBox3(canvas, cam, sx + 12, 11.6, 16, .35, 1.0,
                color: const Color(0xFFD2D6D1)));
        add(
            sx + 12,
            26.4,
            () => _drawBox3(canvas, cam, sx + 12, 26.4, 16, .35, 1.0,
                color: const Color(0xFFD2D6D1)));
        for (final cx in [6.5, 10.0, 13.5, 17.0]) {
          add(sx + cx, 12.6, () => _drawCone(canvas, cam, sx + cx, 12.6));
        }
        break;
      case 'curve':
        for (final cz in [9.0, 13.0, 17.0, 21.0]) {
          add(sx - 4.2, cz, () => _drawCone(canvas, cam, sx - 4.2, cz));
        }
        for (final cz in [6.0, 10.0, 14.0, 18.0]) {
          add(sx + 6.2, cz, () => _drawCone(canvas, cam, sx + 6.2, cz));
        }
        break;
      case 'crossroad':
        add(sx, 13.4, () => _drawZebra(canvas, cam, sx, 13.4, 7.2, 3.2));
        add(sx + 5.2, 10.4,
            () => _drawTrafficLight(canvas, cam, sx + 5.2, 10.4));
        break;
      case 'parking':
        add(
            sx + 4.2,
            29,
            () => _drawBox3(canvas, cam, sx + 4.2, 29, .4, 12, .42,
                color: const Color(0xFFC9CEC9)));
        add(sx + 3.9, 20, () => _drawFireHydrant(canvas, cam, sx + 3.9, 20));
        break;
      default:
        for (final cz in [6.0, 14.0, 22.0]) {
          add(sx - 4.1, cz, () => _drawCone(canvas, cam, sx - 4.1, cz));
          add(sx + 4.1, cz, () => _drawCone(canvas, cam, sx + 4.1, cz));
        }
    }

    // 车轮扬尘
    for (final puff in engine.dust) {
      final alpha = (puff.life / puff.maxLife).clamp(0.0, 1.0);
      items.add(_Renderable(
        cam.depth(P3(puff.x, 0, puff.z)) - .002,
        () {
          final c = cam.project(P3(puff.x, puff.y, puff.z));
          if (c == null) return;
          final d = math.max(cam.depth(P3(puff.x, 0, puff.z)), .8);
          final r = (puff.size * 480 / d).clamp(1.0, 60.0).toDouble();
          canvas.drawCircle(
              c,
              r,
              Paint()
                ..color = const Color(0xFFB9AE97).withOpacity(.30 * alpha));
        },
      ));
    }
  }

  /// 带朝向的立方体：建筑、挡车器、教练车都复用它。
  void _drawBox3(
    Canvas canvas,
    SimCamera cam,
    double cx,
    double cz,
    double w,
    double d,
    double h, {
    double y0 = 0,
    Color color = const Color(0xFFB9BEB8),
    Color? topColor,
    double heading = 0,
  }) {
    final s = math.sin(heading), c = math.cos(heading);
    P3 p(double lx, double ly, double lz) =>
        P3(cx + c * lx + s * lz, ly, cz - s * lx + c * lz);
    final b = [
      p(-w / 2, y0, -d / 2),
      p(w / 2, y0, -d / 2),
      p(w / 2, y0, d / 2),
      p(-w / 2, y0, d / 2)
    ];
    final t = b.map((e) => P3(e.x, y0 + h, e.z)).toList();
    // 低角度阳光投下的接触阴影，让道具真正落在地面上
    final shadowPts = b
        .map((e) => cam.project(P3(e.x + .55, e.y + .012, e.z + .38)))
        .toList();
    if (!shadowPts.any((e) => e == null)) {
      canvas.drawPath(
        Path()..addPolygon(shadowPts.cast<Offset>(), true),
        Paint()..color = Colors.black.withOpacity(.12),
      );
    }
    final faces = <List<P3>>[
      [b[0], b[1], t[1], t[0]],
      [b[1], b[2], t[2], t[1]],
      [b[2], b[3], t[3], t[2]],
      [b[3], b[0], t[0], t[3]],
    ];
    faces.sort((a, b2) {
      final da = a.map(cam.depth).reduce((x, y) => x + y) / 4;
      final db = b2.map(cam.depth).reduce((x, y) => x + y) / 4;
      return db.compareTo(da);
    });
    for (final f in faces) {
      _poly(canvas, cam, f, color, stroke: Colors.black.withOpacity(.15));
    }
    if (h > .3) {
      _poly(canvas, cam, t, topColor ?? color,
          stroke: Colors.black.withOpacity(.18));
    }
  }

  void _drawBuilding(
    Canvas canvas,
    SimCamera cam,
    double cx,
    double cz,
    double w,
    double d,
    double h, {
    Color color = const Color(0xFFD9DCD6),
    Color? topColor,
  }) {
    _drawBox3(canvas, cam, cx, cz, w, d, h, color: color, topColor: topColor);
    final frontX =
        cx > engine.scene.startX ? cx - w / 2 - .012 : cx + w / 2 + .012;
    final cols = math.max(3, (d / 2.0).floor());
    for (var row = 0; row < 3; row++) {
      for (var col = 0; col < cols; col++) {
        final z1 = cz - d * .38 + col * (d * .76 / cols);
        final z2 = z1 + d * .76 / cols * .62;
        final y1 = 1.25 + row * 1.78;
        final y2 = y1 + .92;
        final pts = [
          P3(frontX, y1, z1),
          P3(frontX, y1, z2),
          P3(frontX, y2, z2),
          P3(frontX, y2, z1),
        ];
        if (pts.map(cam.project).any((e) => e == null)) continue;
        _poly(canvas, cam, pts, const Color(0xFF47616D).withOpacity(.74),
            stroke: Colors.black.withOpacity(.18));
        final shine = [
          P3(frontX, y1 + .08, z1 + .08),
          P3(frontX, y1 + .08, z2 - .08),
          P3(frontX, y2 - .42, z2 - .08),
          P3(frontX, y2 - .42, z1 + .08),
        ];
        _poly(canvas, cam, shine, Colors.white.withOpacity(.10));
      }
    }
    // 入口门与雨棚
    final door = [
      P3(frontX, .08, cz - d * .10),
      P3(frontX, .08, cz + d * .10),
      P3(frontX, 2.15, cz + d * .10),
      P3(frontX, 2.15, cz - d * .10),
    ];
    _poly(canvas, cam, door, const Color(0xFF28373D).withOpacity(.82));
    final eave = [
      P3(frontX, 2.34, cz - d * .16),
      P3(frontX + (cx > engine.scene.startX ? -.55 : .55), 2.34, cz - d * .16),
      P3(frontX + (cx > engine.scene.startX ? -.55 : .55), 2.34, cz + d * .16),
      P3(frontX, 2.34, cz + d * .16),
    ];
    _poly(canvas, cam, eave, const Color(0xFF9EA8A2),
        stroke: Colors.black.withOpacity(.16));
    // 屋顶空调与设备
    _drawBox3(canvas, cam, cx - w * .22, cz - d * .15, 2.1, 1.2, .55,
        y0: h, color: const Color(0xFFB7BDB8));
    _drawBox3(canvas, cam, cx + w * .18, cz + d * .12, 1.4, 1.0, .42,
        y0: h, color: const Color(0xFFAEB6B1));
  }

  void _drawWheelStop(Canvas canvas, SimCamera cam, double x, double z) {
    _drawBox3(canvas, cam, x, z, 1.6, .28, .16, color: const Color(0xFFE0C24A));
  }

  void _drawCone(Canvas canvas, SimCamera cam, double x, double z) {
    final base = cam.project(P3(x, 0, z));
    final tip = cam.project(P3(x, .68, z));
    if (base == null || tip == null) return;
    final d = math.max(cam.depth(P3(x, 0, z)), .8);
    final w = (.22 * 480 / d).clamp(.8, 30.0).toDouble();
    final hgt = base.dy - tip.dy;
    final shadow = Rect.fromCenter(
        center: base + Offset(w * .32, w * .10),
        width: w * 3.0,
        height: w * 1.12);
    canvas.drawOval(
      shadow,
      Paint()
        ..shader = RadialGradient(colors: [
          Colors.black.withOpacity(.26),
          Colors.black.withOpacity(0),
        ]).createShader(shadow),
    );
    canvas.drawOval(
      Rect.fromCenter(center: base, width: w * 2.45, height: w * .72),
      Paint()..color = const Color(0xFF1C2226),
    );
    final body = Path()
      ..moveTo(base.dx - w, base.dy)
      ..lineTo(base.dx + w, base.dy)
      ..lineTo(tip.dx, tip.dy)
      ..close();
    canvas.drawPath(
      body,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [
            const Color(0xFFB94618),
            const Color(0xFFF07834),
            const Color(0xFFC14A1A),
          ],
          stops: const [0, .42, 1],
        ).createShader(body.getBounds()),
    );
    for (final bandTop in const [.40, .60]) {
      final band = Path()
        ..moveTo(base.dx - w * (1 - bandTop * .70), base.dy - hgt * bandTop)
        ..lineTo(base.dx + w * (1 - bandTop * .70), base.dy - hgt * bandTop)
        ..lineTo(base.dx + w * (1 - bandTop * .70 - .10),
            base.dy - hgt * (bandTop + .11))
        ..lineTo(base.dx - w * (1 - bandTop * .70 - .10),
            base.dy - hgt * (bandTop + .11))
        ..close();
      canvas.drawPath(band, Paint()..color = Colors.white.withOpacity(.82));
    }
    canvas.drawLine(tip, base, Paint()..color = Colors.black.withOpacity(.07));
  }

  void _drawFence(Canvas canvas, SimCamera cam, double x1, double z1, double x2,
      double z2) {
    const h = 1.8;
    for (var t = 0.0; t <= 1.0001; t += .10) {
      final x = x1 + (x2 - x1) * t;
      final z = z1 + (z2 - z1) * t;
      final a = cam.project(P3(x, 0, z));
      final b = cam.project(P3(x, h, z));
      if (a == null || b == null) continue;
      final d = math.max(cam.depth(P3(x, 0, z)), .8);
      canvas.drawLine(
        a,
        b,
        Paint()
          ..color = const Color(0xFF6E7C74)
          ..strokeWidth = (4.2 * 260 / d).clamp(1.0, 6.0).toDouble(),
      );
    }
    for (final yy in const [.6, 1.2, 1.78]) {
      final a = cam.project(P3(x1, yy, z1));
      final b = cam.project(P3(x2, yy, z2));
      if (a == null || b == null) continue;
      final d = math.max(cam.depth(P3((x1 + x2) / 2, 0, (z1 + z2) / 2)), .8);
      canvas.drawLine(
        a,
        b,
        Paint()
          ..color = const Color(0xFFA3B0A8)
          ..strokeWidth = (3.0 * 260 / d).clamp(.9, 4.6).toDouble(),
      );
    }
  }

  /// 倒车入库雨棚：四根立柱 + 顶板
  void _drawCanopy(
      Canvas canvas, SimCamera cam, double cx, double cz, double w, double d,
      {double h = 3.5}) {
    final x1 = cx - w / 2, x2 = cx + w / 2, z1 = cz - d / 2, z2 = cz + d / 2;
    _poly(
        canvas,
        cam,
        [P3(x1, h, z1), P3(x2, h, z1), P3(x2, h, z2), P3(x1, h, z2)],
        const Color(0xFF77837B).withOpacity(.95),
        stroke: Colors.black.withOpacity(.25));
    _poly(
        canvas,
        cam,
        [P3(x1, h - .3, z2), P3(x2, h - .3, z2), P3(x2, h, z2), P3(x1, h, z2)],
        const Color(0xFF5E685F));
    for (final px in [x1, x2]) {
      for (final pz in [z1, z2]) {
        final a = cam.project(P3(px, 0, pz));
        final b = cam.project(P3(px, h, pz));
        if (a == null || b == null) continue;
        final dd = math.max(cam.depth(P3(px, 0, pz)), .8);
        canvas.drawLine(
          a,
          b,
          Paint()
            ..color = const Color(0xFFBFC4C1)
            ..strokeWidth = (4.6 * 260 / dd).clamp(.9, 6.0).toDouble(),
        );
      }
    }
  }

  void _drawParkedCar(
      Canvas canvas, SimCamera cam, double cx, double cz, Color color) {
    _drawBox3(canvas, cam, cx, cz, 1.82, 4.5, .62, y0: .24, color: color);
    _drawBox3(canvas, cam, cx, cz, 1.62, 2.3, .56,
        y0: .86, color: const Color(0xFF2C3A44));
  }

  void _drawZebra(
      Canvas canvas, SimCamera cam, double cx, double cz, double w, double d) {
    for (var i = 0; i < 6; i++) {
      final x = cx - w / 2 + i * (w / 6) + w / 24;
      _poly(
          canvas,
          cam,
          [
            P3(x - w / 22, .022, cz - d / 2),
            P3(x + w / 22, .022, cz - d / 2),
            P3(x + w / 22, .022, cz + d / 2),
            P3(x - w / 22, .022, cz + d / 2),
          ],
          Colors.white.withOpacity(.85));
    }
  }

  void _drawTrafficLight(Canvas canvas, SimCamera cam, double x, double z) {
    final base = cam.project(P3(x, 0, z));
    final top = cam.project(P3(x, 3.4, z));
    if (base == null || top == null) return;
    final d = math.max(cam.depth(P3(x, 0, z)), .8);
    canvas.drawLine(
      base,
      top,
      Paint()
        ..color = const Color(0xFF4C565C)
        ..strokeWidth = (3.4 * 260 / d).clamp(.8, 4.0).toDouble(),
    );
    final w = (.55 * 480 / d).clamp(8.0, 44.0).toDouble();
    final box = Rect.fromCenter(
        center: top + Offset(0, -w * .9), width: w * .62, height: w * 1.7);
    canvas.drawRRect(
      RRect.fromRectAndRadius(box, Radius.circular(w * .12)),
      Paint()..color = const Color(0xFF2A3237),
    );
    for (var i = 0; i < 3; i++) {
      canvas.drawCircle(
        Offset(box.center.dx, box.top + box.height * (.2 + i * .3)),
        w * .2,
        Paint()
          ..color = i == 2 ? const Color(0xFF46C46A) : const Color(0xFF3A4349),
      );
    }
  }

  void _drawFireHydrant(Canvas canvas, SimCamera cam, double x, double z) {
    _drawBox3(canvas, cam, x, z, .34, .34, .82, color: const Color(0xFFC0392B));
  }
}
