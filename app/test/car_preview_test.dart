import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jiadao/features/simulate/sim_page.dart';

final GlobalKey _boundaryKey = GlobalKey();

Future<void> _savePng(WidgetTester tester, String path) async {
  final RenderRepaintBoundary boundary = _boundaryKey.currentContext!.findRenderObject()!
      as RenderRepaintBoundary;
  await tester.runAsync(() async {
    final ui.Image image = await boundary.toImage(pixelRatio: 1);
    final ByteData? data = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    if (data == null) return;
    final File file = File(path);
    await file.parent.create(recursive: true);
    await file.writeAsBytes(data.buffer.asUint8List(), flush: true);
  });
}

void main() {
  testWidgets('车型预览截图', (tester) async {
    tester.binding.window.physicalSizeTestValue = const Size(844, 390);
    tester.binding.window.devicePixelRatioTestValue = 1.0;
    addTearDown(tester.binding.window.clearPhysicalSizeTestValue);
    addTearDown(tester.binding.window.clearDevicePixelRatioTestValue);

    await tester.pumpWidget(RepaintBoundary(
      key: _boundaryKey,
      child: const MaterialApp(
        home: SimPage(sceneId: 'start', carId: 'bmw_m4_f82'),
      ),
    ));
    await tester.pump();
    for (var attempt = 0; attempt < 20; attempt++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
      await tester.pump(const Duration(milliseconds: 16));
    }

    await tester.tap(find.byKey(const ValueKey('sim-view')));
    await tester.pump(const Duration(milliseconds: 32));
    await _savePng(tester, 'test/goldens/chase.png');

    await tester.tap(find.byKey(const ValueKey('sim-view')));
    await tester.pump(const Duration(milliseconds: 16));
    await tester.tap(find.byKey(const ValueKey('sim-view')));
    await tester.pump(const Duration(milliseconds: 32));
    await _savePng(tester, 'test/goldens/cockpit.png');
  });

  testWidgets('座舱贴图单独预览', (tester) async {
    tester.binding.window.physicalSizeTestValue = const Size(844, 390);
    tester.binding.window.devicePixelRatioTestValue = 1.0;
    addTearDown(tester.binding.window.clearPhysicalSizeTestValue);
    addTearDown(tester.binding.window.clearDevicePixelRatioTestValue);
    await tester.pumpWidget(RepaintBoundary(
      key: _boundaryKey,
      child: const MaterialApp(
        home: Scaffold(
          backgroundColor: Color(0xFF330000),
          body: Image(image: AssetImage('assets/models/car/bmw_m4_f82/cockpit.png'), fit: BoxFit.fill),
        ),
      ),
    ));
    await tester.pump();
    for (var attempt = 0; attempt < 10; attempt++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await _savePng(tester, 'test/goldens/cockpit_only.png');
  });
}