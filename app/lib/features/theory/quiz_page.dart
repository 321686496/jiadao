import 'dart:async';
import 'package:flutter/material.dart';
import '../../core/logic.dart';
import '../../core/models.dart';
import '../../core/practice_builder.dart';
import '../../core/store.dart';
import '../../core/theme.dart';
import '../../core/utils.dart';
import '../../widgets/primitives.dart';
import '../../widgets/shell.dart';
import 'exam_result_page.dart';

class QuizPage extends StatefulWidget {
  final int subject;
  final String
      mode; // sequence | chapter | random | wrong | favorite | undone | exam
  final String? chapterId;
  final String? type;
  final String? knowledgePointId;
  final int? count;
  final int? seed;
  const QuizPage({
    super.key,
    required this.subject,
    required this.mode,
    this.chapterId,
    this.type,
    this.knowledgePointId,
    this.count,
    this.seed,
  });

  @override
  State<QuizPage> createState() => _QuizPageState();
}

class _QuizPageState extends State<QuizPage> {
  late List<Question> _qs;
  final Map<String, List<int>> _answers = {};
  final Set<String> _judged = {};
  final Set<String> _recorded = {};
  final Set<String> _flagged = {};
  int _index = 0;
  int _remaining = 0;
  Timer? _timer;
  bool _allowPop = false;
  PaperConfig get _cfg => PaperConfig.of(widget.subject);
  bool get isExam => widget.mode == 'exam';

  @override
  void initState() {
    super.initState();
    _build();
    if (isExam && _qs.isNotEmpty) {
      _remaining = _cfg.minutes * 60;
      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted) return;
        setState(() {
          if (_remaining > 0) _remaining -= 1;
        });
        if (_remaining <= 0) {
          _timer?.cancel();
          _submit(auto: true);
        }
      });
    }
  }

  void _build() {
    final store = StoreScope.read(context);
    final bank = store.repo.bank(widget.subject);
    final mode = _practiceMode(widget.mode);
    final progress = store.data.progressOf(widget.subject);
    final list = PracticeSetBuilder.build(
      bank: bank,
      mode: mode,
      chapterId: widget.chapterId ?? '',
      type: widget.type ?? '',
      knowledgePointId: widget.knowledgePointId ?? '',
      count: mode == PracticeMode.exam ? _cfg.count : widget.count,
      seed: widget.seed,
      done: progress.done,
      wrong: store
          .wrongQuestions(subject: widget.subject)
          .map((q) => q.id)
          .toSet(),
      favorites: store
          .favoriteQuestions(subject: widget.subject)
          .map((q) => q.id)
          .toSet(),
    );
    _qs = list;
    if (widget.mode == 'sequence') {
      final lp = store.data.lastPractice;
      if (lp.subject == widget.subject &&
          lp.index > 0 &&
          lp.index < _qs.length) {
        _index = lp.index;
      }
    }
  }

  PracticeMode _practiceMode(String mode) {
    switch (mode) {
      case 'exam':
        return PracticeMode.exam;
      case 'chapter':
        return PracticeMode.chapter;
      case 'random':
        return PracticeMode.random;
      case 'wrong':
        return PracticeMode.wrong;
      case 'favorite':
        return PracticeMode.favorite;
      case 'undone':
        return PracticeMode.undone;
      case 'type':
        return PracticeMode.type;
      case 'knowledge':
        return PracticeMode.knowledge;
      default:
        return PracticeMode.sequence;
    }
  }

  Question get _q => _qs[_index];
  bool get _judgedNow => _judged.contains(_q.id);
  List<int> get _selected => _answers[_q.id] ?? const [];

  bool _isCorrect(Question q, List<int> sel) {
    if (sel.length != q.answer.length) return false;
    final a = [...sel]..sort();
    final b = [...q.answer]..sort();
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  void _pick(int i) {
    if (isExam) {
      final q = _q;
      final cur = List<int>.from(_selected);
      if (q.isMultiple) {
        if (cur.contains(i)) {
          cur.remove(i);
        } else {
          cur.add(i);
        }
      } else {
        cur
          ..clear()
          ..add(i);
      }
      setState(() => _answers[q.id] = cur);
      return;
    }
    if (_judgedNow) return;
    final q = _q;
    final cur = List<int>.from(_selected);
    if (q.isMultiple) {
      if (cur.contains(i)) {
        cur.remove(i);
      } else {
        cur.add(i);
      }
      setState(() => _answers[q.id] = cur);
      return;
    }
    setState(() => _answers[q.id] = [i]);
    _judge();
  }

  void _judge() {
    final q = _q;
    if (_judged.contains(q.id)) return;
    final ok = _isCorrect(q, _selected);
    _judged.add(q.id);
    if (_recorded.add(q.id)) {
      StoreScope.read(context).recordPracticeAnswer(q, widget.subject, ok);
    }
    setState(() {});
  }

  void _next() {
    if (_index >= _qs.length - 1) {
      _finishPractice();
      return;
    }
    setState(() => _index += 1);
    _saveCursor();
  }

  void _prev() {
    if (_index > 0) {
      setState(() => _index -= 1);
      _saveCursor();
    }
  }

  void _saveCursor() {
    if (!isExam) {
      StoreScope.read(context).setLastPractice(
        subject: widget.subject,
        mode: widget.mode,
        index: _index,
        chapterId: widget.chapterId ?? '',
      );
    }
  }

  void _finishPractice() {
    final total = _judged.length;
    var correct = 0;
    for (final id in _judged) {
      final q = _qs.firstWhere((e) => e.id == id);
      if (_isCorrect(q, _answers[id] ?? const [])) correct++;
    }
    final rate = total == 0 ? 0 : (correct * 100 / total).round();
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Pal.of(ctx).surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('练习完成', style: Txt.h2(ctx)),
              const SizedBox(height: 6),
              Text('本次作答 $total 题 · 正确率 $rate%', style: Txt.small(ctx)),
              const SizedBox(height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  StatCell('$correct', '答对', valueColor: C.mintDeep),
                  const SizedBox(width: 34),
                  StatCell('${total - correct}', '答错', valueColor: C.red),
                ],
              ),
              const SizedBox(height: 20),
              PillButton('返回', expand: true, onTap: () {
                Navigator.of(ctx).pop();
                Navigator.of(context).pop();
              }),
            ],
          ),
        ),
      ),
    );
  }

  void _submit({bool auto = false}) {
    if (!isExam) {
      _finishPractice();
      return;
    }
    _timer?.cancel();
    var correct = 0;
    var answered = 0;
    for (final q in _qs) {
      final sel = _answers[q.id];
      if (sel != null && sel.isNotEmpty) answered++;
      if (sel != null && _isCorrect(q, sel)) correct++;
    }
    final score = correct * _cfg.pointsPer;
    final used = _cfg.minutes * 60 - _remaining;
    final record = ExamRecord(
      subject: widget.subject,
      score: score,
      passed: score >= _cfg.passScore,
      usedSec: used,
      atMs: DateTime.now().millisecondsSinceEpoch,
      total: _qs.length,
      correct: correct,
    );
    StoreScope.read(context).addExamRecord(record);
    _allowPop = true;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 320),
        pageBuilder: (_, __, ___) => ExamResultPage(
          subject: widget.subject,
          questions: _qs,
          answers: Map<String, List<int>>.from(_answers),
          usedSec: used,
          score: score,
          correct: correct,
          unanswered: _qs.length - answered,
          autoSubmitted: auto,
        ),
      ),
    );
  }

  void _confirmExit() {
    if (!isExam) {
      Navigator.of(context).pop();
      return;
    }
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Pal.of(ctx).surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: Text('退出考试？', style: Txt.h3(ctx)),
        content: Text('中途退出本次模考视为未通过，且不会生成成绩报告。', style: Txt.small(ctx)),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('继续答题', style: TextStyle(color: C.graphite))),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              _allowPop = true;
              Navigator.of(context).pop();
            },
            child: const Text('确认退出', style: TextStyle(color: C.red)),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final pal = Pal.of(context);

    if (_qs.isEmpty) {
      return Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              AppBarRow(title: _modeName),
              Expanded(
                child: EmptyState(
                  icon: AppIconKind.book,
                  title: '这里还没有题目',
                  desc: widget.mode == 'wrong' ? '答错的题会自动进入错题本' : '换个模式继续练习吧',
                  action: PillButton('返回',
                      tone: PillTone.ghost,
                      onTap: () => Navigator.of(context).pop()),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return WillPopScope(
      onWillPop: () async {
        if (_allowPop || !isExam) return true;
        _confirmExit();
        return false;
      },
      child: Scaffold(
        body: Column(
          children: [
            SafeArea(bottom: false, child: _header(context, store)),
            Expanded(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 560),
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
                    physics: const BouncingScrollPhysics(),
                    children: [
                      _qHead(context, store),
                      const SizedBox(height: 12),
                      Text(_q.stem,
                          style: Txt.body(context).copyWith(
                              fontSize: 15.5,
                              height: 1.7,
                              fontWeight: FontWeight.w500)),
                      const SizedBox(height: 16),
                      ...List.generate(
                          _q.options.length, (i) => _option(context, i)),
                      if (_q.isMultiple &&
                          !isExam &&
                          !_judgedNow &&
                          _selected.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child:
                              PillButton('确认答案', expand: true, onTap: _judge),
                        ),
                      if (_judgedNow) _explain(context),
                      const SizedBox(height: 20),
                    ],
                  ),
                ),
              ),
            ),
            _bottomBar(context, store, pal),
          ],
        ),
      ),
    );
  }

  String get _modeName {
    switch (widget.mode) {
      case 'exam':
        return '模拟考试';
      case 'chapter':
        return '章节练习';
      case 'random':
        return '随机练习';
      case 'wrong':
        return '错题重做';
      case 'favorite':
        return '收藏练习';
      case 'undone':
        return '未做练习';
      case 'type':
        if (widget.type == 'multiple') return '多选专项';
        if (widget.type == 'judge') return '判断专项';
        return '单选专项';
      case 'knowledge':
        return '知识点练习';
      default:
        return '顺序练习';
    }
  }

  Widget _header(BuildContext context, AppStore store) {
    final pal = Pal.of(context);
    final answered = _answers.length;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 6, 14, 10),
          child: Row(
            children: [
              Pressable(
                onTap: _confirmExit,
                child: Container(
                  width: 38,
                  height: 38,
                  decoration:
                      BoxDecoration(color: pal.tint, shape: BoxShape.circle),
                  child: Center(
                      child:
                          AppIcon(AppIconKind.left, size: 19, color: pal.text)),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(_modeName, style: Txt.title(context)),
                    Text('第 ${_index + 1} / ${_qs.length} 题',
                        style: Txt.micro(context)),
                  ],
                ),
              ),
              if (isExam)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: _remaining < 300 ? C.red.withOpacity(.1) : pal.tint,
                    borderRadius: BorderRadius.circular(R.pill),
                  ),
                  child: Row(
                    children: [
                      AppIcon(AppIconKind.clock,
                          size: 13, color: _remaining < 300 ? C.red : pal.sub),
                      const SizedBox(width: 4),
                      Text(U.duration(_remaining),
                          style: Txt.num(context, 12.5,
                              color: _remaining < 300 ? C.red : pal.text)),
                    ],
                  ),
                ),
              const SizedBox(width: 8),
              if (isExam)
                Tooltip(
                  message: '标记疑题',
                  child: Pressable(
                    onTap: () {
                      setState(() {
                        if (!_flagged.add(_q.id)) _flagged.remove(_q.id);
                      });
                    },
                    child: Container(
                      width: 38,
                      height: 38,
                      margin: const EdgeInsets.only(right: 8),
                      decoration: BoxDecoration(
                        color: _flagged.contains(_q.id)
                            ? C.red.withOpacity(.12)
                            : pal.tint,
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: AppIcon(
                          AppIconKind.flag,
                          size: 17,
                          color: _flagged.contains(_q.id) ? C.red : pal.text,
                        ),
                      ),
                    ),
                  ),
                ),
              Tooltip(
                message: '答题卡',
                child: Pressable(
                  onTap: () => _answerCard(context, store, answered),
                  child: Container(
                    width: 38,
                    height: 38,
                    decoration:
                        BoxDecoration(color: pal.tint, shape: BoxShape.circle),
                    child: Center(
                        child: AppIcon(AppIconKind.book,
                            size: 18, color: pal.text)),
                  ),
                ),
              ),
            ],
          ),
        ),
        ClipRRect(
          child: LinearProgressIndicator(
            value: (_index + 1) / _qs.length,
            minHeight: 3,
            backgroundColor: pal.line,
            valueColor: const AlwaysStoppedAnimation<Color>(C.amber),
          ),
        ),
      ],
    );
  }

  Widget _qHead(BuildContext context, AppStore store) {
    final q = _q;
    final favorite = store.isFavorite(q.id);
    final qp = store.data.questionProgress[q.id];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            TagChip(q.typeLabel, tone: ChipTone.amber),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                q.knowledgePoint.isNotEmpty
                    ? q.knowledgePoint
                    : (q.tags.isNotEmpty ? q.tags.first : '综合知识'),
                style: Txt.micro(context),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Text('难度 ${q.difficulty}', style: Txt.micro(context)),
            const SizedBox(width: 7),
            GestureDetector(
              onTap: () {
                store.toggleFavorite(q.id);
                setState(() {});
              },
              behavior: HitTestBehavior.opaque,
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: AppIcon(
                  AppIconKind.star,
                  size: 18,
                  color: favorite ? C.amber : Pal.of(context).muted,
                  stroke: favorite ? 2.2 : 1.8,
                ),
              ),
            ),
          ],
        ),
        if (!isExam && qp != null && qp.attempts > 0) ...[
          const SizedBox(height: 5),
          Text(
            '本题已作答 ${qp.attempts} 次 · 历史正确率 ${store.questionAccuracy(q.id)}%',
            style: Txt.micro(context),
          ),
        ],
      ],
    );
  }

  Widget _option(BuildContext context, int i) {
    final pal = Pal.of(context);
    final q = _q;
    final sel = _selected.contains(i);
    final judged = _judgedNow;
    final isAnswer = q.answer.contains(i);
    Color bg = pal.surface;
    Color border = pal.line;
    Color letterBg = pal.tint;
    Color letterFg = pal.sub;

    if (judged) {
      if (isAnswer) {
        bg = C.mint.withOpacity(.12);
        border = C.mint.withOpacity(.55);
        letterBg = C.mint;
        letterFg = C.ink;
      } else if (sel) {
        bg = C.red.withOpacity(.08);
        border = C.red.withOpacity(.45);
        letterBg = C.red;
        letterFg = Colors.white;
      }
    } else if (sel) {
      bg = C.amber.withOpacity(.10);
      border = C.amber;
      letterBg = C.amber;
      letterFg = C.ink;
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: GestureDetector(
        onTap: () => _pick(i),
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.fromLTRB(12, 13, 14, 13),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(R.list),
            border: Border.all(color: border, width: 1),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: letterBg,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: pal.line),
                ),
                child: Center(
                  child: Text(String.fromCharCode(65 + i),
                      style: TextStyle(
                          fontSize: 11,
                          height: 1,
                          fontWeight: FontWeight.w700,
                          color: letterFg)),
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Text(q.options[i],
                    style: Txt.body(context)
                        .copyWith(fontSize: 13.5, height: 1.55)),
              ),
              if (judged && isAnswer)
                const AppIcon(AppIconKind.check, size: 16, color: C.mintDeep),
            ],
          ),
        ),
      ),
    );
  }

  Widget _explain(BuildContext context) {
    final q = _q;
    final ok = _isCorrect(q, _selected);
    final pal = Pal.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: BezelCard(
        innerPadding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                TagChip(ok ? '回答正确' : '回答错误',
                    tone: ok ? ChipTone.mint : ChipTone.red),
                const SizedBox(width: 8),
                Text(
                    '正确答案：${q.answer.map((i) => String.fromCharCode(65 + i)).join(' ')}',
                    style: Txt.micro(context).copyWith(
                        color: pal.text, fontWeight: FontWeight.w700)),
              ],
            ),
            const SizedBox(height: 9),
            Text('解析', style: Txt.micro(context)),
            const SizedBox(height: 3),
            Text(q.explain, style: Txt.body(context)),
            const SizedBox(height: 10),
            Container(height: 1, color: pal.line),
            const SizedBox(height: 9),
            Text('知识点', style: Txt.micro(context)),
            const SizedBox(height: 3),
            Text(
              q.knowledgePoint.isNotEmpty
                  ? q.knowledgePoint
                  : q.tags.join(' · '),
              style: Txt.small(context).copyWith(
                color: pal.text,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 9),
            Text('法规依据', style: Txt.micro(context)),
            const SizedBox(height: 3),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const AppIcon(AppIconKind.book, size: 13, color: C.muted),
                const SizedBox(width: 5),
                Expanded(child: Text(q.citation, style: Txt.micro(context))),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _bottomBar(BuildContext context, AppStore store, Pal pal) {
    return Container(
      decoration: BoxDecoration(
        color: pal.surface,
        border: Border(top: BorderSide(color: pal.line)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 10),
          child: Row(
            children: [
              if (!isExam)
                _iconButton(
                  context,
                  store.isFavorite(_q.id) ? AppIconKind.star : AppIconKind.star,
                  store.isFavorite(_q.id) ? C.amber : pal.muted,
                  () {
                    store.toggleFavorite(_q.id);
                    setState(() {});
                  },
                ),
              if (!isExam) const SizedBox(width: 8),
              Expanded(
                child: PillButton(
                  '上一题',
                  tone: PillTone.ghost,
                  height: 44,
                  expand: true,
                  onTap: _index > 0 ? _prev : null,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 2,
                child: isExam
                    ? PillButton('交卷',
                        icon: AppIconKind.flag,
                        height: 44,
                        expand: true,
                        onTap: () => _confirmSubmit(context))
                    : PillButton(
                        _index >= _qs.length - 1 ? '完成练习' : '下一题',
                        icon: AppIconKind.arrowRight,
                        height: 44,
                        expand: true,
                        onTap: _next,
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _iconButton(
      BuildContext context, AppIconKind icon, Color color, VoidCallback tap) {
    return Pressable(
      onTap: tap,
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
            color: Pal.of(context).tint,
            borderRadius: BorderRadius.circular(14)),
        child: Center(child: AppIcon(icon, size: 20, color: color)),
      ),
    );
  }

  void _confirmSubmit(BuildContext context) {
    final unanswered =
        _qs.where((q) => (_answers[q.id] ?? const []).isEmpty).length;
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Pal.of(ctx).surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: Text('确认交卷？', style: Txt.h3(ctx)),
        content: Text(
            unanswered > 0
                ? '还有 $unanswered 题未作答，未答题目按错误计分。'
                : '全部题目已作答，交卷后生成成绩报告。',
            style: Txt.small(ctx)),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('再检查一下', style: TextStyle(color: C.graphite))),
          TextButton(
              onPressed: () {
                Navigator.pop(ctx);
                _submit();
              },
              child: const Text('交卷',
                  style: TextStyle(
                      color: C.amberDeep, fontWeight: FontWeight.w700))),
        ],
      ),
    );
  }

  void _answerCard(BuildContext context, AppStore store, int answered) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      constraints: const BoxConstraints(maxWidth: AppBreakpoints.sheet),
      builder: (ctx) {
        final p = Pal.of(ctx);
        return Container(
          constraints:
              BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * .78),
          decoration: BoxDecoration(
            color: p.bg,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 8),
              Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                      color: p.line, borderRadius: BorderRadius.circular(2))),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
                child: Row(
                  children: [
                    Text('答题卡', style: Txt.h3(ctx)),
                    const SizedBox(width: 10),
                    Text('已答 $answered / ${_qs.length}', style: Txt.micro(ctx)),
                    if (isExam) ...[
                      const SizedBox(width: 8),
                      Text(
                        '已标记 ${_flagged.length} 题',
                        style: Txt.micro(ctx).copyWith(color: C.red),
                      ),
                    ],
                    const Spacer(),
                    GestureDetector(
                      onTap: () => Navigator.pop(ctx),
                      child: const AppIcon(AppIconKind.close,
                          size: 20, color: C.muted),
                    ),
                  ],
                ),
              ),
              Flexible(
                child: GridView.builder(
                  padding: const EdgeInsets.fromLTRB(20, 6, 20, 10),
                  shrinkWrap: true,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 8,
                    mainAxisSpacing: 8,
                    crossAxisSpacing: 8,
                  ),
                  itemCount: _qs.length,
                  itemBuilder: (_, i) {
                    final q = _qs[i];
                    final done = (_answers[q.id] ?? const []).isNotEmpty;
                    final cur = i == _index;
                    Color bg = p.surface;
                    Color fg = p.sub;
                    if (done) {
                      bg = C.ink;
                      fg = Colors.white;
                    }
                    if (isExam && _flagged.contains(q.id)) {
                      bg = C.red.withOpacity(.12);
                      fg = C.red;
                    }
                    if (cur) {
                      bg = C.amber;
                      fg = C.ink;
                    }
                    return GestureDetector(
                      onTap: () {
                        Navigator.pop(ctx);
                        setState(() => _index = i);
                      },
                      child: Container(
                        decoration: BoxDecoration(
                            color: bg,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: p.line)),
                        child: Center(
                          child: Text('${i + 1}',
                              style: Txt.num(context, 11,
                                  color: fg, w: FontWeight.w700)),
                        ),
                      ),
                    );
                  },
                ),
              ),
              if (isExam)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 2, 20, 8),
                  child: Wrap(
                    spacing: 14,
                    runSpacing: 6,
                    children: [
                      _answerLegend(p, '已答', C.ink),
                      _answerLegend(p, '当前', C.amber),
                      _answerLegend(p, '疑题', C.red),
                      _answerLegend(p, '未答', p.surface),
                    ],
                  ),
                ),
              if (isExam)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 6, 20, 10),
                  child: PillButton(
                    '交卷',
                    expand: true,
                    icon: AppIconKind.flag,
                    onTap: () {
                      Navigator.pop(ctx);
                      _confirmSubmit(context);
                    },
                  ),
                ),
              SizedBox(height: MediaQuery.of(ctx).padding.bottom),
            ],
          ),
        );
      },
    );
  }

  Widget _answerLegend(Pal pal, String label, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
            border: Border.all(color: pal.line),
          ),
        ),
        const SizedBox(width: 5),
        Text(label, style: Txt.micro(context)),
      ],
    );
  }
}
