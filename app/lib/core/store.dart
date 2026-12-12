import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'achievements.dart';
import 'models.dart';
import 'repo.dart';
import 'utils.dart';

class AppStore extends ChangeNotifier {
  static const _key = 'jiadao.user.v1';

  final ContentRepo repo;
  final SharedPreferences? prefs;
  UserData data;
  bool storageOk = true;
  String? storageError;

  final List<String> justUnlocked = [];

  AppStore(this.repo, this.prefs, this.data);

  static Future<AppStore> load(ContentRepo repo) async {
    SharedPreferences? prefs;
    UserData data;
    try {
      prefs = await SharedPreferences.getInstance();
      data = UserData.decode(prefs.getString(_key));
    } catch (_) {
      // 鸿蒙等平台没有 shared_preferences 实现时退回内存存储，保证 App 可用
      prefs = null;
      data = UserData();
    }
    final store = AppStore(repo, prefs, data);
    store.storageOk = prefs != null;
    if (prefs == null) {
      store.storageError = '当前平台不支持本机存储，本次学习记录仅在本次运行中保留';
    }
    store._touchDay(silent: true);
    return store;
  }

  Timer? _saveTimer;

  void _scheduleSave() {
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(milliseconds: 300), saveNow);
  }

  Future<void> saveNow() async {
    _saveTimer?.cancel();
    final p = prefs;
    if (p == null) {
      storageOk = false;
      storageError ??= '当前平台不支持本机存储';
      return;
    }
    try {
      final ok = await p.setString(_key, data.encode());
      storageOk = ok;
      storageError = ok ? null : '本机存储写入失败';
    } catch (e) {
      storageOk = false;
      storageError = '本机存储不可用';
    }
  }

  /// ---------- 学习节奏 ----------
  void _touchDay({bool silent = false}) {
    final today = U.todayKey();
    final s = data.streak;
    if (s.lastDay == today) {
      return;
    }
    final gap = s.lastDay.isEmpty ? 0 : U.daysBetween(s.lastDay, today);
    s.days = gap == 1 ? s.days + 1 : 1;
    if (s.days < 1) s.days = 1;
    s.lastDay = today;
    s.todayCount = 0;
    if (!silent) _scheduleSave();
  }

  void _bumpToday() {
    _touchDay();
    data.streak.todayCount += 1;
  }

  /// ---------- 答题 ----------
  void recordPracticeAnswer(Question q, int subject, bool correct) {
    final p = data.progressOf(subject);
    p.attempts += 1;
    p.done.add(q.id);
    if (correct) p.correct += 1;

    final qp = data.questionProgress.putIfAbsent(q.id, () => QuestionProgress());
    qp.attempts += 1;
    if (correct) qp.correct += 1;
    qp.lastAnsweredAt = DateTime.now().millisecondsSinceEpoch;

    if (correct) {
      final rec = data.wrong[q.id];
      if (rec != null) {
        rec.streak += 1;
        if (rec.streak >= 2) data.wrong.remove(q.id);
      }
    } else {
      final rec = data.wrong[q.id];
      if (rec == null) {
        data.wrong[q.id] = WrongRec(count: 1, streak: 0);
      } else {
        rec.count += 1;
        rec.streak = 0;
      }
    }
    _bumpToday();
    _evaluate();
    _scheduleSave();
    notifyListeners();
  }

  void addExamRecord(ExamRecord record) {
    data.exams.insert(0, record);
    if (data.exams.length > 60) data.exams = data.exams.sublist(0, 60);
    _bumpToday();
    _evaluate();
    _scheduleSave();
    notifyListeners();
  }

  void setSimResult(String sceneId, int score, bool passed) {
    if (passed) data.simPassed.add(sceneId);
    _bumpToday();
    _evaluate();
    _scheduleSave();
    notifyListeners();
  }

  void setQuizBest(int score) {
    if (score > data.quizBest) data.quizBest = score;
    _bumpToday();
    _evaluate();
    _scheduleSave();
    notifyListeners();
  }

  void setLightsBest(int correct) {
    if (correct > data.lightsBest) data.lightsBest = correct;
    _bumpToday();
    _evaluate();
    _scheduleSave();
    notifyListeners();
  }

  /// ---------- 收藏 / 文章 ----------
  bool isFavorite(String id) => data.favorites.contains(id);

  void toggleFavorite(String id) {
    if (data.favorites.contains(id)) {
      data.favorites.remove(id);
    } else {
      data.favorites.add(id);
    }
    _scheduleSave();
    notifyListeners();
  }

  bool isArticleRead(String id) => data.readArticles.contains(id);

  void markArticleRead(String id) {
    if (data.readArticles.add(id)) {
      _bumpToday();
      _evaluate();
      _scheduleSave();
      notifyListeners();
    }
  }

  bool isArticleFavorite(String id) => data.favoriteArticles.contains(id);

  void toggleArticleFavorite(String id) {
    if (data.favoriteArticles.contains(id)) {
      data.favoriteArticles.remove(id);
    } else {
      data.favoriteArticles.add(id);
    }
    _scheduleSave();
    notifyListeners();
  }

  /// ---------- 档案 / 设置 ----------
  void updateProfile({String? nickname, String? city, int? targetSubject, int? examDateMs, bool clearExamDate = false}) {
    if (nickname != null && nickname.trim().isNotEmpty) data.profile.nickname = nickname.trim();
    if (city != null) data.profile.city = city.trim();
    if (targetSubject != null) data.profile.targetSubject = targetSubject;
    if (clearExamDate) {
      data.profile.examDateMs = null;
    } else if (examDateMs != null) {
      data.profile.examDateMs = examDateMs;
    }
    _scheduleSave();
    notifyListeners();
  }

  void toggleDark() {
    data.settings.dark = !data.settings.dark;
    _scheduleSave();
    notifyListeners();
  }

  void setFontScale(double scale) {
    data.settings.fontScale = scale;
    _scheduleSave();
    notifyListeners();
  }

  void setLastPractice({required int subject, required String mode, required int index, String chapterId = ''}) {
    data.lastPractice = LastPractice(subject: subject, mode: mode, index: index, chapterId: chapterId);
    _scheduleSave();
  }

  Future<void> resetAll() async {
    data = UserData();
    justUnlocked.clear();
    await saveNow();
    notifyListeners();
  }

  /// ---------- 成就 ----------
  bool isUnlocked(String id) => data.achievements.contains(id);

  void _evaluate() {
    var changed = false;
    for (final a in Achievements.all) {
      if (!data.achievements.contains(a.id) && a.check(data)) {
        data.achievements.add(a.id);
        justUnlocked.add(a.id);
        changed = true;
      }
    }
    if (changed) {
      // 成就解锁不额外递归通知，由调用方统一 notify
    }
  }

  List<String> takeUnlocked() {
    final list = List<String>.from(justUnlocked);
    justUnlocked.clear();
    return list;
  }

  /// ---------- 统计 ----------
  int get totalAttempts => data.progress.values.fold(0, (s, p) => s + p.attempts);
  int get totalCorrect => data.progress.values.fold(0, (s, p) => s + p.correct);
  int get accuracy => totalAttempts == 0 ? 0 : (totalCorrect * 100 / totalAttempts).round();

  int doneCount(int subject) => data.progressOf(subject).done.length;

  QuestionProgress questionProgressOf(String id) {
    return data.questionProgress.putIfAbsent(id, () => QuestionProgress());
  }

  int questionAccuracy(String id) {
    final progress = data.questionProgress[id];
    if (progress == null || progress.attempts == 0) return 0;
    return (progress.correct * 100 / progress.attempts).round();
  }

  double subjectRatio(int subject) {
    final total = repo.bank(subject).all.length;
    if (total == 0) return 0;
    return (doneCount(subject) / total).clamp(0.0, 1.0);
  }

  int subjectAccuracy(int subject) {
    final p = data.progressOf(subject);
    return p.attempts == 0 ? 0 : (p.correct * 100 / p.attempts).round();
  }

  List<Question> wrongQuestions({int? subject}) {
    final banks = subject == null ? [repo.km1, repo.km4] : [repo.bank(subject)];
    final list = <Question>[];
    for (final b in banks) {
      for (final q in b.all) {
        if (data.wrong.containsKey(q.id)) list.add(q);
      }
    }
    return list;
  }

  List<Question> favoriteQuestions({int? subject}) {
    final banks = subject == null ? [repo.km1, repo.km4] : [repo.bank(subject)];
    final list = <Question>[];
    for (final b in banks) {
      for (final q in b.all) {
        if (data.favorites.contains(q.id)) list.add(q);
      }
    }
    return list;
  }

  int examPassCount() => data.exams.where((e) => e.passed).length;

  int bestScore(int subject) {
    var best = 0;
    for (final e in data.exams) {
      if (e.subject == subject && e.score > best) best = e.score;
    }
    return best;
  }

  int readCount() => data.readArticles.length;

  int articlesTotal() => repo.articles.length;
}
