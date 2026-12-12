import 'package:flutter/material.dart';
import '../../core/logic.dart';
import '../../core/theme.dart';
import '../../widgets/primitives.dart';
import '../../widgets/shell.dart';
import 'quiz_page.dart';

class ExamIntroPage extends StatelessWidget {
  final int subject;
  const ExamIntroPage({super.key, required this.subject});

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final pal = Pal.of(context);
    final cfg = PaperConfig.of(subject);
    final name = subject == 4 ? '科目四' : '科目一';
    final records = store.data.exams.where((e) => e.subject == subject).toList();

    return Scaffold(
      body: Column(
        children: [
          SafeArea(bottom: false, child: AppBarRow(title: '模拟考试', subtitle: '$name · 真实考试规则')),
          Expanded(
            child: PageScroll(
              safeTop: false,
              children: [
                InkCard(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const TagChip('OFFICIAL RULE', tone: ChipTone.dark),
                          const Spacer(),
                          Text('最佳 ${store.bestScore(subject)} 分',
                              style: TextStyle(fontSize: 10.5, color: Colors.white.withOpacity(.55))),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text('$name · 全真模拟', style: Txt.h2(context).copyWith(color: Colors.white)),
                      const SizedBox(height: 6),
                      Text('从 ${subject == 4 ? '安全文明驾驶' : '交通法规与信号'} 题库随机组卷，交卷生成章节诊断。',
                          style: TextStyle(fontSize: 11.5, height: 1.6, color: Colors.white.withOpacity(.6))),
                      const SizedBox(height: 18),
                      Row(
                        children: [
                          _metric(context, '${cfg.count}', '题目数量'),
                          _vline(),
                          _metric(context, '${cfg.minutes}', '限时分钟'),
                          _vline(),
                          _metric(context, '${cfg.passScore}', '及格分数'),
                        ],
                      ),
                    ],
                  ),
                ),
                const SectionHeader('考试须知'),
                BezelCard(
                  innerPadding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
                  child: Column(
                    children: [
                      _rule(context, '答题时间', '共 ${cfg.minutes} 分钟，倒计时结束自动交卷'),
                      _rule(context, '计分方式', '共 ${cfg.count} 题，每题 ${cfg.pointsPer} 分，满分 100 分'),
                      _rule(context, '及格标准', '${cfg.passScore} 分及格，未答题目按错误计分'),
                      _rule(context, '题目类型', subject == 4 ? '单选、多选、判断，多选题少选或多选均不得分' : '单选题与判断题', last: true),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: C.red.withOpacity(.06),
                    borderRadius: BorderRadius.circular(R.list),
                    border: Border.all(color: C.red.withOpacity(.16)),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const AppIcon(AppIconKind.info, size: 16, color: C.red),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text('中途退出考试视为本次不通过，且不生成成绩报告。建议预留完整时间后再开始。',
                            style: Txt.small(context).copyWith(color: C.red, height: 1.6)),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                PillButton('开始考试', icon: AppIconKind.play, expand: true, onTap: () {
                  Navigator.of(context).pushReplacement(
                    PageRouteBuilder<void>(
                      transitionDuration: const Duration(milliseconds: 300),
                      pageBuilder: (_, __, ___) => QuizPage(subject: subject, mode: 'exam', seed: DateTime.now().millisecondsSinceEpoch % 100000),
                    ),
                  );
                }),
                const SizedBox(height: 10),
                Center(
                  child: Text(
                    records.isEmpty ? '还没有考试记录' : '历史 ${records.length} 次 · 通过 ${records.where((e) => e.passed).length} 次',
                    style: Txt.micro(context).copyWith(color: pal.muted),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _vline() => Container(
    width: 1,
    height: 30,
    margin: const EdgeInsets.symmetric(horizontal: 8),
    color: Colors.white.withOpacity(.12),
  );

  Widget _metric(BuildContext context, String value, String label) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(value, style: Txt.num(context, 25, color: Colors.white)),
          const SizedBox(height: 2),
          Text(label, style: TextStyle(fontSize: 9.5, color: Colors.white.withOpacity(.5))),
        ],
      ),
    );
  }

  Widget _rule(BuildContext context, String title, String desc, {bool last = false}) {
    final pal = Pal.of(context);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 11),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 62,
                child: Text(title, style: Txt.micro(context).copyWith(color: pal.text, fontWeight: FontWeight.w700)),
              ),
              Expanded(child: Text(desc, style: Txt.small(context))),
            ],
          ),
        ),
        if (!last) Divider(height: 1, color: pal.line),
      ],
    );
  }
}
