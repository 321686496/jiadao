import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../core/utils.dart';
import '../../widgets/primitives.dart';
import '../../widgets/shell.dart';

class ExamsPage extends StatelessWidget {
  const ExamsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final pal = Pal.of(context);
    final exams = store.data.exams;
    final pass = exams.where((e) => e.passed).length;

    return Scaffold(
      body: Column(
        children: [
          SafeArea(
            bottom: false,
            child: AppBarRow(title: '考试记录', subtitle: '${exams.length} 次模考 · 通过 $pass 次'),
          ),
          Expanded(
            child: exams.isEmpty
                ? const EmptyState(
                    icon: AppIconKind.chart,
                    title: '还没有考试记录',
                    desc: '完成一次模拟考试后，成绩会保存在这里',
                  )
                : PageScroll(
                    safeTop: false,
                    children: [
                      BezelCard(
                        innerPadding: const EdgeInsets.all(16),
                        child: Row(
                          children: [
                            Expanded(child: StatCell('${exams.length}', '总场次')),
                            Container(width: 1, height: 26, color: pal.line),
                            Expanded(child: StatCell('$pass', '通过', valueColor: C.mintDeep)),
                            Container(width: 1, height: 26, color: pal.line),
                            Expanded(
                              child: StatCell(
                                exams.isEmpty ? '0%' : '${(pass * 100 / exams.length).round()}%',
                                '通过率',
                                valueColor: C.amberDeep,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SectionHeader('最近成绩'),
                      ...exams.map((e) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: BezelCard(
                            innerPadding: const EdgeInsets.fromLTRB(13, 12, 13, 12),
                            child: Row(
                              children: [
                                Container(
                                  width: 40,
                                  height: 40,
                                  decoration: BoxDecoration(
                                    color: e.passed ? C.mint.withOpacity(.14) : C.red.withOpacity(.08),
                                    borderRadius: BorderRadius.circular(11),
                                  ),
                                  child: Center(
                                    child: Text('${e.score}',
                                        style: Txt.num(context, 15,
                                            color: e.passed ? C.mintDeep : C.red)),
                                  ),
                                ),
                                const SizedBox(width: 11),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text('科目${e.subject == 4 ? "四" : "一"}模拟考试',
                                          style: Txt.title(context).copyWith(fontSize: 12.5)),
                                      const SizedBox(height: 2),
                                      Text('${U.dateTimeLabel(e.atMs)} · 用时 ${U.duration(e.usedSec)}',
                                          style: Txt.micro(context)),
                                    ],
                                  ),
                                ),
                                TagChip(e.passed ? '通过' : '未通过',
                                    tone: e.passed ? ChipTone.mint : ChipTone.red),
                                const SizedBox(width: 4),
                                Text('${e.correct}/${e.total}', style: Txt.micro(context)),
                              ],
                            ),
                          ),
                        );
                      }),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}
