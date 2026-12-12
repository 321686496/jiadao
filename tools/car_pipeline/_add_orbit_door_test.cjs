const fs=require('fs');const p='app/test/sim_scene_gallery_test.dart';let s=fs.readFileSync(p,'utf8').replace(/\r\n/g,'\n');if(s.includes('环视开门预览'))process.exit(0);const idx=s.lastIndexOf('\n}');const add=`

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
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 60)));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await tester.tap(find.byKey(const ValueKey('sim-view')));
    await tester.pump(const Duration(milliseconds: 500));
    final doorChip = find.textContaining('车门·更多');
    if (doorChip.evaluate().isNotEmpty) {
      await tester.tap(doorChip.first);
      await tester.pump(const Duration(milliseconds: 500));
      final leftDoor = find.text('左前门');
      if (leftDoor.evaluate().isNotEmpty) {
        await tester.tap(leftDoor.first);
        await tester.pump(const Duration(milliseconds: 700));
      }
    }
    await tester.drag(find.byKey(const ValueKey('sim-canvas')), const Offset(-105, 0));
    await tester.pump(const Duration(milliseconds: 700));
    await _save(tester, 'test/scenes/drive_orbit_door.png');
  });
`;s=s.slice(0,idx)+add+s.slice(idx);fs.writeFileSync(p,s);console.log('orbit door preview added');
