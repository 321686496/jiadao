const fs=require('fs');const p='app/test/sim_interaction_test.dart';let s=fs.readFileSync(p,'utf8').replace(/\r\n/g,'\n');if(!s.includes("import 'package:jiadao/features/simulate/engine.dart';"))s=s.replace("import 'package:jiadao/features/simulate/sim_page.dart';","import 'package:jiadao/features/simulate/engine.dart';\nimport 'package:jiadao/features/simulate/sim_page.dart';");
const anchor="  testWidgets('点按检查清单后可起步蠕行', (tester) async {";
const add=`  testWidgets('拖动场景可以环视并回正', (tester) async {
    tester.binding.window.physicalSizeTestValue = const Size(844, 390);
    tester.binding.window.devicePixelRatioTestValue = 1.0;
    addTearDown(tester.binding.window.clearPhysicalSizeTestValue);
    addTearDown(tester.binding.window.clearDevicePixelRatioTestValue);

    await tester.pumpWidget(const MaterialApp(home: SimPage(sceneId: 'garage')));
    await tester.pump();
    expect(find.byKey(const ValueKey('sim-canvas')), findsOneWidget);
    expect(find.byKey(const ValueKey('sim-view-reset')), findsNothing);

    await tester.drag(find.byKey(const ValueKey('sim-canvas')), const Offset(120, 30));
    await tester.pump();
    expect(find.textContaining('环视中'), findsOneWidget);
    expect(find.byKey(const ValueKey('sim-view-reset')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('sim-view-reset')));
    await tester.pump();
    expect(find.textContaining('环视中'), findsNothing);
    expect(find.byKey(const ValueKey('sim-view-reset')), findsNothing);
  });

  test('高速时自动收窄转向角', () {
    final low = SimEngine(Scenes.garage)
      ..engineOn = true
      ..handbrake = false
      ..gear = '1'
      ..steerInput = 1
      ..speed = 1;
    final high = SimEngine(Scenes.garage)
      ..engineOn = true
      ..handbrake = false
      ..gear = '5'
      ..steerInput = 1
      ..speed = 18;
    low.update(.35);
    high.update(.35);
    expect(high.steer, lessThan(low.steer));
    expect(high.steer, lessThan(.36));
  });

`;
if(!s.includes(anchor))throw new Error('anchor missing');s=s.replace(anchor,add+anchor);fs.writeFileSync(p,s);console.log('tests added');
