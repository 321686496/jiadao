import 'package:flutter/material.dart';

import '../../app.dart';
import '../../core/bank_insights.dart';
import '../../core/models.dart';
import '../../core/store.dart';
import '../../core/theme.dart';
import '../../core/theory_query.dart';
import '../../widgets/primitives.dart';
import '../../widgets/shell.dart';
import 'chapter_overview_sheet.dart';
import 'exam_intro_page.dart';
import 'question_browser_page.dart';
import 'quiz_page.dart';

class BankPage extends StatefulWidget {
  const BankPage({super.key});

  @override
  State<BankPage> createState() => _BankPageState();
}

class _BankPageState extends State<BankPage> {
  int _subject = 1;

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final bank = store.repo.bank(_subject);
    final progress = store.data.progressOf(_subject);
    final wrong = store.wrongQuestions(subject: _subject).length;
    final favorites = store.favoriteQuestions(subject: _subject).length;
    final attempts = _attemptMap(store, bank);
    final correct = _correctMap(store, bank);
    final typeStats = BankInsights.typeStats(
      bank,
      attempts: attempts,
      correct: correct,
    );
    final chapterStats = BankInsights.chapterStats(
      bank,
      done: progress.done,
      attempts: attempts,
      correct: correct,
    );
    final weakPoints = BankInsights.weakestKnowledgePoints(
      bank,
      limit: 1,
      attempts: attempts,
      correct: correct,
    );
    final weak = weakPoints.isEmpty ? null : weakPoints.first;
    final done = progress.done.length;

    return PageScroll(
      children: [
        const TabHeader(title: '题库', eyebrow: 'THEORY · 理论题库'),
        const SizedBox(height: 10),
        _segmented(context),
        const SizedBox(height: 14),
        _hero(
          context,
          bank: bank,
          done: done,
          accuracy: store.subjectAccuracy(_subject),
          weakTitle:
              weak == null || weak.attempts == 0 ? '完成一组练习后生成薄弱诊断' : weak.title,
          weakAccuracy: weak?.accuracy ?? 0,
        ),
        const SizedBox(height: 10),
        BezelCard(
          innerPadding: const EdgeInsets.symmetric(vertical: 14),
          child: Row(
            children: [
              Expanded(child: StatCell('${bank.all.length}', '总题数')),
              _vline(Pal.of(context)),
              Expanded(child: StatCell('$done', '已练')),
              _vline(Pal.of(context)),
              Expanded(
                child: StatCell(
                  '${store.subjectAccuracy(_subject)}%',
                  '正确率',
                  valueColor: C.mintDeep,
                ),
              ),
              _vline(Pal.of(context)),
              Expanded(
                child: StatCell(
                  '$wrong',
                  '错题',
                  valueColor: wrong > 0 ? C.red : null,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        _searchBar(context),
        const SectionHeader('模拟考试'),
        _examCard(context, store),
        SectionHeader(
          '题型专项',
          action: '浏览题目',
          onAction: () => open(
            context,
            QuestionBrowserPage(subject: _subject),
          ),
        ),
        Row(
          children: [
            for (var i = 0; i < typeStats.length; i++) ...[
              if (i > 0) const SizedBox(width: 8),
              Expanded(
                child: _typeCard(
                  context,
                  typeStats[i],
                  color: _typeColor(typeStats[i].type),
                  icon: _typeIcon(typeStats[i].type),
                ),
              ),
            ],
          ],
        ),
        const SectionHeader('练习模式'),
        LayoutBuilder(
          builder: (context, constraints) {
            final columns =
                ((constraints.maxWidth + 8) / 150).floor().clamp(3, 6);
            return GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              padding: EdgeInsets.zero,
              itemCount: 6,
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: columns,
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                mainAxisExtent: 104,
              ),
              itemBuilder: (_, i) {
                final items = <List<Object>>[
                  [
                    '顺序练习',
                    '${bank.all.length} 题',
                    AppIconKind.book,
                    'sequence',
                  ],
                  [
                    '章节练习',
                    '${bank.chapters.length} 章',
                    AppIconKind.road,
                    'chapter',
                  ],
                  ['随机 20 题', '碎片时间', AppIconKind.refresh, 'random'],
                  [
                    '错题重做',
                    wrong == 0 ? '暂无错题' : '$wrong 题',
                    AppIconKind.wrong,
                    'wrong',
                  ],
                  [
                    '收藏练习',
                    favorites == 0 ? '暂无收藏' : '$favorites 题',
                    AppIconKind.star,
                    'favorite',
                  ],
                  [
                    '未做练习',
                    '${bank.all.length - done} 题',
                    AppIconKind.plus,
                    'undone',
                  ],
                ];
                final item = items[i];
                return _mode(
                  context,
                  item[0] as String,
                  item[1] as String,
                  item[2] as AppIconKind,
                  item[3] as String,
                );
              },
            );
          },
        ),
        SectionHeader(
          '章节地图',
          action: '错题 / 收藏',
          onAction: () => open(
              context,
              QuestionBrowserPage(
                  subject: _subject, initialStatus: QuestionStatus.wrong)),
        ),
        ...chapterStats.map((stat) => _chapterRow(context, stat)),
      ],
    );
  }

  Widget _hero(
    BuildContext context, {
    required TheoryBank bank,
    required int done,
    required int accuracy,
    required String weakTitle,
    required int weakAccuracy,
  }) {
    final ratio = bank.all.isEmpty ? 0.0 : done / bank.all.length;
    return InkCard(
      padding: const EdgeInsets.fromLTRB(18, 17, 17, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              TagChip('科目${_subject == 1 ? '一' : '四'} · 学习总览',
                  tone: ChipTone.dark),
              const Spacer(),
              Text(
                '还剩 ${bank.all.length - done} 题',
                style: TextStyle(
                  fontSize: 10,
                  color: Colors.white.withOpacity(.55),
                ),
              ),
            ],
          ),
          const SizedBox(height: 13),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          '$done',
                          style: Txt.num(context, 32, color: Colors.white),
                        ),
                        Padding(
                          padding: const EdgeInsets.only(bottom: 4, left: 3),
                          child: Text(
                            '/ ${bank.all.length} 已练',
                            style: TextStyle(
                              fontSize: 10.5,
                              color: Colors.white.withOpacity(.55),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Text(
                      '正确率 $accuracy% · 目标 90 分',
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.white.withOpacity(.65),
                      ),
                    ),
                  ],
                ),
              ),
              ProgressRing(
                value: ratio,
                size: 68,
                track: Colors.white.withOpacity(.14),
                center: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '${(ratio * 100).round()}%',
                      style: Txt.num(context, 15, color: Colors.white),
                    ),
                    Text(
                      '完成',
                      style: TextStyle(
                        fontSize: 8,
                        color: Colors.white.withOpacity(.45),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(.07),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.white.withOpacity(.07)),
            ),
            child: Row(
              children: [
                const AppIcon(AppIconKind.target, size: 15, color: C.amberSoft),
                const SizedBox(width: 7),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        weakTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                      Text(
                        weakAccuracy == 0 ? '优先巩固' : '当前正确率 $weakAccuracy%',
                        style: TextStyle(
                          fontSize: 9,
                          color: Colors.white.withOpacity(.45),
                        ),
                      ),
                    ],
                  ),
                ),
                PillButton(
                  done == 0 ? '开始练习' : '继续练习',
                  icon: AppIconKind.arrowRight,
                  height: 36,
                  onTap: () => open(
                    context,
                    QuizPage(subject: _subject, mode: 'sequence'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _searchBar(BuildContext context) {
    final pal = Pal.of(context);
    return BezelCard(
      innerPadding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
      onTap: () => open(
        context,
        QuestionBrowserPage(subject: _subject),
      ),
      child: Row(
        children: [
          const AppIcon(AppIconKind.search, size: 18, color: C.muted),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              '搜索题干、法规依据或知识点',
              style: Txt.small(context),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
            decoration: BoxDecoration(
              color: pal.tint,
              borderRadius: BorderRadius.circular(R.pill),
            ),
            child: Text('筛选', style: Txt.micro(context)),
          ),
        ],
      ),
    );
  }

  Widget _examCard(BuildContext context, AppStore store) {
    return InkCard(
      padding: const EdgeInsets.fromLTRB(18, 16, 16, 16),
      onTap: () => open(context, ExamIntroPage(subject: _subject)),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    TagChip(
                      _subject == 1 ? '100 题 · 45 分钟' : '50 题 · 30 分钟',
                      tone: ChipTone.dark,
                    ),
                    const SizedBox(width: 6),
                    TagChip('90 分及格', tone: ChipTone.dark),
                  ],
                ),
                const SizedBox(height: 10),
                const Text(
                  '按真实考试规则组卷',
                  style: TextStyle(
                    fontSize: 15,
                    height: 1.35,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '含题型配额与交卷后薄弱诊断',
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.white.withOpacity(.58),
                  ),
                ),
                const SizedBox(height: 13),
                Row(
                  children: [
                    PillButton(
                      '开始模考',
                      icon: AppIconKind.play,
                      height: 40,
                      onTap: () =>
                          open(context, ExamIntroPage(subject: _subject)),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      '最佳 ${store.bestScore(_subject)} 分',
                      style: TextStyle(
                        fontSize: 10.5,
                        color: Colors.white.withOpacity(.55),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(.08),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white.withOpacity(.1)),
            ),
            child: const Center(
              child: AppIcon(AppIconKind.flag, size: 24, color: C.amber),
            ),
          ),
        ],
      ),
    );
  }

  Widget _typeCard(
    BuildContext context,
    TypeInsight stat, {
    required Color color,
    required AppIconKind icon,
  }) {
    final pal = Pal.of(context);
    return BezelCard(
      innerPadding: const EdgeInsets.fromLTRB(12, 12, 10, 11),
      onTap: () => open(
        context,
        QuizPage(
          subject: _subject,
          mode: 'type',
          type: stat.type,
          count: 30,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: color.withOpacity(.14),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Center(child: AppIcon(icon, size: 16, color: color)),
              ),
              const Spacer(),
              Text('${stat.total}', style: Txt.num(context, 16)),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            BankInsights.typeLabel(stat.type),
            style: Txt.title(context).copyWith(fontSize: 12.5),
          ),
          const SizedBox(height: 2),
          Text(
            stat.attempts == 0 ? '开始专项' : '正确率 ${stat.accuracy}%',
            style: Txt.micro(context).copyWith(
              color: stat.attempts == 0 ? pal.muted : pal.sub,
            ),
          ),
        ],
      ),
    );
  }

  Widget _mode(
    BuildContext context,
    String title,
    String sub,
    AppIconKind icon,
    String mode,
  ) {
    final pal = Pal.of(context);
    return BezelCard(
      innerPadding: const EdgeInsets.all(11),
      onTap: () => _openMode(context, mode),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: pal.tint,
              borderRadius: BorderRadius.circular(9),
            ),
            child: Center(child: AppIcon(icon, size: 16, color: pal.text)),
          ),
          const Spacer(),
          Text(title, style: Txt.title(context).copyWith(fontSize: 12.5)),
          const SizedBox(height: 2),
          Text(
            sub,
            style: Txt.micro(context),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _chapterRow(BuildContext context, ChapterInsight stat) {
    final pal = Pal.of(context);
    final chapter = Pal.of(context);
    final progressColor =
        stat.accuracy >= 90 ? C.mint : (stat.accuracy >= 70 ? C.amber : C.red);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: BezelCard(
        innerPadding: const EdgeInsets.fromLTRB(13, 12, 13, 12),
        onTap: () => _openChapter(context, stat),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: chapter.tint,
                borderRadius: BorderRadius.circular(11),
              ),
              child: Center(
                child: Text(
                  stat.id.split('c').last,
                  style: Txt.num(context, 12, color: chapter.sub),
                ),
              ),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          stat.title,
                          style: Txt.title(context).copyWith(fontSize: 12.5),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Text(
                        stat.attempts == 0 ? '未练习' : '${stat.accuracy}%',
                        style: Txt.micro(context).copyWith(
                          color: stat.attempts == 0 ? pal.muted : progressColor,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(3),
                    child: LinearProgressIndicator(
                      value: stat.progress,
                      minHeight: 3,
                      backgroundColor: pal.line,
                      valueColor: const AlwaysStoppedAnimation<Color>(C.amber),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${stat.done}/${stat.total} 题已练 · 点击查看知识点',
                    style: Txt.micro(context),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            const AppIcon(AppIconKind.right, size: 14, color: C.muted),
          ],
        ),
      ),
    );
  }

  Future<void> _openChapter(
    BuildContext context,
    ChapterInsight stat,
  ) async {
    final store = StoreScope.read(context);
    final bank = store.repo.bank(_subject);
    final chapter = bank.chapters.firstWhere(
      (item) => item.id == stat.id,
      orElse: () => Chapter(id: '', title: '', questions: const []),
    );
    final action = await showChapterOverview(
      context,
      subject: _subject,
      chapter: chapter,
    );
    if (!mounted || action == null) return;
    switch (action) {
      case ChapterAction.start:
        open(
          context,
          QuizPage(
            subject: _subject,
            mode: 'chapter',
            chapterId: chapter.id,
          ),
        );
        break;
      case ChapterAction.wrong:
        open(
          context,
          QuizPage(
            subject: _subject,
            mode: 'wrong',
            chapterId: chapter.id,
          ),
        );
        break;
      case ChapterAction.random:
        open(
          context,
          QuizPage(
            subject: _subject,
            mode: 'chapter',
            chapterId: chapter.id,
            count: 10,
          ),
        );
        break;
    }
  }

  void _openMode(BuildContext context, String mode) {
    if (mode == 'chapter') {
      _chapterPicker(context);
      return;
    }
    open(context, QuizPage(subject: _subject, mode: mode));
  }

  void _chapterPicker(BuildContext context) {
    final store = StoreScope.read(context);
    final bank = store.repo.bank(_subject);
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      constraints: const BoxConstraints(maxWidth: AppBreakpoints.sheet),
      builder: (ctx) {
        final pal = Pal.of(ctx);
        return Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(ctx).size.height * .72,
          ),
          decoration: BoxDecoration(
            color: pal.bg,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 9),
              Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: pal.line,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 15, 20, 8),
                child: Row(
                  children: [
                    Text('选择章节', style: Txt.h2(ctx)),
                    const Spacer(),
                    Text(
                      '${bank.chapters.length} 章',
                      style: Txt.micro(ctx),
                    ),
                  ],
                ),
              ),
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  padding: EdgeInsets.fromLTRB(
                    20,
                    4,
                    20,
                    20 + MediaQuery.of(ctx).padding.bottom,
                  ),
                  itemCount: bank.chapters.length,
                  itemBuilder: (_, i) {
                    final chapter = bank.chapters[i];
                    final done = chapter.questions
                        .where(
                          (q) => store.data
                              .progressOf(_subject)
                              .done
                              .contains(q.id),
                        )
                        .length;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: BezelCard(
                        innerPadding: const EdgeInsets.all(14),
                        onTap: () {
                          Navigator.pop(ctx);
                          open(
                            context,
                            QuizPage(
                              subject: _subject,
                              mode: 'chapter',
                              chapterId: chapter.id,
                            ),
                          );
                        },
                        child: Row(
                          children: [
                            Text(
                              chapter.id.split('c').last.padLeft(2, '0'),
                              style: Txt.num(ctx, 13, color: C.amberDeep),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    chapter.title,
                                    style:
                                        Txt.title(ctx).copyWith(fontSize: 12.5),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    '$done/${chapter.questions.length} 已练',
                                    style: Txt.micro(ctx),
                                  ),
                                ],
                              ),
                            ),
                            const AppIcon(
                              AppIconKind.right,
                              size: 14,
                              color: C.muted,
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Map<String, int> _attemptMap(AppStore store, TheoryBank bank) {
    return {
      for (final q in bank.all)
        q.id: store.data.questionProgress[q.id]?.attempts ?? 0,
    };
  }

  Map<String, int> _correctMap(AppStore store, TheoryBank bank) {
    return {
      for (final q in bank.all)
        q.id: store.data.questionProgress[q.id]?.correct ?? 0,
    };
  }

  Color _typeColor(String type) {
    if (type == 'multiple') return C.amberDeep;
    if (type == 'judge') return C.mintDeep;
    return C.graphite;
  }

  AppIconKind _typeIcon(String type) {
    if (type == 'multiple') return AppIconKind.check;
    if (type == 'judge') return AppIconKind.target;
    return AppIconKind.book;
  }

  Widget _vline(Pal pal) => Container(width: 1, height: 26, color: pal.line);

  Widget _segmented(BuildContext context) {
    final pal = Pal.of(context);
    return Container(
      height: 42,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: pal.tint,
        borderRadius: BorderRadius.circular(R.pill),
      ),
      child: Row(
        children: [1, 4].map((s) {
          final active = s == _subject;
          return Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => setState(() => _subject = s),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                decoration: BoxDecoration(
                  color: active ? pal.surface : Colors.transparent,
                  borderRadius: BorderRadius.circular(R.pill),
                  boxShadow: active
                      ? [
                          BoxShadow(
                            color: Colors.black.withOpacity(.06),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ]
                      : null,
                ),
                child: Center(
                  child: Text(
                    s == 1 ? '科目一' : '科目四',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                      color: active ? pal.text : pal.muted,
                    ),
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}
