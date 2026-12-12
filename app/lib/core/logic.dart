import 'dart:math';
import 'utils.dart';

class SimEvent {
  final int atMs;
  final String reason;
  final int delta;
  SimEvent(this.atMs, this.reason, this.delta);
}

class SimResult {
  final int score;
  final bool passed;
  final List<SimEvent> events;
  final int usedSec;
  final String sceneId;
  final String sceneName;
  SimResult({
    required this.score,
    required this.passed,
    required this.events,
    required this.usedSec,
    required this.sceneId,
    required this.sceneName,
  });
}

/// 3D 场景判定：100 分起扣，80 分合格
SimResult scoreSim({
  required String sceneId,
  required String sceneName,
  required List<SimEvent> events,
  required int usedSec,
}) {
  var score = 100;
  for (final e in events) {
    score += e.delta;
  }
  if (score < 0) score = 0;
  return SimResult(
    score: score,
    passed: score >= 80,
    events: events,
    usedSec: usedSec,
    sceneId: sceneId,
    sceneName: sceneName,
  );
}

/// 理论试卷组卷
List<int> pickIndexes(int total, int count, {int? seed, Set<int> exclude = const {}}) {
  final pool = <int>[];
  for (var i = 0; i < total; i++) {
    if (!exclude.contains(i)) pool.add(i);
  }
  pool.shuffle(Random(seed));
  if (pool.length >= count) return pool.sublist(0, count);
  final rest = <int>[for (var i = 0; i < total; i++) if (!pool.contains(i)) i]..shuffle(Random(seed ?? 7));
  return [...pool, ...rest].sublist(0, min(count, total));
}

class PaperConfig {
  final int subject;
  final int count;
  final int minutes;
  final int pointsPer;
  final int passScore;
  const PaperConfig(this.subject, this.count, this.minutes, this.pointsPer, this.passScore);

  static const km1 = PaperConfig(1, 100, 45, 1, 90);
  static const km4 = PaperConfig(4, 50, 30, 2, 90);
  static PaperConfig of(int subject) => subject == 4 ? km4 : km1;
}

/// 填空归一化判定
bool fillCorrect(String input, List<String> accept) => U.fillMatches(input, accept);

int theoryScore(List<List<int>?> answers, int pointsPer) {
  var score = 0;
  for (final a in answers) {
    if (a != null && a.isNotEmpty) score += pointsPer;
  }
  return score;
}
