import 'package:flutter/material.dart';
import '../../core/logic.dart';
import '../../core/models.dart';
import '../../core/theme.dart';
import '../../core/utils.dart';
import '../../widgets/primitives.dart';
import '../../widgets/shell.dart';

class PracticalQuizPage extends StatefulWidget {
  const PracticalQuizPage({super.key});

  @override
  State<PracticalQuizPage> createState() => _PracticalQuizPageState();
}

class _PracticalQuizPageState extends State<PracticalQuizPage> {
  late List<QuizQuestion> _qs;
  int _index = 0;
  final Set<int> _selected = {};
  final TextEditingController _fill = TextEditingController();
  bool _submitted = false;
  int _correct = 0;
  bool _finished = false;
  final Map<String, bool> _result = {};

  @override
  void initState() {
    super.initState();
    final store = StoreScope.read(context);
    _qs = U.shuffled(store.repo.quiz).take(20).toList();
  }

  @override
  void dispose() {
    _fill.dispose();
    super.dispose();
  }

  bool _judge(QuizQuestion q) {
    if (q.isFill) return fillCorrect(_fill.text, q.accept);
    final a = [...q.answer]..sort();
    final b = _selected.toList()..sort();
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  void _submit() {
    final q = _qs[_index];
    final ok = _judge(q);
    setState(() {
      _submitted = true;
      if (ok) _correct++;
      _result[q.topic] = (_result[q.topic] ?? true) && ok;
    });
  }

  void _next() {
    if (_index < _qs.length - 1) {
      setState(() {
        _index++;
        _selected.clear();
        _fill.clear();
        _submitted = false;
      });
      return;
    }
    final score = (_correct / _qs.length * 100).round();
    StoreScope.read(context).setQuizBest(score);
    setState(() => _finished = true);
  }

  @override
  Widget build(BuildContext context) {
    if (_qs.isEmpty) {
      return Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              const AppBarRow(title: '实操考场'),
              const Expanded(child: EmptyState(icon: AppIconKind.target, title: '实操题库暂未加载')),
            ],
          ),
        ),
      );
    }
    if (_finished) return _resultView(context);
    final q = _qs[_index];
    final pal = Pal.of(context);

    return Scaffold(
      body: Column(
        children: [
          SafeArea(
            bottom: false,
            child: AppBarRow(
              title: '实操考场',
              subtitle: '第 ${_index + 1} / ${_qs.length} 题 · 每题 5 分',
              trailing: Text('答对 $_correct', style: Txt.micro(context).copyWith(color: C.mintDeep)),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(3),
              child: LinearProgressIndicator(
                value: (_index + 1) / _qs.length,
                minHeight: 3,
                backgroundColor: pal.line,
                valueColor: const AlwaysStoppedAnimation<Color>(C.amber),
              ),
            ),
          ),
          Expanded(
            child: PageScroll(
              safeTop: false,
              children: [
                Row(
                  children: [
                    TagChip(q.isFill ? '填空题' : (q.isMultiple ? '多选题' : '单选题'), tone: ChipTone.amber),
                    const SizedBox(width: 6),
                    TagChip(q.topic, tone: ChipTone.mint),
                  ],
                ),
                const SizedBox(height: 12),
                Text(q.stem, style: Txt.body(context).copyWith(fontSize: 15.5, height: 1.7, fontWeight: FontWeight.w500)),
                const SizedBox(height: 16),
                if (q.isFill) _fillField(pal, q) else ...List.generate(q.options.length, (i) => _option(context, q, i)),
                if (_submitted) ...[
                  const SizedBox(height: 6),
                  BezelCard(
                    innerPadding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        TagChip(_judge(q) ? '回答正确' : '回答错误',
                            tone: _judge(q) ? ChipTone.mint : ChipTone.red),
                        const SizedBox(height: 8),
                        Text(
                          q.isFill ? '参考答案：${q.accept.first}' : '正确答案：${q.answer.map((i) => q.options[i]).join('、')}',
                          style: Txt.micro(context).copyWith(color: pal.text, fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 6),
                        Text(q.explain, style: Txt.body(context)),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                PillButton(
                  _submitted ? (_index >= _qs.length - 1 ? '查看成绩' : '下一题') : '确认作答',
                  icon: _submitted ? AppIconKind.arrowRight : AppIconKind.check,
                  expand: true,
                  onTap: _submitted
                      ? _next
                      : (_selected.isEmpty && _fill.text.trim().isEmpty ? null : _submit),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _fillField(Pal pal, QuizQuestion q) {
    return TextField(
      controller: _fill,
      enabled: !_submitted,
      style: Txt.body(context).copyWith(fontSize: 14, fontWeight: FontWeight.w600),
      decoration: InputDecoration(
        hintText: '在此填写答案',
        hintStyle: Txt.small(context).copyWith(color: pal.muted),
        filled: true,
        fillColor: pal.surface,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(R.list),
          borderSide: BorderSide(color: pal.line),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(R.list),
          borderSide: BorderSide(color: pal.line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(R.list),
          borderSide: const BorderSide(color: C.amber, width: 1.4),
        ),
      ),
      onSubmitted: (_) {
        if (!_submitted && _fill.text.trim().isNotEmpty) _submit();
      },
    );
  }

  Widget _option(BuildContext context, QuizQuestion q, int i) {
    final pal = Pal.of(context);
    final typed = _selected.contains(i);
    final isAnswer = q.answer.contains(i);
    Color bg = pal.surface;
    Color border = pal.line;
    if (_submitted) {
      if (isAnswer) {
        bg = C.mint.withOpacity(.12);
        border = C.mint.withOpacity(.55);
      } else if (typed) {
        bg = C.red.withOpacity(.08);
        border = C.red.withOpacity(.45);
      }
    } else if (typed) {
      bg = C.amber.withOpacity(.10);
      border = C.amber;
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: GestureDetector(
        onTap: _submitted
            ? null
            : () => setState(() {
                  if (q.isMultiple) {
                    if (!_selected.remove(i)) _selected.add(i);
                  } else {
                    _selected
                      ..clear()
                      ..add(i);
                  }
                }),
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 170),
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(R.list),
            border: Border.all(color: border),
          ),
          child: Row(
            children: [
              Text('${String.fromCharCode(65 + i)}. ',
                  style: Txt.title(context).copyWith(fontSize: 12.5, color: pal.sub)),
              Expanded(child: Text(q.options[i], style: Txt.body(context).copyWith(fontSize: 13))),
              if (_submitted && isAnswer) const AppIcon(AppIconKind.check, size: 15, color: C.mintDeep),
            ],
          ),
        ),
      ),
    );
  }

  Widget _resultView(BuildContext context) {
    final score = (_correct / _qs.length * 100).round();
    final passed = score >= 80;
    final pal = Pal.of(context);
    final weak = _result.entries.where((e) => !e.value).map((e) => e.key).toSet().toList();
    return Scaffold(
      body: Column(
        children: [
          SafeArea(
            bottom: false,
            child: AppBarRow(
              title: '实操成绩',
              subtitle: '${_correct} / ${_qs.length} 题正确',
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
                  padding: const EdgeInsets.all(22),
                  child: Column(
                    children: [
                      TagChip(passed ? '本次合格' : '本次未合格', tone: passed ? ChipTone.mint : ChipTone.red),
                      const SizedBox(height: 12),
                      Text('$score', style: Txt.num(context, 60, color: Colors.white)),
                      Text('分 · 80 分合格', style: TextStyle(fontSize: 10.5, color: Colors.white.withOpacity(.5))),
                      const SizedBox(height: 12),
                      Text(
                        passed ? '实操知识掌握不错，建议去 3D 场景走一遍流程。' : '先复习扣分项与操作顺序，再做一轮。',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 11.5, height: 1.7, color: Colors.white.withOpacity(.62)),
                      ),
                    ],
                  ),
                ),
                const SectionHeader('薄弱模块'),
                BezelCard(
                  innerPadding: const EdgeInsets.all(14),
                  child: weak.isEmpty
                      ? Row(
                          children: [
                            const AppIcon(AppIconKind.check, size: 18, color: C.mintDeep),
                            const SizedBox(width: 8),
                            Text('没有明显薄弱项', style: Txt.title(context).copyWith(fontSize: 12.5)),
                          ],
                        )
                      : Wrap(
                          spacing: 7,
                          runSpacing: 7,
                          children: weak.map((t) => TagChip(t, tone: ChipTone.red)).toList(),
                        ),
                ),
                const SizedBox(height: 16),
                PillButton('再考一次', icon: AppIconKind.refresh, expand: true, onTap: () {
                  setState(() {
                    _qs = U.shuffled(StoreScope.read(context).repo.quiz).take(20).toList();
                    _index = 0;
                    _correct = 0;
                    _selected.clear();
                    _fill.clear();
                    _submitted = false;
                    _finished = false;
                    _result.clear();
                  });
                }),
                const SizedBox(height: 10),
                PillButton('返回', tone: PillTone.ghost, expand: true, onTap: () => Navigator.of(context).pop()),
                const SizedBox(height: 16),
                Center(child: Text('题目为知识化演练，不替代实车训练', style: Txt.micro(context).copyWith(color: pal.muted))),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
