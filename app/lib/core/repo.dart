import 'dart:convert';
import 'package:flutter/services.dart' show rootBundle;
import 'models.dart';

class ContentRepo {
  final TheoryBank km1;
  final TheoryBank km4;
  final PracticalContent practical;
  final List<QuizQuestion> quiz;
  final List<VeteranTopic> topics;
  final List<VeteranArticle> articles;

  ContentRepo({
    required this.km1,
    required this.km4,
    required this.practical,
    required this.quiz,
    required this.topics,
    required this.articles,
  });

  TheoryBank bank(int subject) => subject == 4 ? km4 : km1;

  PracticalItem? practicalById(String id) => practical.byId(id);

  VeteranArticle? articleById(String id) {
    for (final a in articles) {
      if (a.id == id) return a;
    }
    return null;
  }

  List<VeteranArticle> articlesOf(String topic) => articles.where((a) => a.topic == topic).toList();

  static Future<Map<String, dynamic>> _json(String path) async {
    final raw = await rootBundle.loadString(path);
    final data = jsonDecode(raw);
    if (data is Map<String, dynamic>) return data;
    throw FormatException('资源格式错误：$path');
  }

  static Future<ContentRepo> load() async {
    final manifest = await _json('assets/data/theory_manifest.json');
    final subjectManifests = <int, Map<String, dynamic>>{};
    for (final raw in (manifest['subjects'] as List? ?? const [])) {
      if (raw is! Map<String, dynamic>) continue;
      final subject = ((raw['subject'] as num?) ?? 0).toInt();
      if (subject == 1 || subject == 4) subjectManifests[subject] = raw;
    }

    Future<List<Chapter>> loadChapters(int subject) async {
      final chapters = <Chapter>[];
      final subjectManifest = subjectManifests[subject];
      final files = (subjectManifest?['chapters'] as List?) ?? const [];
      for (final rawFile in files) {
        final file = rawFile.toString();
        try {
          final j = await _json('assets/data/$file');
          final c = j['chapter'];
          if (c is Map<String, dynamic>) {
            final chapter = Chapter.fromJson(c);
            chapter.questions.removeWhere((q) => !_validQuestion(q));
            if (chapter.questions.isNotEmpty) chapters.add(chapter);
          }
        } catch (_) {
          // 单章缺失不影响整体
        }
      }
      return chapters;
    }

    final km1Chapters = await loadChapters(1);
    final km4Chapters = await loadChapters(4);

    final km2Items = <PracticalItem>[];
    final km3Items = <PracticalItem>[];
    final lights = <LightsQuestion>[];
    try {
      final j = await _json('assets/data/practical_km2.json');
      for (final e in (j['items'] as List? ?? const [])) {
        km2Items.add(PracticalItem.fromJson(e as Map<String, dynamic>));
      }
    } catch (_) {}
    try {
      final j = await _json('assets/data/practical_km3.json');
      for (final e in (j['items'] as List? ?? const [])) {
        km3Items.add(PracticalItem.fromJson(e as Map<String, dynamic>));
      }
      for (final e in (j['lights'] as List? ?? const [])) {
        lights.add(LightsQuestion.fromJson(e as Map<String, dynamic>));
      }
    } catch (_) {}

    final quiz = <QuizQuestion>[];
    try {
      final j = await _json('assets/data/quiz_practical.json');
      for (final e in (j['questions'] as List? ?? const [])) {
        final q = QuizQuestion.fromJson(e as Map<String, dynamic>);
        if (q.stem.isNotEmpty && (q.isFill ? q.accept.isNotEmpty : q.options.isNotEmpty)) quiz.add(q);
      }
    } catch (_) {}

    final topics = <VeteranTopic>[];
    final articles = <VeteranArticle>[];
    for (final name in ['veteran_a.json', 'veteran_b.json']) {
      try {
        final j = await _json('assets/data/$name');
        for (final e in (j['topics'] as List? ?? const [])) {
          topics.add(VeteranTopic.fromJson(e as Map<String, dynamic>));
        }
        for (final e in (j['articles'] as List? ?? const [])) {
          final a = VeteranArticle.fromJson(e as Map<String, dynamic>);
          if (a.id.isNotEmpty && a.title.isNotEmpty) articles.add(a);
        }
      } catch (_) {}
    }

    return ContentRepo(
      km1: TheoryBank(
        subject: 1,
        title: (subjectManifests[1]?['title'] as String?) ?? '科目一',
        chapters: km1Chapters,
      ),
      km4: TheoryBank(
        subject: 4,
        title: (subjectManifests[4]?['title'] as String?) ?? '科目四',
        chapters: km4Chapters,
      ),
      practical: PracticalContent(km2: km2Items, km3: km3Items, lights: lights),
      quiz: quiz,
      topics: topics,
      articles: articles,
    );
  }

  static bool _validQuestion(Question q) {
    if (q.id.isEmpty || q.stem.isEmpty || q.options.isEmpty) return false;
    if (q.answer.isEmpty) return false;
    for (final i in q.answer) {
      if (i < 0 || i >= q.options.length) return false;
    }
    return true;
  }
}
