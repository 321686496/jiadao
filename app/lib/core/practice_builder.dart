import 'dart:math';

import 'models.dart';
import 'theory_query.dart';
import 'utils.dart';

enum PracticeMode {
  sequence,
  chapter,
  random,
  wrong,
  favorite,
  undone,
  exam,
  type,
  knowledge,
}

class PracticeSetBuilder {
  static List<Question> build({
    required TheoryBank bank,
    required PracticeMode mode,
    String chapterId = '',
    String type = '',
    String knowledgePointId = '',
    int? count,
    int? seed,
    Set<String> done = const {},
    Set<String> wrong = const {},
    Set<String> favorites = const {},
  }) {
    final index = QuestionIndex.of(bank);
    final filter = QuestionFilter(
      subject: bank.subject,
      chapterId: chapterId,
      knowledgePointId: knowledgePointId,
      type: type,
      status: _statusFor(mode),
      done: done,
      wrong: wrong,
      favorites: favorites,
    );
    var pool = index.filter(filter);

    if (mode == PracticeMode.exam) {
      final wanted = count ?? (bank.subject == 4 ? 50 : 100);
      return _buildExam(bank, wanted, seed);
    }

    if (mode == PracticeMode.random) {
      pool = U.shuffled(pool, seed: seed);
    }

    final limit = count ?? (mode == PracticeMode.random ? 20 : pool.length);
    if (pool.length > limit) pool = pool.sublist(0, limit);
    return pool;
  }

  static QuestionStatus _statusFor(PracticeMode mode) {
    switch (mode) {
      case PracticeMode.wrong:
        return QuestionStatus.wrong;
      case PracticeMode.favorite:
        return QuestionStatus.favorite;
      case PracticeMode.undone:
        return QuestionStatus.undone;
      case PracticeMode.sequence:
      case PracticeMode.chapter:
      case PracticeMode.random:
      case PracticeMode.exam:
      case PracticeMode.type:
      case PracticeMode.knowledge:
        return QuestionStatus.all;
    }
  }

  static List<Question> _buildExam(TheoryBank bank, int count, int? seed) {
    final all = U.shuffled(bank.all, seed: seed);
    if (all.isEmpty || count <= 0) return const [];
    final target = min(count, all.length);
    final selected = <Question>[];

    if (bank.subject == 4) {
      final quota = max(1, (target * .3).round());
      selected.addAll(all.where((q) => q.isMultiple).take(quota));
    }

    final selectedIds = selected.map((q) => q.id).toSet();
    final preferred = bank.subject == 4
        ? all.where((q) => !q.isMultiple)
        : all.where((q) => true);
    for (final q in preferred) {
      if (selected.length >= target) break;
      if (selectedIds.add(q.id)) selected.add(q);
    }
    if (selected.length < target) {
      for (final q in all) {
        if (selected.length >= target) break;
        if (selectedIds.add(q.id)) selected.add(q);
      }
    }
    return U.shuffled(selected, seed: seed);
  }
}
