import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../widgets/primitives.dart';
import '../../widgets/shell.dart';

class LightsPage extends StatefulWidget {
  const LightsPage({super.key});

  @override
  State<LightsPage> createState() => _LightsPageState();
}

class _LightsPageState extends State<LightsPage> {
  int _index = 0;
  final Set<int> _selected = {};
  bool _submitted = false;
  int _correct = 0;
  bool _finished = false;

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final list = store.repo.practical.lights;
    final pal = Pal.of(context);

    if (list.isEmpty) {
      return Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              const AppBarRow(title: '灯光模拟'),
              const Expanded(child: EmptyState(icon: AppIconKind.light, title: '灯光题库暂未加载')),
            ],
          ),
        ),
      );
    }

    final q = list[_index];

    return Scaffold(
      body: Column(
        children: [
          SafeArea(
            bottom: false,
            child: AppBarRow(
              title: '灯光模拟考试',
              subtitle: _finished ? '结果' : '第 ${_index + 1} / ${list.length} 题',
              trailing: _finished
                  ? null
                  : Text('答对 $_correct', style: Txt.micro(context).copyWith(color: C.mintDeep)),
            ),
          ),
          if (!_finished)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(3),
                child: LinearProgressIndicator(
                  value: (_index + 1) / list.length,
                  minHeight: 3,
                  backgroundColor: pal.line,
                  valueColor: const AlwaysStoppedAnimation<Color>(C.amber),
                ),
              ),
            ),
          Expanded(
            child: _finished
                ? _result(context, list.length)
                : PageScroll(
                    safeTop: false,
                    children: [
                      InkCard(
                        padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const TagChip('夜间灯光指令', tone: ChipTone.dark),
                            const SizedBox(height: 14),
                            Text('「${q.prompt}」',
                                style: const TextStyle(
                                  fontSize: 18,
                                  height: 1.65,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: .3,
                                  color: Colors.white,
                                )),
                            const SizedBox(height: 10),
                            Text('听到指令后，选择应开启的灯光（可多选）',
                                style: TextStyle(fontSize: 10.5, color: Colors.white.withOpacity(.55))),
                          ],
                        ),
                      ),
                      const SectionHeader('灯光操作'),
                      ...List.generate(q.options.length, (i) {
                        final typed = _selected.contains(i);
                        final isAnswer = q.answer.contains(i);
                        Color bg = pal.surface;
                        Color border = pal.line;
                        Color fg = pal.text;
                        if (_submitted) {
                          if (isAnswer) {
                            bg = C.mint.withOpacity(.12);
                            border = C.mint.withOpacity(.55);
                            fg = C.mintDeep;
                          } else if (typed) {
                            bg = C.red.withOpacity(.08);
                            border = C.red.withOpacity(.45);
                            fg = C.red;
                          }
                        } else if (typed) {
                          bg = C.amber.withOpacity(.12);
                          border = C.amber;
                          fg = C.ink;
                        }
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: GestureDetector(
                            onTap: _submitted ? null : () => setState(() {
                              if (!_selected.remove(i)) _selected.add(i);
                            }),
                            behavior: HitTestBehavior.opaque,
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 170),
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                              decoration: BoxDecoration(
                                color: bg,
                                borderRadius: BorderRadius.circular(R.list),
                                border: Border.all(color: border),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 18,
                                    height: 18,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: typed ? fg : Colors.transparent,
                                      border: Border.all(color: typed ? fg : pal.muted, width: 1.4),
                                    ),
                                    child: typed
                                        ? Center(
                                            child: AppIcon(AppIconKind.check, size: 11, color: bg,
                                                stroke: 2.4),
                                          )
                                        : null,
                                  ),
                                  const SizedBox(width: 11),
                                  Expanded(child: Text(q.options[i], style: Txt.body(context).copyWith(fontSize: 13, color: fg))),
                                  if (_submitted && isAnswer)
                                    const AppIcon(AppIconKind.check, size: 15, color: C.mintDeep),
                                ],
                              ),
                            ),
                          ),
                        );
                      }),
                      if (_submitted) ...[
                        const SizedBox(height: 6),
                        BezelCard(
                          innerPadding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              TagChip(_isCorrect(q) ? '操作正确' : '操作错误',
                                  tone: _isCorrect(q) ? ChipTone.mint : ChipTone.red),
                              const SizedBox(height: 8),
                              Text(q.explain, style: Txt.body(context)),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: 14),
                      PillButton(
                        _submitted ? (_index == list.length - 1 ? '查看结果' : '下一题') : '提交操作',
                        icon: _submitted ? AppIconKind.arrowRight : AppIconKind.light,
                        expand: true,
                        onTap: _selected.isEmpty && !_submitted
                            ? null
                            : () {
                                if (!_submitted) {
                                  setState(() {
                                    _submitted = true;
                                    if (_isCorrect(q)) _correct++;
                                  });
                                } else if (_index < list.length - 1) {
                                  setState(() {
                                    _index++;
                                    _selected.clear();
                                    _submitted = false;
                                  });
                                } else {
                                  store.setLightsBest(_correct);
                                  setState(() => _finished = true);
                                }
                              },
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  bool _isCorrect(dynamic q) {
    final a = List<int>.from(q.answer as List);
    final b = _selected.toList();
    a.sort();
    b.sort();
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  Widget _result(BuildContext context, int total) {
    final pal = Pal.of(context);
    final pass = _correct >= (total * .9).ceil();
    return PageScroll(
      safeTop: false,
      children: [
        const SizedBox(height: 20),
        InkCard(
          padding: const EdgeInsets.all(22),
          child: Column(
            children: [
              TagChip(pass ? '灯光操作熟练' : '再练一轮', tone: pass ? ChipTone.mint : ChipTone.red),
              const SizedBox(height: 14),
              Text('$_correct / $total', style: Txt.num(context, 56, color: Colors.white)),
              const SizedBox(height: 4),
              Text('答对题数', style: TextStyle(fontSize: 11, color: Colors.white.withOpacity(.5))),
              const SizedBox(height: 12),
              Text(
                pass ? '灯光指令已基本形成条件反射，考前再过一次即可。' : '建议按场景重新记忆：会车、跟车、路口、超车、停车。',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 11.5, height: 1.7, color: Colors.white.withOpacity(.62)),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        PillButton('再练一次', icon: AppIconKind.refresh, expand: true, onTap: () {
          setState(() {
            _index = 0;
            _selected.clear();
            _submitted = false;
            _correct = 0;
            _finished = false;
          });
        }),
        const SizedBox(height: 10),
        PillButton('返回', tone: PillTone.ghost, expand: true, onTap: () => Navigator.of(context).pop()),
        const SizedBox(height: 20),
        Center(child: Text('提示：灯光操作按当地考试系统语音为准', style: Txt.micro(context).copyWith(color: pal.muted))),
      ],
    );
  }
}
