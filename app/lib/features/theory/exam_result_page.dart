import 'package:flutter/material.dart';
import '../../core/bank_insights.dart';
import '../../core/models.dart';
import '../../core/store.dart';
import '../../core/theme.dart';
import '../../core/utils.dart';
import '../../widgets/primitives.dart';
import '../../widgets/shell.dart';
import 'exam_intro_page.dart';

class ExamResultPage extends StatelessWidget {
  final int subject;
  final List<Question> questions;
  final Map<String, List<int>> answers;
  final int usedSec;
  final int score;
  final int correct;
  final int unanswered;
  final bool autoSubmitted;

  const ExamResultPage({
    super.key,
    required this.subject,
    required this.questions,
    required this.answers,
    required this.usedSec,
    required this.score,
    required this.correct,
    required this.unanswered,
    this.autoSubmitted = false,
  });

  bool _isCorrect(Question q) {
    final sel = answers[q.id] ?? const [];
    if (sel.length != q.answer.length) return false;
    final a = [...sel]..sort();
    final b = [...q.answer]..sort();
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final pal = Pal.of(context);
    final passed = score >= 90;
    final wrongList = questions.where((q) => !_isCorrect(q)).toList();
    final name = subject == 4 ? '科目四' : '科目一';
    final chapterStats = _chapterStats(store);
    final typeStats = _typeStats();
    final weakKnowledge = _knowledgeStats().take(3).toList();

    return Scaffold(
      body: Column(
        children: [
          SafeArea(
            bottom: false,
            child: AppBarRow(
              title: '成绩报告',
              subtitle: '$name · ${autoSubmitted ? "时间到自动交卷" : "已交卷"}',
              trailing: GestureDetector(
                onTap: () => Navigator.of(context).pop(),
                child: Text('完成', style: Txt.small(context).copyWith(color: C.amberDeep, fontWeight: FontWeight.w700)),
              ),
            ),
          ),
          Expanded(
            child: PageScroll(
              safeTop: false,
              children: [
                InkCard(
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          TagChip(passed ? '本次通过' : '本次未通过', tone: passed ? ChipTone.mint : ChipTone.red),
                          const Spacer(),
                          Text('${U.percent(correct, questions.length)} 正确率',
                              style: TextStyle(fontSize: 10.5, color: Colors.white.withOpacity(.55))),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text('$score', style: Txt.num(context, 66, color: Colors.white)),
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8, left: 6),
                            child: Text('分', style: TextStyle(fontSize: 13, color: Colors.white.withOpacity(.5))),
                          ),
                          const Spacer(),
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(passed ? '合格' : '还差 ${90 - score} 分',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: passed ? C.mintLight : C.amberSoft,
                                    )),
                                const SizedBox(height: 2),
                                Text('及格线 90 分',
                                    style: TextStyle(fontSize: 9.5, color: Colors.white.withOpacity(.45))),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Container(height: 1, color: Colors.white.withOpacity(.09)),
                      const SizedBox(height: 13),
                      Row(
                        children: [
                          _miniStat(context, '${U.duration(usedSec)}', '用时'),
                          _miniStat(context, '$correct', '答对'),
                          _miniStat(context, '${questions.length - correct}', '答错'),
                          _miniStat(context, '$unanswered', '未答'),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  passed ? '本次通过，继续巩固薄弱章节即可稳住。' : '本次未通过，继续加油。先看错题，再重做一次。',
                  style: Txt.small(context).copyWith(color: pal.sub),
                ),
                const SectionHeader('题型表现'),
                BezelCard(
                  innerPadding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 12,
                  ),
                  child: Row(
                    children: [
                      for (var i = 0; i < typeStats.length; i++) ...[
                        if (i > 0)
                          Container(width: 1, height: 34, color: pal.line),
                        Expanded(
                          child: Column(
                            children: [
                              Text(
                                '${typeStats[i].accuracy}%',
                                style: Txt.num(
                                  context,
                                  18,
                                  color: typeStats[i].accuracy >= 90
                                      ? C.mintDeep
                                      : C.red,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                '${BankInsights.typeLabel(typeStats[i].type)} ${typeStats[i].correct}/${typeStats[i].total}',
                                style: Txt.micro(context),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SectionHeader('薄弱知识点'),
                if (weakKnowledge.isEmpty)
                  BezelCard(
                    innerPadding: const EdgeInsets.all(16),
                    child: Text('本题卷暂无知识点数据', style: Txt.small(context)),
                  )
                else
                  BezelCard(
                    innerPadding: const EdgeInsets.fromLTRB(15, 8, 15, 8),
                    child: Column(
                      children: weakKnowledge.map((item) {
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 7),
                          child: Row(
                            children: [
                              Container(
                                width: 7,
                                height: 7,
                                decoration: BoxDecoration(
                                  color: item.accuracy >= 90
                                      ? C.mint
                                      : (item.accuracy >= 70 ? C.amber : C.red),
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 9),
                              Expanded(
                                child: Text(
                                  item.title,
                                  style: Txt.title(context).copyWith(fontSize: 12),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              Text(
                                '${item.correct}/${item.total} · ${item.accuracy}%',
                                style: Txt.micro(context),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                const SectionHeader('薄弱章节'),
                BezelCard(
                  innerPadding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                  child: Column(
                    children: chapterStats.map((s) {
                      final ratio = s.total == 0 ? 0.0 : s.correct / s.total;
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 9),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(s.title, style: Txt.title(context).copyWith(fontSize: 12),
                                      maxLines: 1, overflow: TextOverflow.ellipsis),
                                ),
                                Text('${s.correct}/${s.total}', style: Txt.micro(context)),
                              ],
                            ),
                            const SizedBox(height: 6),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(3),
                              child: LinearProgressIndicator(
                                value: ratio,
                                minHeight: 4,
                                backgroundColor: pal.line,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  ratio >= .9 ? C.mint : (ratio >= .7 ? C.amber : C.red),
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                ),
                SectionHeader('错题回顾（${wrongList.length}）'),
                if (wrongList.isEmpty)
                  BezelCard(
                    innerPadding: const EdgeInsets.all(18),
                    child: Row(
                      children: [
                        const AppIcon(AppIconKind.check, size: 20, color: C.mintDeep),
                        const SizedBox(width: 10),
                        Text('全部答对，状态很好', style: Txt.title(context).copyWith(fontSize: 13)),
                      ],
                    ),
                  )
                else
                  ...wrongList.map((q) => _reviewCard(context, q)),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: PillButton('再考一次', icon: AppIconKind.refresh, height: 46, expand: true, onTap: () {
                        Navigator.of(context).pushReplacement(
                          PageRouteBuilder<void>(
                            transitionDuration: const Duration(milliseconds: 280),
                            pageBuilder: (_, __, ___) => ExamIntroPage(subject: subject),
                          ),
                        );
                      }),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: PillButton('返回', tone: PillTone.ghost, height: 46, expand: true, onTap: () => Navigator.of(context).pop()),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _miniStat(BuildContext context, String value, String label) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(value, style: Txt.num(context, 17, color: Colors.white)),
          const SizedBox(height: 2),
          Text(label, style: TextStyle(fontSize: 9, color: Colors.white.withOpacity(.45))),
        ],
      ),
    );
  }

  Widget _reviewCard(BuildContext context, Question q) {
    final pal = Pal.of(context);
    final sel = answers[q.id] ?? const [];
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: BezelCard(
        innerPadding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(q.stem, style: Txt.body(context).copyWith(fontSize: 13, fontWeight: FontWeight.w500)),
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('你的答案 ', style: Txt.micro(context)),
                Expanded(
                  child: Text(
                    sel.isEmpty ? '未作答' : sel.map((i) => q.options[i]).join('、'),
                    style: Txt.micro(context).copyWith(color: C.red),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 3),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('正确答案 ', style: Txt.micro(context)),
                Expanded(
                  child: Text(q.answer.map((i) => q.options[i]).join('、'),
                      style: Txt.micro(context).copyWith(color: C.mintDeep)),
                ),
              ],
            ),
            if (q.explain.isNotEmpty) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: pal.tint, borderRadius: BorderRadius.circular(10)),
                child: Text(q.explain, style: Txt.small(context).copyWith(height: 1.6)),
              ),
            ],
          ],
        ),
      ),
    );
  }

  List<_ChapterStat> _chapterStats(AppStore store) {
    final bank = store.repo.bank(subject);
    final stats = <_ChapterStat>[];
    for (final c in bank.chapters) {
      final qs = questions.where((q) => c.questions.any((e) => e.id == q.id)).toList();
      if (qs.isEmpty) continue;
      stats.add(_ChapterStat(c.title, qs.length, qs.where(_isCorrect).length));
    }
    stats.sort((a, b) => (a.correct / a.total).compareTo(b.correct / b.total));
    return stats;
  }

  List<_TypeStat> _typeStats() {
    final grouped = <String, List<Question>>{};
    for (final q in questions) {
      grouped.putIfAbsent(q.type, () => <Question>[]).add(q);
    }
    final order = ['single', 'multiple', 'judge'];
    final keys = grouped.keys.toList()
      ..sort((a, b) => order.indexOf(a).compareTo(order.indexOf(b)));
    return keys.map((type) {
      final qs = grouped[type]!;
      final correctCount = qs.where(_isCorrect).length;
      return _TypeStat(type, qs.length, correctCount);
    }).toList();
  }

  List<_KnowledgeStat> _knowledgeStats() {
    final grouped = <String, List<Question>>{};
    for (final q in questions) {
      final title = q.knowledgePoint.isNotEmpty
          ? q.knowledgePoint
          : (q.tags.isEmpty ? '综合知识' : q.tags.first);
      grouped.putIfAbsent(title, () => <Question>[]).add(q);
    }
    final result = grouped.entries.map((entry) {
      return _KnowledgeStat(
        entry.key,
        entry.value.length,
        entry.value.where(_isCorrect).length,
      );
    }).toList();
    result.sort((a, b) {
      final byAccuracy = a.accuracy.compareTo(b.accuracy);
      return byAccuracy != 0 ? byAccuracy : a.title.compareTo(b.title);
    });
    return result;
  }
}

class _ChapterStat {
  final String title;
  final int total;
  final int correct;
  _ChapterStat(this.title, this.total, this.correct);
}

class _TypeStat {
  final String type;
  final int total;
  final int correct;
  _TypeStat(this.type, this.total, this.correct);

  int get accuracy => total == 0 ? 0 : (correct * 100 / total).round();
}

class _KnowledgeStat {
  final String title;
  final int total;
  final int correct;
  _KnowledgeStat(this.title, this.total, this.correct);

  int get accuracy => total == 0 ? 0 : (correct * 100 / total).round();
}
