import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jiadao/features/simulate/car_catalog.dart';
import 'package:jiadao/features/simulate/sim_page.dart';

final GlobalKey _boundaryKey = GlobalKey();

Future<void> _pumpUntilSpritesLoaded(WidgetTester tester) async {
  // 车模 PNG 由 rootBundle 异步解码，解码完成后的 setState 需要真实时间，
  // 否则截图会停留在上一帧（尚未加载车模）的画面上。
  for (var attempt = 0; attempt < 20; attempt++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
    await tester.pump(const Duration(milliseconds: 16));
  }
}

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

Widget _wrap(String carId) {
  return RepaintBoundary(
    key: _boundaryKey,
    child: MaterialApp(home: SimPage(sceneId: 'start', carId: carId)),
  );
}

void main() {
  testWidgets('全部车型画面', (tester) async {
    tester.binding.window.physicalSizeTestValue = const Size(844, 390);
    tester.binding.window.devicePixelRatioTestValue = 1.0;
    addTearDown(tester.binding.window.clearPhysicalSizeTestValue);
    addTearDown(tester.binding.window.clearDevicePixelRatioTestValue);

    for (final car in kSimCars) {
      await tester.pumpWidget(_wrap(car.id));
      await tester.pump();
      await _pumpUntilSpritesLoaded(tester);

      await tester.tap(find.byKey(const ValueKey('sim-view')));
      await tester.pump(const Duration(milliseconds: 32));
      await _savePng(tester, 'test/gallery/${car.id}_chase.png');

      await tester.tap(find.byKey(const ValueKey('sim-view')));
      await tester.pump(const Duration(milliseconds: 16));
      await tester.tap(find.byKey(const ValueKey('sim-view')));
      await tester.pump(const Duration(milliseconds: 32));
      await _savePng(tester, 'test/gallery/${car.id}_cockpit.png');

      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    }
  });
}