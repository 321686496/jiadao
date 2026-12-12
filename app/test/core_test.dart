import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:jiadao/core/logic.dart';
import 'package:jiadao/core/models.dart';
import 'package:jiadao/core/repo.dart';
import 'package:jiadao/core/store.dart';
import 'package:jiadao/core/utils.dart';
import 'package:jiadao/features/simulate/engine.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('填空判定', () {
    test('归一化处理空格与标点', () {
      expect(U.normalizeFill(' 210 秒。'), '210秒');
      expect(U.normalizeFill('３０ｃｍ'), '30cm');
    });

    test('多标准答案', () {
      expect(fillCorrect('210', ['210', '二百一十']), isTrue);
      expect(fillCorrect('二百一十', ['210', '二百一十']), isTrue);
      expect(fillCorrect('210秒', ['210']), isFalse);
      expect(fillCorrect('', ['210']), isFalse);
    });

    test('中文数字转换', () {
      expect(U.chineseNumber('三十'), 30);
      expect(U.chineseNumber('一百二十'), 120);
      expect(U.chineseNumber('十五'), 15);
      expect(U.chineseNumber('abc'), null);
    });
  });

  group('计分', () {
    test('理论分数累加', () {
      expect(
          theoryScore([
            null,
            [0],
            [1],
            null
          ], 2),
          4);
    });

    test('3D 扣分与合格线', () {
      final pass = scoreSim(
        sceneId: 'garage',
        sceneName: '倒车入库',
        events: [SimEvent(1000, '压线', -10)],
        usedSec: 120,
      );
      expect(pass.score, 90);
      expect(pass.passed, isTrue);

      final fail = scoreSim(
        sceneId: 'garage',
        sceneName: '倒车入库',
        events: [SimEvent(1000, '车身出库', -100)],
        usedSec: 100,
      );
      expect(fail.score, 0);
      expect(fail.passed, isFalse);
    });

    test('试卷配置符合真实规则', () {
      expect(PaperConfig.km1.count, 100);
      expect(PaperConfig.km1.minutes, 45);
      expect(PaperConfig.km4.count, 50);
      expect(PaperConfig.km4.pointsPer, 2);
    });
  });

  group('用户数据持久化', () {
    test('编解码无损', () {
      final data = UserData(
        favorites: {'km1-0001'},
        wrong: {'km1-0002': WrongRec(count: 2, streak: 1)},
        exams: [
          ExamRecord(
            subject: 1,
            score: 94,
            passed: true,
            usedSec: 1200,
            atMs: 1730000000000,
            total: 100,
            correct: 94,
          ),
        ],
        simPassed: {'garage'},
        quizBest: 85,
        lightsBest: 9,
      );
      data.streak.days = 3;
      final decoded = UserData.decode(data.encode());
      expect(decoded.favorites.contains('km1-0001'), isTrue);
      expect(decoded.wrong['km1-0002']!.count, 2);
      expect(decoded.exams.first.score, 94);
      expect(decoded.simPassed.contains('garage'), isTrue);
      expect(decoded.quizBest, 85);
      expect(decoded.streak.days, 3);
    });

    test('损坏数据降级为空', () {
      final decoded = UserData.decode('{not-json');
      expect(decoded.exams.isEmpty, isTrue);
      expect(decoded.progressOf(1).attempts, 0);
    });

    test('逐题学习记录可无损持久化', () {
      final data = UserData();
      data.questionProgress['km1-0001'] = QuestionProgress(
        attempts: 3,
        correct: 2,
        lastAnsweredAt: 123,
      );

      final decoded = UserData.decode(data.encode());

      expect(decoded.questionProgress['km1-0001']!.attempts, 3);
      expect(decoded.questionProgress['km1-0001']!.correct, 2);
      expect(decoded.questionProgress['km1-0001']!.lastAnsweredAt, 123);
    });

    test('旧数据缺少逐题记录时降级为空', () {
      final decoded = UserData.decode('{"version":1,"profile":{"nickname":"学员"}}');

      expect(decoded.questionProgress, isEmpty);
    });
  });

  group('3D 模拟引擎', () {
    test('挂倒挡后车辆向后移动', () {
      final engine = SimEngine(Scenes.garage);
      engine.engineOn = true;
      engine.handbrake = false;
      engine.gear = 'R';
      engine.throttle = 1;
      for (var i = 0; i < 120; i++) {
        engine.update(1 / 60);
      }
      expect(engine.z, lessThan(-.2));
      expect(engine.speed, lessThan(0));
    });

    test('车身完整入库停稳即通过', () {
      final engine = SimEngine(Scenes.garage);
      engine.gear = 'N';
      engine.x = 0;
      engine.z = -9;
      engine.heading = 0;
      engine.speed = 0;
      engine.update(1 / 60);
      expect(engine.finished, isTrue);
      expect(engine.passed, isTrue);
      expect(engine.result().score, 100);
    });

    test('超时判为不合格', () {
      final engine = SimEngine(Scenes.garage);
      engine.elapsed = Scenes.garage.timeLimit + 1;
      engine.update(1 / 60);
      expect(engine.finished, isTrue);
      expect(engine.passed, isFalse);
      expect(engine.result().score, lessThan(80));
    });

    test('八个场景均具备可玩参数', () {
      expect(Scenes.all.length, 8);
      for (final s in Scenes.all) {
        expect(s.timeLimit, greaterThan(0));
        expect(s.lines.isNotEmpty || s.zones.isNotEmpty, isTrue);
        expect(s.parkingSuccess || s.finishRadius > 0, isTrue);
      }
    });

    test('方向盘拖动后保持转角并持续转向', () {
      final engine = SimEngine(Scenes.start);
      engine.engineOn = true;
      engine.handbrake = false;
      engine.gear = '1';
      engine.throttle = 1;
      engine.steerInput = .6;
      for (var i = 0; i < 120; i++) {
        engine.update(1 / 60);
      }
      expect(engine.steer, inInclusiveRange(.24, .34));
      final firstHeading = engine.heading;
      expect(firstHeading, greaterThan(0));
      // 松手（UI 不把 steerInput 复位）后仍应继续转向
      for (var i = 0; i < 60; i++) {
        engine.update(1 / 60);
      }
      expect(engine.heading, greaterThan(firstHeading));
      expect(engine.steer, greaterThan(.18));
    });

    test('默认空挡熄火，完成起步流程后才能行驶', () {
      final engine = SimEngine(Scenes.start);
      expect(engine.gear, 'N');
      expect(engine.engineOn, isFalse);
      expect(engine.handbrake, isTrue);
      expect(engine.seatbelt, isFalse);

      engine.throttle = 1;
      for (var i = 0; i < 60; i++) {
        engine.update(1 / 60);
      }
      expect(engine.speed, 0);

      expect(engine.startEngine(), isTrue);
      expect(engine.shift('1'), isFalse);
      engine.clutch = 1;
      expect(engine.shift('1'), isTrue);
      engine.clutch = 0;
      engine.handbrake = false;
      for (var i = 0; i < 120; i++) {
        engine.update(1 / 60);
      }
      expect(engine.speed, greaterThan(0));
      expect(engine.z, greaterThan(Scenes.start.startZ));
    });

    test('非空挡点火需先踩离合，换挡同样需要离合', () {
      final engine = SimEngine(Scenes.start);
      engine.gear = '1';
      expect(engine.startEngine(), isFalse);
      expect(engine.engineOn, isFalse);
      engine.clutch = 1;
      expect(engine.startEngine(), isTrue);
      expect(engine.shift('2'), isTrue);
    });

    test('松开离合不给油也能怠速蠕行', () {
      final engine = SimEngine(Scenes.start);
      engine.engineOn = true;
      engine.handbrake = false;
      engine.gear = '1';
      engine.seatbelt = true;
      engine.leftSignal = true;
      for (var i = 0; i < 120; i++) {
        engine.update(1 / 60);
      }
      expect(engine.engineOn, isTrue);
      expect(engine.speed, greaterThan(.3));
    });

    test('手刹锁止车辆，灯光与雨刷模式可用', () {
      final engine = SimEngine(Scenes.start);
      engine.engineOn = true;
      engine.handbrake = false;
      engine.gear = '1';
      engine.throttle = 1;
      for (var i = 0; i < 60; i++) {
        engine.update(1 / 60);
      }
      expect(engine.speed, greaterThan(0));

      engine.handbrake = true;
      engine.throttle = 1;
      for (var i = 0; i < 120; i++) {
        engine.update(1 / 60);
      }
      expect(engine.speed.abs(), lessThan(.1));

      engine.horn();
      expect(engine.hornTimer, greaterThan(0));
      engine.update(.5);
      expect(engine.hornTimer, 0);

      engine.wiper = WiperMode.high;
      final phase = engine.wiperPhase;
      engine.update(.2);
      expect(engine.wiperPhase, isNot(phase));

      engine.lights = LightMode.high;
      expect(engine.lights, LightMode.high);
      engine.fogLight = true;
      expect(engine.fogLight, isTrue);
    });

    test('未系安全带起步扣 10 分', () {
      final engine = SimEngine(Scenes.start);
      engine.engineOn = true;
      engine.handbrake = false;
      engine.gear = '1';
      engine.seatbelt = false;
      engine.leftSignal = true;
      engine.throttle = 1;
      for (var i = 0; i < 60; i++) {
        engine.update(1 / 60);
      }
      expect(engine.events.any((e) => e.reason.contains('安全带')), isTrue);
      expect(engine.score, 90);
    });

    test('车门未关好起步直接不合格', () {
      final engine = SimEngine(Scenes.start);
      engine.engineOn = true;
      engine.handbrake = false;
      engine.gear = '1';
      engine.seatbelt = true;
      engine.driverDoorOpen = true;
      engine.throttle = 1;
      for (var i = 0; i < 60; i++) {
        engine.update(1 / 60);
      }
      expect(engine.finished, isTrue);
      expect(engine.passed, isFalse);
      expect(engine.events.any((e) => e.reason.contains('车门')), isTrue);
    });

    test('行驶中开启车门直接不合格', () {
      final engine = SimEngine(Scenes.start);
      engine.engineOn = true;
      engine.handbrake = false;
      engine.gear = '1';
      engine.seatbelt = true;
      engine.throttle = 1;
      for (var i = 0; i < 60; i++) {
        engine.update(1 / 60);
      }
      engine.driverDoorOpen = true;
      engine.update(1 / 60);
      expect(engine.finished, isTrue);
      expect(engine.passed, isFalse);
    });

    test('视角默认车内且支持车内 / 车外 / 俯视三态', () {
      final engine = SimEngine(Scenes.start);
      expect(engine.view, SimView.first);
      engine.view = SimView.chase;
      expect(engine.view, SimView.chase);
      engine.view = SimView.top;
      expect(engine.view, SimView.top);
    });
  });

  group('内置内容资源', () {
    test('错题连对 2 次自动移出', () async {
      SharedPreferences.setMockInitialValues({});
      final repo = await ContentRepo.load();
      final store = await AppStore.load(repo);
      final q = repo.km1.all.first;

      store.recordPracticeAnswer(q, 1, false);
      expect(store.data.wrong.containsKey(q.id), isTrue);
      expect(store.data.progressOf(1).attempts, 1);

      store.recordPracticeAnswer(q, 1, true);
      expect(store.data.wrong[q.id]!.streak, 1);

      store.recordPracticeAnswer(q, 1, true);
      expect(store.data.wrong.containsKey(q.id), isFalse);
      expect(store.data.progressOf(1).correct, 2);
      await store.saveNow();
    });

    test('题库与内容均可加载且答案合法', () async {
      final repo = await ContentRepo.load();
      expect(repo.km1.all.length, 500);
      expect(repo.km4.all.length, 400);
      expect(repo.practical.km2.length, 5);
      expect(repo.practical.km3.length, 17);
      expect(repo.practical.lights.length, 10);
      expect(repo.quiz.length, 120);
      expect(repo.articles.length, 26);
      expect(repo.topics.length, 8);

      final ids = <String>{};
      for (final q in [...repo.km1.all, ...repo.km4.all]) {
        expect(ids.add(q.id), isTrue, reason: '题目 ID 重复：${q.id}');
        for (final i in q.answer) {
          expect(i >= 0 && i < q.options.length, isTrue,
              reason: '答案下标越界：${q.id}');
        }
      }
      for (final q in repo.quiz) {
        if (!q.isFill) {
          for (final i in q.answer) {
            expect(i >= 0 && i < q.options.length, isTrue,
                reason: '实操题答案越界：${q.id}');
          }
        } else {
          expect(q.accept.isNotEmpty, isTrue, reason: '填空题缺少答案：${q.id}');
        }
      }
    });

    test('答题后同时更新科目与逐题记录', () async {
      SharedPreferences.setMockInitialValues({});
      final repo = await ContentRepo.load();
      final store = await AppStore.load(repo);
      final q = repo.km1.all.first;

      store.recordPracticeAnswer(q, 1, true);

      expect(store.data.progressOf(1).attempts, 1);
      expect(store.questionProgressOf(q.id).attempts, 1);
      expect(store.questionProgressOf(q.id).correct, 1);
      expect(store.questionAccuracy(q.id), 100);
      await store.saveNow();
    });
  });
}
