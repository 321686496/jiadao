import 'package:flutter/material.dart';
import '../../core/models.dart';
import '../../core/store.dart';
import '../../core/theme.dart';
import '../../core/utils.dart';
import '../../widgets/brand.dart';
import '../../widgets/primitives.dart';
import '../../widgets/shell.dart';
import '../../app.dart';
import '../theory/exam_intro_page.dart';
import '../theory/practice_home_page.dart';
import '../theory/question_list_page.dart';
import '../practical/practical_page.dart';
import '../quiz_practical/quiz_page.dart';
import '../veteran/article_page.dart';

class HomePage extends StatelessWidget {
  final ValueChanged<int> onTab;
  const HomePage({super.key, required this.onTab});

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final pal = Pal.of(context);
    final target = store.data.profile.targetSubject;
    final bank = store.repo.bank(target == 2 || target == 3 ? 1 : target);
    final done = store.doneCount(bank.subject);
    final total = bank.all.length;
    final ratio = store.subjectRatio(bank.subject);
    final acc = store.subjectAccuracy(bank.subject);
    final days = U.daysUntil(store.data.profile.examDateMs);

    final recommend = _recommend(store);
    final hour = DateTime.now().hour;
    final greet = hour < 6
        ? '凌晨好'
        : hour < 11
            ? '早上好'
            : hour < 14
                ? '中午好'
                : hour < 19
                    ? '下午好'
                    : '晚上好';

    return PageScroll(
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 6, bottom: 2),
          child: Row(
            children: [
              const BrandWordmark(markSize: 30),
              const Spacer(),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                    color: pal.tint,
                    borderRadius: BorderRadius.circular(R.pill)),
                child: Row(
                  children: [
                    const AppIcon(AppIconKind.flame,
                        size: 13, color: C.amberDeep),
                    const SizedBox(width: 4),
                    Text(
                      '${store.data.streak.days} 天',
                      style: Txt.micro(context).copyWith(
                          color: pal.text, fontWeight: FontWeight.w700),
                    ),
                    Container(
                      width: 1,
                      height: 9,
                      margin: const EdgeInsets.symmetric(horizontal: 7),
                      color: pal.line,
                    ),
                    Text('今日 ${store.data.streak.todayCount} 题',
                        style: Txt.micro(context)),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Text('$greet，${store.data.profile.nickname}',
            style: Txt.small(context)),
        const SizedBox(height: 4),
        Text(
          store.data.profile.examDateMs != null && days >= 0
              ? '距科目${_cn(target)}考试还有 $days 天'
              : '先上车，再把路走熟',
          style: Txt.h1(context).copyWith(fontSize: 24),
        ),
        const SizedBox(height: 16),
        InkCard(
          padding: const EdgeInsets.fromLTRB(18, 16, 16, 16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const TagChip('继续学习', tone: ChipTone.dark),
                    const SizedBox(height: 9),
                    Text(
                        '科目${_cn(bank.subject)} · ${_currentChapter(store, bank.subject)}',
                        style: const TextStyle(
                            fontSize: 16,
                            height: 1.35,
                            fontWeight: FontWeight.w700,
                            color: Colors.white),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis),
                    const SizedBox(height: 5),
                    Text('已练 $done / $total 题 · 正确率 $acc%',
                        style: TextStyle(
                            fontSize: 11,
                            height: 1.5,
                            color: Colors.white.withOpacity(.62))),
                    const SizedBox(height: 12),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: ratio,
                        minHeight: 5,
                        backgroundColor: Colors.white.withOpacity(.12),
                        valueColor:
                            const AlwaysStoppedAnimation<Color>(C.amber),
                      ),
                    ),
                    const SizedBox(height: 14),
                    PillButton(
                      '继续练习',
                      icon: AppIconKind.arrowRight,
                      height: 40,
                      onTap: () => open(
                          context, PracticeHomePage(subject: bank.subject)),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              ProgressRing(
                value: ratio,
                size: 76,
                stroke: 5,
                track: Colors.white.withOpacity(.14),
                center: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('${(ratio * 100).round()}%',
                        style: Txt.num(context, 18, color: Colors.white)),
                    Text('进度',
                        style: TextStyle(
                            fontSize: 8.5,
                            color: Colors.white.withOpacity(.5))),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SectionHeader('四项考试', action: '题库'),
        _subjectGrid(context, store),
        const SectionHeader('快捷入口'),
        BezelCard(
          innerPadding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
          child: Row(
            children: [
              _quick(context, AppIconKind.flag, '模拟考试', () {
                open(context, ExamIntroPage(subject: bank.subject));
              }),
              _quick(context, AppIconKind.wheel, '3D 模拟', () => onTab(2)),
              _quick(context, AppIconKind.target, '实操考场', () {
                open(context, const PracticalQuizPage());
              }),
              _quick(context, AppIconKind.wrong, '错题本', () {
                open(
                    context, const QuestionListPage(wrong: true, title: '错题本'));
              }),
            ],
          ),
        ),
        const SizedBox(height: 10),
        BezelCard(
          innerPadding: const EdgeInsets.symmetric(vertical: 14),
          child: Row(
            children: [
              Expanded(child: StatCell('${store.totalAttempts}', '累计做题')),
              _divider(pal),
              Expanded(
                  child: StatCell('${store.accuracy}%', '正确率',
                      valueColor: C.mintDeep)),
              _divider(pal),
              Expanded(child: StatCell('${store.data.exams.length}', '模考次数')),
              _divider(pal),
              Expanded(
                  child: StatCell('${store.data.streak.days}', '连续天数',
                      valueColor: C.amberDeep)),
            ],
          ),
        ),
        SectionHeader('今日推荐', action: '全部', onAction: () => onTab(3)),
        if (recommend != null)
          BezelCard(
            innerPadding: const EdgeInsets.all(14),
            onTap: () => open(context, ArticlePage(articleId: recommend.id)),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                      color: C.amber.withOpacity(.18),
                      borderRadius: BorderRadius.circular(12)),
                  child: const Center(
                      child: AppIcon(AppIconKind.road,
                          size: 20, color: C.amberDeep)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(recommend.title,
                          style: Txt.title(context),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis),
                      const SizedBox(height: 3),
                      Text(
                          '${recommend.topic} · ${recommend.minutes} 分钟 · ${recommend.level}',
                          style: Txt.micro(context)),
                    ],
                  ),
                ),
                const AppIcon(AppIconKind.right, size: 16, color: C.muted),
              ],
            ),
          ),
      ],
    );
  }

  Widget _divider(Pal pal) => Container(width: 1, height: 26, color: pal.line);

  Widget _quick(
      BuildContext context, AppIconKind icon, String label, VoidCallback tap) {
    final pal = Pal.of(context);
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: tap,
        child: Column(
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                  color: pal.tint, borderRadius: BorderRadius.circular(14)),
              child: Center(child: AppIcon(icon, size: 21, color: pal.text)),
            ),
            const SizedBox(height: 7),
            Text(label,
                style: Txt.micro(context)
                    .copyWith(color: pal.sub, fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }

  Widget _subjectGrid(BuildContext context, AppStore store) {
    final cards = <Widget>[
      _subjectCard(
          context, store, 1, '科目一', '理论 · ${store.repo.km1.all.length} 题'),
      _subjectCard(context, store, 2, '科目二',
          '场地 · ${store.repo.practical.km2.length} 项'),
      _subjectCard(context, store, 3, '科目三',
          '道路 · ${store.repo.practical.km3.length} 项'),
      _subjectCard(
          context, store, 4, '科目四', '理论 · ${store.repo.km4.all.length} 题'),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = ((constraints.maxWidth + 10) / 140).floor().clamp(2, 4);
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: EdgeInsets.zero,
          itemCount: cards.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            mainAxisExtent: columns >= 4 ? 116 : 108,
          ),
          itemBuilder: (_, i) => cards[i],
        );
      },
    );
  }

  Widget _subjectCard(BuildContext context, AppStore store, int subject,
      String name, String sub) {
    final theory = subject == 1 || subject == 4;
    final ratio = theory ? store.subjectRatio(subject) : 0.0;
    final passed = theory
        ? store.data.exams.any((e) => e.subject == subject && e.passed)
        : subject == 2
            ? store.data.simPassed.containsAll(
                const ['garage', 'side', 'slope', 'rightangle', 'curve'])
            : store.data.simPassed
                .containsAll(const ['start', 'crossroad', 'parking']);
    final pal = Pal.of(context);
    return BezelCard(
      innerPadding: const EdgeInsets.all(12),
      onTap: () {
        if (theory) {
          open(context, PracticeHomePage(subject: subject));
        } else {
          open(context, PracticalSubjectPage(subject: subject));
        }
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  color: passed
                      ? C.mint.withOpacity(.16)
                      : C.amber.withOpacity(.20),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Center(
                  child: Text('$subject',
                      style: Txt.num(context, 12,
                          color: passed ? C.mintDeep : C.amberDeep)),
                ),
              ),
              const Spacer(),
              if (passed)
                const TagChip('已通过', tone: ChipTone.mint)
              else
                Text(
                  theory
                      ? (ratio > 0 ? '${(ratio * 100).round()}%' : '未开始')
                      : '攻略',
                  style: Txt.micro(context)
                      .copyWith(color: passed ? C.mintDeep : pal.muted),
                ),
            ],
          ),
          const Spacer(),
          Text(name, style: Txt.title(context)),
          const SizedBox(height: 1),
          Text(sub,
              style: Txt.micro(context),
              maxLines: 1,
              overflow: TextOverflow.ellipsis),
          const SizedBox(height: 7),
          ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: LinearProgressIndicator(
              value: ratio,
              minHeight: 3,
              backgroundColor: pal.line,
              valueColor:
                  AlwaysStoppedAnimation<Color>(passed ? C.mint : C.amber),
            ),
          ),
        ],
      ),
    );
  }

  String _cn(int subject) =>
      const {1: '一', 2: '二', 3: '三', 4: '四'}[subject] ?? '一';

  String _currentChapter(AppStore store, int subject) {
    final bank = store.repo.bank(subject);
    final done = store.data.progressOf(subject).done;
    for (final c in bank.chapters) {
      final unanswered = c.questions.where((q) => !done.contains(q.id)).length;
      if (unanswered > 0) return c.title;
    }
    return bank.chapters.isEmpty ? '章节练习' : bank.chapters.last.title;
  }

  VeteranArticle? _recommend(AppStore store) {
    if (store.repo.articles.isEmpty) return null;
    final unread =
        store.repo.articles.where((a) => !store.isArticleRead(a.id)).toList();
    final pool = unread.isEmpty ? store.repo.articles : unread;
    final day = DateTime.now().difference(DateTime(2020)).inDays;
    return pool[day % pool.length];
  }
}
