import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jiadao/features/simulate/engine.dart';
import 'package:jiadao/features/simulate/sim_page.dart';

final GlobalKey _key = GlobalKey();

Future<void> _save(WidgetTester tester, String path) async {
  final boundary =
      _key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 1);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    if (data == null) return;
    final file = File(path);
    await file.parent.create(recursive: true);
    await file.writeAsBytes(data.buffer.asUint8List(), flush: true);
  });
}

void main() {
  const scenes = [
    'garage',
    'side',
    'slope',
    'rightangle',
    'curve',
    'start',
    'crossroad',
    'parking'
  ];
  for (final scene in scenes) {
    testWidgets('场景预览 $scene', (tester) async {
      tester.binding.window.physicalSizeTestValue = const Size(844, 390);
      tester.binding.window.devicePixelRatioTestValue = 1.0;
      addTearDown(tester.binding.window.clearPhysicalSizeTestValue);
      addTearDown(tester.binding.window.clearDevicePixelRatioTestValue);

      await tester.pumpWidget(RepaintBoundary(
        key: _key,
        child: MaterialApp(home: SimPage(sceneId: scene, carId: 'bmw_530li')),
      ));
      await tester.pump();
      for (var i = 0; i < 20; i++) {
        await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 60)));
        await tester.pump(const Duration(milliseconds: 16));
      }
      await tester.tap(find.byKey(const ValueKey('sim-view')));
      await tester.pump(const Duration(milliseconds: 32));
      await _save(tester, 'test/scenes/$scene.png');
    });
  }

  testWidgets('转向姿态预览', (tester) async {
    tester.binding.window.physicalSizeTestValue = const Size(844, 390);
    tester.binding.window.devicePixelRatioTestValue = 1.0;
    addTearDown(tester.binding.window.clearPhysicalSizeTestValue);
    addTearDown(tester.binding.window.clearDevicePixelRatioTestValue);

    await tester.pumpWidget(RepaintBoundary(
      key: _key,
      child: const MaterialApp(
          home: SimPage(sceneId: 'start', carId: 'bmw_530li')),
    ));
    await tester.pump();
    for (var i = 0; i < 20; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 60)));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await tester.tap(find.byKey(const ValueKey('sim-view')));
    await tester.pump(const Duration(milliseconds: 32));
    await tester.drag(
        find.byKey(const ValueKey('sim-wheel')), const Offset(95, 0));
    await tester.pump(const Duration(milliseconds: 500));
    await _save(tester, 'test/scenes/drive_chase.png');

    await tester.tap(find.byKey(const ValueKey('sim-view')));
    await tester.pump(const Duration(milliseconds: 500));
    await _save(tester, 'test/scenes/drive_top.png');
  });

  testWidgets('环视开门预览', (tester) async {
    tester.binding.window.physicalSizeTestValue = const Size(844, 390);
    tester.binding.window.devicePixelRatioTestValue = 1.0;
    addTearDown(tester.binding.window.clearPhysicalSizeTestValue);
    addTearDown(tester.binding.window.clearDevicePixelRatioTestValue);

    await tester.pumpWidget(RepaintBoundary(
      key: _key,
      child: const MaterialApp(
          home: SimPage(sceneId: 'start', carId: 'bmw_530li')),
    ));
    await tester.pump();
    for (var i = 0; i < 20; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 60)));
      await tester.pump(const Duration(milliseconds: 16));
    }
    final scenePaint = find
        .byWidgetPredicate((w) => w is CustomPaint && w.painter is SimPainter);
    final painter =
        tester.widget<CustomPaint>(scenePaint.first).painter! as SimPainter;
    painter.engine.view = SimView.chase;
    painter.engine.driverDoorOpen = true;
    painter.engine.update(.2);
    painter.engine.update(.2);
    painter.engine.orbitView(-120, 0);
    await tester.pump(const Duration(milliseconds: 32));
    await _save(tester, 'test/scenes/drive_orbit_door.png');
  });
}
