import 'package:flutter/material.dart';
import '../../core/models.dart';
import '../../core/store.dart';
import '../../core/theme.dart';
import '../../widgets/primitives.dart';
import '../../widgets/shell.dart';
import '../../app.dart';
import 'exam_intro_page.dart';
import 'quiz_page.dart';

class PracticeHomePage extends StatelessWidget {
  final int subject;
  const PracticeHomePage({super.key, required this.subject});

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final bank = store.repo.bank(subject);
    final prog = store.data.progressOf(subject);
    final ratio = store.subjectRatio(subject);
    final subjectName = subject == 4 ? '科目四' : '科目一';

    return Scaffold(
      body: Column(
        children: [
          SafeArea(
            bottom: false,
            child: AppBarRow(
              title: subjectName,
              subtitle: '${bank.all.length} 题 · ${bank.chapters.length} 章 · 90 分及格',
            ),
          ),
          Expanded(
            child: PageScroll(
              safeTop: false,
              children: [
                InkCard(
                  padding: const EdgeInsets.fromLTRB(18, 16, 16, 16),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const TagChip('备考进度', tone: ChipTone.dark),
                            const SizedBox(height: 9),
                            Text('${prog.done.length} / ${bank.all.length}',
                                style: Txt.num(context, 27, color: Colors.white)),
                            const SizedBox(height: 2),
                            Text('已练题目 · 正确率 ${store.subjectAccuracy(subject)}%',
                                style: TextStyle(fontSize: 11, color: Colors.white.withOpacity(.6))),
                            const SizedBox(height: 13),
                            Row(
                              children: [
                                PillButton('继续练习', icon: AppIconKind.arrowRight, height: 40,
                                    onTap: () => open(context, QuizPage(subject: subject, mode: 'sequence'))),
                                const SizedBox(width: 9),
                                PillButton('模拟考试', tone: PillTone.ghost, height: 40,
                                    onTap: () => open(context, ExamIntroPage(subject: subject))),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      ProgressRing(
                        value: ratio,
                        size: 80,
                        track: Colors.white.withOpacity(.14),
                        center: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text('${(ratio * 100).round()}%', style: Txt.num(context, 18, color: Colors.white)),
                            Text('完成度', style: TextStyle(fontSize: 8.5, color: Colors.white.withOpacity(.5))),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SectionHeader('练习模式'),
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  padding: EdgeInsets.zero,
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                  childAspectRatio: 2.25,
                  children: [
                    _mode(context, '顺序练习', '按题库顺序', AppIconKind.book, 'sequence'),
                    _mode(context, '章节练习', '逐章攻克', AppIconKind.road, 'chapter'),
                    _mode(context, '随机 20 题', '碎片时间', AppIconKind.refresh, 'random'),
                    _mode(context, '错题重做', '连对 2 次移出', AppIconKind.wrong, 'wrong'),
                    _mode(context, '收藏练习', '只看星标', AppIconKind.star, 'favorite'),
                    _mode(context, '未做练习', '查漏补缺', AppIconKind.plus, 'undone'),
                  ],
                ),
                const SectionHeader('章节进度'),
                ...bank.chapters.map((c) => _chapterRow(context, store, c, prog)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _mode(BuildContext context, String title, String sub, AppIconKind icon, String mode) {
    final pal = Pal.of(context);
    return BezelCard(
      innerPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      onTap: () => open(context, QuizPage(subject: subject, mode: mode)),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(color: pal.tint, borderRadius: BorderRadius.circular(10)),
            child: Center(child: AppIcon(icon, size: 17, color: pal.text)),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(title, style: Txt.title(context).copyWith(fontSize: 12.5), maxLines: 1, overflow: TextOverflow.ellipsis),
                const SizedBox(height: 2),
                Text(sub, style: Txt.micro(context), maxLines: 1, overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _chapterRow(BuildContext context, AppStore store, Chapter c, dynamic prog) {
    final pal = Pal.of(context);
    final done = c.questions.where((q) => store.data.progressOf(subject).done.contains(q.id)).length;
    final ratio = c.questions.isEmpty ? 0.0 : done / c.questions.length;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: BezelCard(
        innerPadding: const EdgeInsets.fromLTRB(13, 12, 13, 12),
        onTap: () => open(context, QuizPage(subject: subject, mode: 'chapter', chapterId: c.id)),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(c.title, style: Txt.title(context).copyWith(fontSize: 12.5),
                            maxLines: 1, overflow: TextOverflow.ellipsis),
                      ),
                      Text('$done/${c.questions.length}', style: Txt.micro(context)),
                    ],
                  ),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(3),
                    child: LinearProgressIndicator(
                      value: ratio,
                      minHeight: 3,
                      backgroundColor: pal.line,
                      valueColor: const AlwaysStoppedAnimation<Color>(C.amber),
                    ),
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
}
