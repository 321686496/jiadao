import 'models.dart';

class TypeInsight {
  final String type;
  final int total;
  final int attempts;
  final int correct;

  const TypeInsight({
    required this.type,
    required this.total,
    this.attempts = 0,
    this.correct = 0,
  });

  int get accuracy => attempts == 0 ? 0 : (correct * 100 / attempts).round();
}

class ChapterInsight {
  final String id;
  final String title;
  final int total;
  final int done;
  final int attempts;
  final int correct;

  const ChapterInsight({
    required this.id,
    required this.title,
    required this.total,
    this.done = 0,
    this.attempts = 0,
    this.correct = 0,
  });

  int get accuracy => attempts == 0 ? 0 : (correct * 100 / attempts).round();
  double get progress => total == 0 ? 0 : (done / total).clamp(0.0, 1.0);
}

class KnowledgeInsight {
  final String id;
  final String title;
  final int total;
  final int attempts;
  final int correct;

  const KnowledgeInsight({
    required this.id,
    required this.title,
    required this.total,
    this.attempts = 0,
    this.correct = 0,
  });

  int get accuracy => attempts == 0 ? 0 : (correct * 100 / attempts).round();
}

class BankInsights {
  static const typeOrder = ['single', 'multiple', 'judge'];

  static String typeLabel(String type) {
    switch (type) {
      case 'multiple':
        return '多选题';
      case 'judge':
        return '判断题';
      default:
        return '单选题';
    }
  }

  static List<TypeInsight> typeStats(
    TheoryBank bank, {
    Map<String, int> attempts = const {},
    Map<String, int> correct = const {},
  }) {
    final grouped = <String, List<Question>>{};
    for (final q in bank.all) {
      grouped.putIfAbsent(q.type, () => <Question>[]).add(q);
    }
    final types = grouped.keys.toList()
      ..sort((a, b) => typeOrder.indexOf(a).compareTo(typeOrder.indexOf(b)));
    return types.map((type) {
      final qs = grouped[type]!;
      var a = 0;
      var c = 0;
      for (final q in qs) {
        a += attempts[q.id] ?? 0;
        c += correct[q.id] ?? 0;
      }
      return TypeInsight(type: type, total: qs.length, attempts: a, correct: c);
    }).toList();
  }

  static List<ChapterInsight> chapterStats(
    TheoryBank bank, {
    Set<String> done = const {},
    Map<String, int> attempts = const {},
    Map<String, int> correct = const {},
  }) {
    return bank.chapters.map((chapter) {
      var a = 0;
      var c = 0;
      for (final q in chapter.questions) {
        a += attempts[q.id] ?? 0;
        c += correct[q.id] ?? 0;
      }
      return ChapterInsight(
        id: chapter.id,
        title: chapter.title,
        total: chapter.questions.length,
        done: chapter.questions.where((q) => done.contains(q.id)).length,
        attempts: a,
        correct: c,
      );
    }).toList();
  }

  static List<KnowledgeInsight> weakestKnowledgePoints(
    TheoryBank bank, {
    int limit = 5,
    Map<String, int> attempts = const {},
    Map<String, int> correct = const {},
  }) {
    final grouped = <String, List<Question>>{};
    for (final q in bank.all) {
      final id = q.knowledgePointId.isNotEmpty
          ? q.knowledgePointId
          : 'tag:${q.tags.isEmpty ? "综合知识" : q.tags.first}';
      grouped.putIfAbsent(id, () => <Question>[]).add(q);
    }
    final result = grouped.entries.map((entry) {
      final qs = entry.value;
      var a = 0;
      var c = 0;
      for (final q in qs) {
        a += attempts[q.id] ?? 0;
        c += correct[q.id] ?? 0;
      }
      final title = qs.first.knowledgePoint.isNotEmpty
          ? qs.first.knowledgePoint
          : (qs.first.tags.isEmpty ? '综合知识' : qs.first.tags.first);
      return KnowledgeInsight(
        id: entry.key,
        title: title,
        total: qs.length,
        attempts: a,
        correct: c,
      );
    }).toList()
      ..sort((a, b) {
        final byAccuracy = a.accuracy.compareTo(b.accuracy);
        return byAccuracy != 0 ? byAccuracy : a.id.compareTo(b.id);
      });
    return result.take(limit).toList();
  }
}
