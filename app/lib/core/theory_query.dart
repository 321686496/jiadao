import 'models.dart';

enum QuestionStatus { all, undone, wrong, favorite }

class QuestionFilter {
  final int subject;
  final String chapterId;
  final String knowledgePointId;
  final String type;
  final QuestionStatus status;
  final String keyword;
  final int? difficulty;
  final Set<String> done;
  final Set<String> wrong;
  final Set<String> favorites;

  const QuestionFilter({
    required this.subject,
    this.chapterId = '',
    this.knowledgePointId = '',
    this.type = '',
    this.status = QuestionStatus.all,
    this.keyword = '',
    this.difficulty,
    this.done = const {},
    this.wrong = const {},
    this.favorites = const {},
  });

  QuestionFilter copyWith({
    int? subject,
    String? chapterId,
    String? knowledgePointId,
    String? type,
    QuestionStatus? status,
    String? keyword,
    int? difficulty,
    bool clearDifficulty = false,
    Set<String>? done,
    Set<String>? wrong,
    Set<String>? favorites,
  }) {
    return QuestionFilter(
      subject: subject ?? this.subject,
      chapterId: chapterId ?? this.chapterId,
      knowledgePointId: knowledgePointId ?? this.knowledgePointId,
      type: type ?? this.type,
      status: status ?? this.status,
      keyword: keyword ?? this.keyword,
      difficulty: clearDifficulty ? null : (difficulty ?? this.difficulty),
      done: done ?? this.done,
      wrong: wrong ?? this.wrong,
      favorites: favorites ?? this.favorites,
    );
  }
}

class QuestionIndex {
  final TheoryBank bank;
  final List<Question> _all;
  final Map<String, Question> _byId;

  QuestionIndex._(this.bank, this._all, this._byId);

  factory QuestionIndex.of(TheoryBank bank) {
    final all = bank.all;
    return QuestionIndex._(
      bank,
      all,
      {for (final q in all) q.id: q},
    );
  }

  List<Question> get all => List<Question>.unmodifiable(_all);

  Question? byId(String id) => _byId[id];

  List<Question> filter(QuestionFilter filter) {
    final keyword = filter.keyword.trim().toLowerCase();
    return _all.where((q) {
      if (filter.chapterId.isNotEmpty) {
        final chapter = bank.chapterOf(q.id);
        if (chapter == null || chapter.id != filter.chapterId) return false;
      }
      if (filter.knowledgePointId.isNotEmpty &&
          q.knowledgePointId != filter.knowledgePointId) {
        return false;
      }
      if (filter.type.isNotEmpty && q.type != filter.type) return false;
      if (filter.difficulty != null && q.difficulty != filter.difficulty) {
        return false;
      }
      switch (filter.status) {
        case QuestionStatus.all:
          break;
        case QuestionStatus.undone:
          if (filter.done.contains(q.id)) return false;
          break;
        case QuestionStatus.wrong:
          if (!filter.wrong.contains(q.id)) return false;
          break;
        case QuestionStatus.favorite:
          if (!filter.favorites.contains(q.id)) return false;
          break;
      }
      if (keyword.isEmpty) return true;
      final haystack = [
        q.stem,
        q.explain,
        q.citation,
        q.knowledgePoint,
        q.tags.join(' '),
        q.options.join(' '),
      ].join(' ').toLowerCase();
      return haystack.contains(keyword);
    }).toList();
  }
}
