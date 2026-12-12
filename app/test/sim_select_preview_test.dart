import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:jiadao/core/repo.dart';
import 'package:jiadao/core/store.dart';
import 'package:jiadao/core/theme.dart';
import 'package:jiadao/features/simulate/sim_car_picker.dart';
import 'package:jiadao/features/simulate/sim_select_page.dart';
import 'package:jiadao/widgets/shell.dart';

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
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('选车页预览', (tester) async {
    tester.binding.window.physicalSizeTestValue = const Size(390, 844);
    tester.binding.window.devicePixelRatioTestValue = 1.0;
    addTearDown(tester.binding.window.clearPhysicalSizeTestValue);
    addTearDown(tester.binding.window.clearDevicePixelRatioTestValue);

    SharedPreferences.setMockInitialValues({});
    late AppStore store;
    await tester.runAsync(() async {
      final repo = await ContentRepo.load();
      store = await AppStore.load(repo);
    });

    await tester.pumpWidget(RepaintBoundary(
      key: _boundaryKey,
      child: StoreScope(
        store: store,
        child: MaterialApp(theme: AppTheme.build(false), home: const SimSelectPage()),
      ),
    ));
    await tester.pump();
    for (var attempt = 0; attempt < 20; attempt++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await _savePng(tester, 'test/goldens/sim_select.png');

    await tester.ensureVisible(find.byType(SimCarPicker));
    await tester.pump(const Duration(milliseconds: 300));
    for (var attempt = 0; attempt < 8; attempt++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await _savePng(tester, 'test/goldens/sim_select_cars.png');
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    await store.saveNow();
  });
}