import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jiadao/features/simulate/engine.dart';
import 'package:jiadao/features/simulate/sim_page.dart';

void main() {
  testWidgets('方向盘拖动后保持转角，视角可循环切换', (tester) async {
    tester.binding.window.physicalSizeTestValue = const Size(390, 780);
    tester.binding.window.devicePixelRatioTestValue = 1.0;
    addTearDown(tester.binding.window.clearPhysicalSizeTestValue);
    addTearDown(tester.binding.window.clearDevicePixelRatioTestValue);

    await tester
        .pumpWidget(const MaterialApp(home: SimPage(sceneId: 'garage')));
    await tester.pump();

    expect(find.textContaining('车内视角'), findsOneWidget);
    expect(find.text('方向盘居中'), findsOneWidget);

    // 上车检查清单与点火开关
    expect(find.textContaining('系安全带'), findsWidgets);
    await tester.tap(find.text('点火'));
    await tester.pump();
    expect(find.text('已点火'), findsOneWidget);

    // 离合踏板点按切换，踩下后可以挂 1 挡
    await tester.tap(find.text('离合'));
    await tester.pump();
    expect(find.text('踩下'), findsOneWidget);
    await tester.tap(find.text('1'));
    await tester.pump();
    expect(find.text('踩下'), findsOneWidget);

    // 拖动方向盘并松手
    final wheel = find.byKey(const ValueKey('sim-wheel'));
    expect(wheel, findsOneWidget);
    final gesture = await tester.startGesture(tester.getCenter(wheel));
    await gesture.moveBy(const Offset(70, 0));
    await tester.pump();
    await gesture.up();
    // 让双击识别的计时器走完，避免测试结束时残留 Timer
    await tester.pump(const Duration(milliseconds: 400));

    // 松手后转角保留，不自动回正
    expect(find.textContaining('°'), findsOneWidget);
    expect(find.text('方向盘居中'), findsNothing);

    // 点击“回正”后归零
    await tester.tap(find.text('回正'));
    await tester.pump();
    expect(find.text('方向盘居中'), findsOneWidget);

    // 视角循环：车内 → 车外 → 俯视 → 车内
    final viewButton = find.byKey(const ValueKey('sim-view'));
    await tester.tap(viewButton);
    await tester.pump();
    expect(find.textContaining('车外视角'), findsOneWidget);

    await tester.tap(viewButton);
    await tester.pump();
    expect(find.textContaining('俯视视角'), findsOneWidget);

    await tester.tap(viewButton);
    await tester.pump();
    expect(find.textContaining('车内视角'), findsOneWidget);
  });

  testWidgets('拖动场景可以环视并回正', (tester) async {
    tester.binding.window.physicalSizeTestValue = const Size(844, 390);
    tester.binding.window.devicePixelRatioTestValue = 1.0;
    addTearDown(tester.binding.window.clearPhysicalSizeTestValue);
    addTearDown(tester.binding.window.clearDevicePixelRatioTestValue);

    await tester
        .pumpWidget(const MaterialApp(home: SimPage(sceneId: 'garage')));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byKey(const ValueKey('sim-canvas')), findsOneWidget);
    expect(find.byKey(const ValueKey('sim-view-reset')), findsNothing);

    await tester.drag(
        find.byKey(const ValueKey('sim-canvas')), const Offset(120, 30));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.textContaining('环视中'), findsOneWidget);
    expect(find.byKey(const ValueKey('sim-view-reset')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('sim-view-reset')));
    await tester.pump(const Duration(milliseconds: 500));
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

  testWidgets('点按检查清单后可起步蠕行', (tester) async {
    tester.binding.window.physicalSizeTestValue = const Size(390, 844);
    tester.binding.window.devicePixelRatioTestValue = 1.0;
    addTearDown(tester.binding.window.clearPhysicalSizeTestValue);
    addTearDown(tester.binding.window.clearDevicePixelRatioTestValue);

    await tester.pumpWidget(const MaterialApp(home: SimPage(sceneId: 'start')));
    await tester.pump();
    expect(find.text('0'), findsOneWidget);

    await tester.tap(find.text('点火'));
    await tester.pump();
    await tester.tap(find.text('系安全带'));
    await tester.pump();
    await tester.tap(find.textContaining('踩离合挂'));
    await tester.pump();
    await tester.tap(find.textContaining('放下手刹'));
    await tester.pump();

    for (var i = 0; i < 90; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(find.text('0'), findsNothing);
  });

  testWidgets('横屏仪表台布局无溢出，操作可用', (tester) async {
    tester.binding.window.physicalSizeTestValue = const Size(844, 390);
    tester.binding.window.devicePixelRatioTestValue = 1.0;
    addTearDown(tester.binding.window.clearPhysicalSizeTestValue);
    addTearDown(tester.binding.window.clearDevicePixelRatioTestValue);

    await tester.pumpWidget(const MaterialApp(home: SimPage(sceneId: 'start')));
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(find.text('点火'), findsOneWidget);

    await tester.tap(find.text('点火'));
    await tester.pump();
    expect(find.text('已点火'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
