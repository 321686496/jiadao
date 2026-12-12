import 'models.dart';
import '../widgets/primitives.dart';

class Achievement {
  final String id;
  final String name;
  final String desc;
  final AppIconKind icon;
  final bool Function(UserData) check;
  const Achievement(this.id, this.name, this.desc, this.icon, this.check);
}

class Achievements {
  static final all = <Achievement>[
    Achievement('first_exam', '初次上路', '完成第一次模拟考试', AppIconKind.flag,
        (d) => d.exams.isNotEmpty),
    Achievement('km1_pass', '科目一通关', '科目一模拟考达到 90 分', AppIconKind.trophy,
        (d) => d.exams.any((e) => e.subject == 1 && e.passed)),
    Achievement('km1_full', '满分学员', '科目一模拟考拿到 100 分', AppIconKind.star,
        (d) => d.exams.any((e) => e.subject == 1 && e.score >= 100)),
    Achievement('km4_pass', '文明驾驶', '科目四模拟考达到 90 分', AppIconKind.check,
        (d) => d.exams.any((e) => e.subject == 4 && e.passed)),
    Achievement('q100', '百题斩', '累计答题 100 题', AppIconKind.book,
        (d) => d.progress.values.fold<int>(0, (s, p) => s + p.attempts) >= 100),
    Achievement('streak7', '七日不断', '连续学习 7 天', AppIconKind.flame,
        (d) => d.streak.days >= 7),
    Achievement('wrong_clear', '错题清零', '答题 50 题后清空错题本', AppIconKind.refresh,
        (d) => d.wrong.isEmpty &&
            d.progress.values.fold<int>(0, (s, p) => s + p.attempts) >= 50),
    Achievement('sim_garage', '一把入库', '3D 倒车入库合格', AppIconKind.wheel,
        (d) => d.simPassed.contains('garage')),
    Achievement('sim_all', '场地全通', '通关全部 8 个 3D 场景', AppIconKind.target,
        (d) => d.simPassed.containsAll(const [
              'garage', 'side', 'slope', 'rightangle', 'curve', 'start', 'crossroad', 'parking',
            ])),
    Achievement('quiz_pass', '实操过关', '答题式实操考场达到 80 分', AppIconKind.flag,
        (d) => d.quizBest >= 80),
    Achievement('light_master', '灯光满分', '灯光模拟 10 题全部答对', AppIconKind.light,
        (d) => d.lightsBest >= 10),
    Achievement('article10', '路书读者', '阅读 10 篇进阶文章', AppIconKind.road,
        (d) => d.readArticles.length >= 10),
  ];

  static Achievement? byId(String id) {
    for (final a in all) {
      if (a.id == id) return a;
    }
    return null;
  }
}
