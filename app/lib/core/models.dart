import 'dart:convert';

/// ---------- 内容模型 ----------

class QuestionMedia {
  final String type;
  final String asset;
  final String alt;
  final String caption;

  const QuestionMedia({
    required this.type,
    required this.asset,
    required this.alt,
    this.caption = '',
  });

  factory QuestionMedia.fromJson(Map<String, dynamic> j) => QuestionMedia(
    type: (j['type'] as String?) ?? 'image',
    asset: (j['asset'] as String?) ?? '',
    alt: (j['alt'] as String?) ?? '',
    caption: (j['caption'] as String?) ?? '',
  );
}

class Question {
  final String id;
  final String type; // single | multiple | judge
  final String stem;
  final List<String> options;
  final List<int> answer;
  final String explain;
  final String citation;
  final List<String> tags;
  final String knowledgePointId;
  final String knowledgePoint;
  final int difficulty;
  final String sourceType;
  final String reviewStatus;
  final QuestionMedia? media;

  const Question({
    required this.id,
    required this.type,
    required this.stem,
    required this.options,
    required this.answer,
    required this.explain,
    required this.citation,
    required this.tags,
    this.knowledgePointId = '',
    this.knowledgePoint = '',
    this.difficulty = 2,
    this.sourceType = 'original',
    this.reviewStatus = 'published',
    this.media,
  });

  bool get isMultiple => type == 'multiple';
  bool get isJudge => type == 'judge';
  List<String> get answerTexts => answer.where((i) => i >= 0 && i < options.length).map((i) => options[i]).toList();
  String get typeLabel => isMultiple ? '多选题' : (isJudge ? '判断题' : '单选题');

  /// 兼容旧调用方与旧数据。
  String get law => citation;

  factory Question.fromJson(Map<String, dynamic> j) {
    final rawMedia = j['media'];
    final difficulty = ((j['difficulty'] as num?) ?? 2).toInt().clamp(1, 3);
    return Question(
      id: j['id'] as String,
      type: (j['type'] as String?) ?? 'single',
      stem: (j['stem'] as String?) ?? '',
      options: ((j['options'] as List?) ?? const []).map((e) => e.toString()).toList(),
      answer: ((j['answer'] as List?) ?? const []).map((e) => (e as num).toInt()).toList(),
      explain: (j['explain'] as String?) ?? '',
      citation: (j['citation'] as String?) ?? (j['law'] as String?) ?? '',
      tags: ((j['tags'] as List?) ?? const []).map((e) => e.toString()).toList(),
      knowledgePointId: (j['knowledgePointId'] as String?) ?? '',
      knowledgePoint: (j['knowledgePoint'] as String?) ?? '',
      difficulty: difficulty,
      sourceType: (j['sourceType'] as String?) ?? 'original',
      reviewStatus: (j['reviewStatus'] as String?) ?? 'published',
      media: rawMedia is Map<String, dynamic> ? QuestionMedia.fromJson(rawMedia) : null,
    );
  }
}

class KnowledgePoint {
  final String id;
  final String title;

  const KnowledgePoint({required this.id, required this.title});

  factory KnowledgePoint.fromJson(Map<String, dynamic> j) => KnowledgePoint(
    id: (j['id'] as String?) ?? '',
    title: (j['title'] as String?) ?? '',
  );
}

class Chapter {
  final String id;
  final String title;
  final List<Question> questions;
  final List<KnowledgePoint> knowledgePoints;

  const Chapter({
    required this.id,
    required this.title,
    required this.questions,
    this.knowledgePoints = const [],
  });

  factory Chapter.fromJson(Map<String, dynamic> j) {
    return Chapter(
      id: (j['id'] as String?) ?? '',
      title: (j['title'] as String?) ?? '',
      questions: ((j['questions'] as List?) ?? const [])
          .map((e) => Question.fromJson(e as Map<String, dynamic>))
          .toList(),
      knowledgePoints: ((j['knowledgePoints'] as List?) ?? const [])
          .map((e) => KnowledgePoint.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

class TheoryBank {
  final int subject;
  final String title;
  final List<Chapter> chapters;
  TheoryBank({required this.subject, required this.title, required this.chapters});

  List<Question> get all => chapters.expand((c) => c.questions).toList();

  Question? byId(String id) {
    for (final c in chapters) {
      for (final q in c.questions) {
        if (q.id == id) return q;
      }
    }
    return null;
  }

  Chapter? chapterOf(String questionId) {
    for (final c in chapters) {
      if (c.questions.any((q) => q.id == questionId)) return c;
    }
    return null;
  }
}

class PracticalStep {
  final String title;
  final String detail;
  const PracticalStep(this.title, this.detail);
  factory PracticalStep.fromJson(Map<String, dynamic> j) =>
      PracticalStep((j['title'] as String?) ?? '', (j['detail'] as String?) ?? '');
}

class Deduction {
  final String item;
  final int score;
  final String note;
  const Deduction(this.item, this.score, this.note);
  factory Deduction.fromJson(Map<String, dynamic> j) => Deduction(
    (j['item'] as String?) ?? '',
    ((j['score'] as num?) ?? 0).toInt(),
    (j['note'] as String?) ?? '',
  );
}

class PracticalItem {
  final String id;
  final String name;
  final String subtitle;
  final int difficulty;
  final String duration;
  final String phase;
  final List<String> requirements;
  final List<PracticalStep> steps;
  final List<Deduction> deductions;
  final List<String> tips;
  final String mnemonic;
  final String simSceneId;

  const PracticalItem({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.difficulty,
    required this.duration,
    required this.phase,
    required this.requirements,
    required this.steps,
    required this.deductions,
    required this.tips,
    required this.mnemonic,
    required this.simSceneId,
  });

  factory PracticalItem.fromJson(Map<String, dynamic> j) {
    List<String> strs(dynamic v) => ((v as List?) ?? const []).map((e) => e.toString()).toList();
    return PracticalItem(
      id: (j['id'] as String?) ?? '',
      name: (j['name'] as String?) ?? '',
      subtitle: (j['subtitle'] as String?) ?? '',
      difficulty: ((j['difficulty'] as num?) ?? 3).toInt(),
      duration: (j['duration'] as String?) ?? '',
      phase: (j['phase'] as String?) ?? '',
      requirements: strs(j['requirements']),
      steps: ((j['steps'] as List?) ?? const [])
          .map((e) => PracticalStep.fromJson(e as Map<String, dynamic>))
          .toList(),
      deductions: ((j['deductions'] as List?) ?? const [])
          .map((e) => Deduction.fromJson(e as Map<String, dynamic>))
          .toList(),
      tips: strs(j['tips']),
      mnemonic: (j['mnemonic'] as String?) ?? '',
      simSceneId: (j['simSceneId'] as String?) ?? '',
    );
  }
}

class LightsQuestion {
  final String id;
  final String prompt;
  final List<String> options;
  final List<int> answer;
  final String explain;
  const LightsQuestion({
    required this.id,
    required this.prompt,
    required this.options,
    required this.answer,
    required this.explain,
  });

  factory LightsQuestion.fromJson(Map<String, dynamic> j) => LightsQuestion(
    id: (j['id'] as String?) ?? '',
    prompt: (j['prompt'] as String?) ?? '',
    options: ((j['options'] as List?) ?? const []).map((e) => e.toString()).toList(),
    answer: ((j['answer'] as List?) ?? const []).map((e) => (e as num).toInt()).toList(),
    explain: (j['explain'] as String?) ?? '',
  );
}

class PracticalContent {
  final List<PracticalItem> km2;
  final List<PracticalItem> km3;
  final List<LightsQuestion> lights;
  const PracticalContent({required this.km2, required this.km3, required this.lights});

  List<PracticalItem> of(int subject) => subject == 2 ? km2 : km3;

  PracticalItem? byId(String id) {
    for (final i in km2) {
      if (i.id == id) return i;
    }
    for (final i in km3) {
      if (i.id == id) return i;
    }
    return null;
  }
}

class QuizQuestion {
  final String id;
  final String type; // single | multiple | fill
  final String stem;
  final List<String> options;
  final List<int> answer;
  final List<String> accept;
  final String explain;
  final String topic;

  const QuizQuestion({
    required this.id,
    required this.type,
    required this.stem,
    required this.options,
    required this.answer,
    required this.accept,
    required this.explain,
    required this.topic,
  });

  bool get isFill => type == 'fill';
  bool get isMultiple => type == 'multiple';

  factory QuizQuestion.fromJson(Map<String, dynamic> j) => QuizQuestion(
    id: (j['id'] as String?) ?? '',
    type: (j['type'] as String?) ?? 'single',
    stem: (j['stem'] as String?) ?? '',
    options: ((j['options'] as List?) ?? const []).map((e) => e.toString()).toList(),
    answer: ((j['answer'] as List?) ?? const []).map((e) => (e as num).toInt()).toList(),
    accept: ((j['accept'] as List?) ?? const []).map((e) => e.toString()).toList(),
    explain: (j['explain'] as String?) ?? '',
    topic: (j['topic'] as String?) ?? '',
  );
}

class ArticleSection {
  final String h;
  final String p;
  const ArticleSection(this.h, this.p);
  factory ArticleSection.fromJson(Map<String, dynamic> j) =>
      ArticleSection((j['h'] as String?) ?? '', (j['p'] as String?) ?? '');
}

class VeteranArticle {
  final String id;
  final String topic;
  final String title;
  final int minutes;
  final String level;
  final String summary;
  final List<String> points;
  final List<ArticleSection> sections;
  final String mnemonic;
  final List<String> mistakes;

  const VeteranArticle({
    required this.id,
    required this.topic,
    required this.title,
    required this.minutes,
    required this.level,
    required this.summary,
    required this.points,
    required this.sections,
    required this.mnemonic,
    required this.mistakes,
  });

  factory VeteranArticle.fromJson(Map<String, dynamic> j) => VeteranArticle(
    id: (j['id'] as String?) ?? '',
    topic: (j['topic'] as String?) ?? '',
    title: (j['title'] as String?) ?? '',
    minutes: ((j['minutes'] as num?) ?? 5).toInt(),
    level: (j['level'] as String?) ?? '入门',
    summary: (j['summary'] as String?) ?? '',
    points: ((j['points'] as List?) ?? const []).map((e) => e.toString()).toList(),
    sections: ((j['sections'] as List?) ?? const [])
        .map((e) => ArticleSection.fromJson(e as Map<String, dynamic>))
        .toList(),
    mnemonic: (j['mnemonic'] as String?) ?? '',
    mistakes: ((j['mistakes'] as List?) ?? const []).map((e) => e.toString()).toList(),
  );
}

class VeteranTopic {
  final String id;
  final String name;
  final String desc;
  const VeteranTopic(this.id, this.name, this.desc);
  factory VeteranTopic.fromJson(Map<String, dynamic> j) => VeteranTopic(
    (j['id'] as String?) ?? '',
    (j['name'] as String?) ?? '',
    (j['desc'] as String?) ?? '',
  );
}

/// ---------- 用户数据 ----------

class Profile {
  String nickname;
  String city;
  int targetSubject;
  int? examDateMs;

  Profile({
    this.nickname = '学员',
    this.city = '',
    this.targetSubject = 1,
    this.examDateMs,
  });

  Map<String, dynamic> toJson() => {
    'nickname': nickname,
    'city': city,
    'targetSubject': targetSubject,
    'examDate': examDateMs,
  };

  factory Profile.fromJson(Map<String, dynamic> j) => Profile(
    nickname: (j['nickname'] as String?) ?? '学员',
    city: (j['city'] as String?) ?? '',
    targetSubject: ((j['targetSubject'] as num?) ?? 1).toInt(),
    examDateMs: (j['examDate'] as num?)?.toInt(),
  );
}

class Settings {
  bool dark;
  double fontScale;
  Settings({this.dark = false, this.fontScale = 1.0});

  Map<String, dynamic> toJson() => {'dark': dark, 'fontScale': fontScale};
  factory Settings.fromJson(Map<String, dynamic> j) => Settings(
    dark: (j['dark'] as bool?) ?? false,
    fontScale: ((j['fontScale'] as num?) ?? 1.0).toDouble(),
  );
}

class SubjectProgress {
  int attempts;
  int correct;
  Set<String> done;
  SubjectProgress({this.attempts = 0, this.correct = 0, Set<String>? done}) : done = done ?? <String>{};

  Map<String, dynamic> toJson() => {'attempts': attempts, 'correct': correct, 'done': done.toList()};
  factory SubjectProgress.fromJson(Map<String, dynamic> j) => SubjectProgress(
    attempts: ((j['attempts'] as num?) ?? 0).toInt(),
    correct: ((j['correct'] as num?) ?? 0).toInt(),
    done: ((j['done'] as List?) ?? const []).map((e) => e.toString()).toSet(),
  );
}

class QuestionProgress {
  int attempts;
  int correct;
  int lastAnsweredAt;

  QuestionProgress({
    this.attempts = 0,
    this.correct = 0,
    this.lastAnsweredAt = 0,
  });

  Map<String, dynamic> toJson() => {
    'attempts': attempts,
    'correct': correct,
    'lastAnsweredAt': lastAnsweredAt,
  };

  factory QuestionProgress.fromJson(Map<String, dynamic> j) => QuestionProgress(
    attempts: ((j['attempts'] as num?) ?? 0).toInt(),
    correct: ((j['correct'] as num?) ?? 0).toInt(),
    lastAnsweredAt: ((j['lastAnsweredAt'] as num?) ?? 0).toInt(),
  );
}

class WrongRec {
  int count;
  int streak;
  WrongRec({this.count = 1, this.streak = 0});
  Map<String, dynamic> toJson() => {'count': count, 'streak': streak};
  factory WrongRec.fromJson(Map<String, dynamic> j) => WrongRec(
    count: ((j['count'] as num?) ?? 1).toInt(),
    streak: ((j['streak'] as num?) ?? 0).toInt(),
  );
}

class ExamRecord {
  final int subject;
  final int score;
  final bool passed;
  final int usedSec;
  final int atMs;
  final int total;
  final int correct;

  const ExamRecord({
    required this.subject,
    required this.score,
    required this.passed,
    required this.usedSec,
    required this.atMs,
    required this.total,
    required this.correct,
  });

  Map<String, dynamic> toJson() => {
    'subject': subject,
    'score': score,
    'passed': passed,
    'usedSec': usedSec,
    'at': atMs,
    'total': total,
    'correct': correct,
  };

  factory ExamRecord.fromJson(Map<String, dynamic> j) => ExamRecord(
    subject: ((j['subject'] as num?) ?? 1).toInt(),
    score: ((j['score'] as num?) ?? 0).toInt(),
    passed: (j['passed'] as bool?) ?? false,
    usedSec: ((j['usedSec'] as num?) ?? 0).toInt(),
    atMs: ((j['at'] as num?) ?? 0).toInt(),
    total: ((j['total'] as num?) ?? 0).toInt(),
    correct: ((j['correct'] as num?) ?? 0).toInt(),
  );
}

class Streak {
  int days;
  String lastDay;
  int todayCount;
  Streak({this.days = 0, this.lastDay = '', this.todayCount = 0});

  Map<String, dynamic> toJson() => {'days': days, 'lastDay': lastDay, 'todayCount': todayCount};
  factory Streak.fromJson(Map<String, dynamic> j) => Streak(
    days: ((j['days'] as num?) ?? 0).toInt(),
    lastDay: (j['lastDay'] as String?) ?? '',
    todayCount: ((j['todayCount'] as num?) ?? 0).toInt(),
  );
}

class LastPractice {
  int subject;
  String mode;
  int index;
  String chapterId;
  LastPractice({this.subject = 1, this.mode = 'sequence', this.index = 0, this.chapterId = ''});

  Map<String, dynamic> toJson() => {'subject': subject, 'mode': mode, 'index': index, 'chapterId': chapterId};
  factory LastPractice.fromJson(Map<String, dynamic> j) => LastPractice(
    subject: ((j['subject'] as num?) ?? 1).toInt(),
    mode: (j['mode'] as String?) ?? 'sequence',
    index: ((j['index'] as num?) ?? 0).toInt(),
    chapterId: (j['chapterId'] as String?) ?? '',
  );
}

class UserData {
  int version;
  Profile profile;
  Settings settings;
  Map<String, SubjectProgress> progress; // key: '1' | '4'
  Map<String, QuestionProgress> questionProgress;
  Map<String, WrongRec> wrong;
  Set<String> favorites;
  List<ExamRecord> exams;
  Set<String> readArticles;
  Set<String> favoriteArticles;
  Streak streak;
  Set<String> achievements;
  LastPractice lastPractice;
  Set<String> simPassed;
  int quizBest;
  int lightsBest;

  UserData({
    this.version = 1,
    Profile? profile,
    Settings? settings,
    Map<String, SubjectProgress>? progress,
    Map<String, QuestionProgress>? questionProgress,
    Map<String, WrongRec>? wrong,
    Set<String>? favorites,
    List<ExamRecord>? exams,
    Set<String>? readArticles,
    Set<String>? favoriteArticles,
    Streak? streak,
    Set<String>? achievements,
    LastPractice? lastPractice,
    Set<String>? simPassed,
    this.quizBest = 0,
    this.lightsBest = 0,
  })  : profile = profile ?? Profile(),
        settings = settings ?? Settings(),
        progress = progress ?? {'1': SubjectProgress(), '4': SubjectProgress()},
        questionProgress = questionProgress ?? <String, QuestionProgress>{},
        wrong = wrong ?? <String, WrongRec>{},
        favorites = favorites ?? <String>{},
        exams = exams ?? <ExamRecord>[],
        readArticles = readArticles ?? <String>{},
        favoriteArticles = favoriteArticles ?? <String>{},
        streak = streak ?? Streak(),
        achievements = achievements ?? <String>{},
        lastPractice = lastPractice ?? LastPractice(),
        simPassed = simPassed ?? <String>{};

  SubjectProgress progressOf(int subject) {
    final key = '$subject';
    return progress.putIfAbsent(key, () => SubjectProgress());
  }

  Map<String, dynamic> toJson() => {
    'version': version,
    'profile': profile.toJson(),
    'settings': settings.toJson(),
    'progress': progress.map((k, v) => MapEntry(k, v.toJson())),
    'questionProgress': questionProgress.map((k, v) => MapEntry(k, v.toJson())),
    'wrong': wrong.map((k, v) => MapEntry(k, v.toJson())),
    'favorites': favorites.toList(),
    'exams': exams.map((e) => e.toJson()).toList(),
    'readArticles': readArticles.toList(),
    'favoriteArticles': favoriteArticles.toList(),
    'streak': streak.toJson(),
    'achievements': achievements.toList(),
    'lastPractice': lastPractice.toJson(),
    'simPassed': simPassed.toList(),
    'quizBest': quizBest,
    'lightsBest': lightsBest,
  };

  String encode() => jsonEncode(toJson());

  static Set<String> _set(dynamic v) => ((v as List?) ?? const []).map((e) => e.toString()).toSet();

  factory UserData.fromJson(Map<String, dynamic> j) {
    Map<String, SubjectProgress> prog = {};
    final rawProg = j['progress'];
    if (rawProg is Map) {
      rawProg.forEach((k, v) {
        if (v is Map<String, dynamic>) prog[k.toString()] = SubjectProgress.fromJson(v);
      });
    }
    final rawQuestionProgress = j['questionProgress'];
    final questionProgress = <String, QuestionProgress>{};
    if (rawQuestionProgress is Map) {
      rawQuestionProgress.forEach((k, v) {
        if (v is Map<String, dynamic>) {
          questionProgress[k.toString()] = QuestionProgress.fromJson(v);
        }
      });
    }
    final rawWrong = j['wrong'];
    final wrong = <String, WrongRec>{};
    if (rawWrong is Map) {
      rawWrong.forEach((k, v) {
        if (v is Map<String, dynamic>) wrong[k.toString()] = WrongRec.fromJson(v);
      });
    }
    return UserData(
      version: ((j['version'] as num?) ?? 1).toInt(),
      profile: j['profile'] is Map<String, dynamic>
          ? Profile.fromJson(j['profile'] as Map<String, dynamic>)
          : Profile(),
      settings: j['settings'] is Map<String, dynamic>
          ? Settings.fromJson(j['settings'] as Map<String, dynamic>)
          : Settings(),
      progress: prog,
      questionProgress: questionProgress,
      wrong: wrong,
      favorites: _set(j['favorites']),
      exams: ((j['exams'] as List?) ?? const [])
          .map((e) => ExamRecord.fromJson(e as Map<String, dynamic>))
          .toList(),
      readArticles: _set(j['readArticles']),
      favoriteArticles: _set(j['favoriteArticles']),
      streak: j['streak'] is Map<String, dynamic>
          ? Streak.fromJson(j['streak'] as Map<String, dynamic>)
          : Streak(),
      achievements: _set(j['achievements']),
      lastPractice: j['lastPractice'] is Map<String, dynamic>
          ? LastPractice.fromJson(j['lastPractice'] as Map<String, dynamic>)
          : LastPractice(),
      simPassed: _set(j['simPassed']),
      quizBest: ((j['quizBest'] as num?) ?? 0).toInt(),
      lightsBest: ((j['lightsBest'] as num?) ?? 0).toInt(),
    );
  }

  static UserData decode(String? raw) {
    if (raw == null || raw.isEmpty) return UserData();
    try {
      final j = jsonDecode(raw);
      if (j is Map<String, dynamic>) return UserData.fromJson(j);
    } catch (_) {}
    return UserData();
  }
}
