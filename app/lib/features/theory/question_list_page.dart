import 'package:flutter/material.dart';
import '../../core/models.dart';
import '../../core/store.dart';
import '../../core/theme.dart';
import '../../widgets/primitives.dart';
import '../../widgets/shell.dart';
import '../../app.dart';
import 'quiz_page.dart';

class QuestionListPage extends StatefulWidget {
  final bool wrong;
  final int? subject;
  final String title;
  const QuestionListPage(
      {super.key, this.wrong = true, this.subject, required this.title});

  @override
  State<QuestionListPage> createState() => _QuestionListPageState();
}

class _QuestionListPageState extends State<QuestionListPage> {
  int? _subject;
  String _type = '';

  @override
  void initState() {
    super.initState();
    _subject = widget.subject;
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final all =
        widget.wrong ? store.wrongQuestions() : store.favoriteQuestions();
    var list = _subject == null
        ? List<Question>.from(all)
        : all.where((q) => _bankOf(store, q.id) == _subject).toList();
    if (_type.isNotEmpty) {
      list = list.where((q) => q.type == _type).toList();
    }
    if (widget.wrong) {
      list.sort(
        (a, b) => (store.data.wrong[b.id]?.count ?? 0).compareTo(
          store.data.wrong[a.id]?.count ?? 0,
        ),
      );
    }

    return Scaffold(
      body: Column(
        children: [
          SafeArea(
            bottom: false,
            child: AppBarRow(
              title: widget.wrong ? '错题本' : '收藏夹',
              subtitle: widget.wrong ? '连对 2 次自动移出' : '${all.length} 道题已收藏',
              trailing: list.isEmpty
                  ? null
                  : Text('${list.length} 题', style: Txt.micro(context)),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 6, 20, 6),
            child: Row(
              children: [
                _typeFilter(context, '', '全部题型'),
                const SizedBox(width: 8),
                _typeFilter(context, 'single', '单选'),
                const SizedBox(width: 8),
                _typeFilter(context, 'multiple', '多选'),
                const SizedBox(width: 8),
                _typeFilter(context, 'judge', '判断'),
                const Spacer(),
                if (list.isNotEmpty && widget.wrong)
                  PillButton('重做', tone: PillTone.ghost, height: 34, onTap: () {
                    open(context,
                        QuizPage(subject: _subject ?? 1, mode: 'wrong'));
                  }),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 6),
            child: Row(
              children: [
                _filter(context, null, '全部科目'),
                const SizedBox(width: 8),
                _filter(context, 1, '科目一'),
                const SizedBox(width: 8),
                _filter(context, 4, '科目四'),
                const Spacer(),
                Text('${list.length} 题', style: Txt.micro(context)),
              ],
            ),
          ),
          Expanded(
            child: list.isEmpty
                ? EmptyState(
                    icon: widget.wrong ? AppIconKind.wrong : AppIconKind.star,
                    title: widget.wrong ? '错题本是空的' : '还没有收藏',
                    desc:
                        widget.wrong ? '答错的题会自动收进来，连对 2 次移出' : '答题时点右上角星标即可收藏',
                  )
                : Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 560),
                      child: ListView.builder(
                        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                        physics: const BouncingScrollPhysics(),
                        itemCount: list.length,
                        itemBuilder: (context, i) {
                          final q = list[i];
                          final rec = store.data.wrong[q.id];
                          final subj = _bankOf(store, q.id);
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: BezelCard(
                              innerPadding: const EdgeInsets.all(13),
                              onTap: () => _detail(context, q, rec),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      TagChip('科${subj == 4 ? "四" : "一"}',
                                          tone: ChipTone.amber),
                                      const SizedBox(width: 6),
                                      TagChip(q.isMultiple
                                          ? '多选'
                                          : (q.isJudge ? '判断' : '单选')),
                                      const SizedBox(width: 6),
                                      Flexible(
                                        child: Text(
                                          q.knowledgePoint,
                                          style: Txt.micro(context),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      const Spacer(),
                                      if (rec != null)
                                        Text('错 ${rec.count} 次',
                                            style: Txt.micro(context)),
                                      const SizedBox(width: 3),
                                      const AppIcon(AppIconKind.right,
                                          size: 13, color: C.muted),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Text(q.stem,
                                      style: Txt.body(context).copyWith(
                                          fontSize: 12.5, height: 1.6),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _filter(BuildContext context, int? value, String label) {
    final active = _subject == value;
    final pal = Pal.of(context);
    return GestureDetector(
      onTap: () => setState(() => _subject = value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        height: 30,
        padding: const EdgeInsets.symmetric(horizontal: 13),
        decoration: BoxDecoration(
          color: active ? pal.text : pal.tint,
          borderRadius: BorderRadius.circular(R.pill),
        ),
        child: Center(
          child: Text(label,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
                color: active ? pal.bg : pal.sub,
              )),
        ),
      ),
    );
  }

  Widget _typeFilter(BuildContext context, String value, String label) {
    final active = _type == value;
    final pal = Pal.of(context);
    return GestureDetector(
      onTap: () => setState(() => _type = value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        height: 30,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: active ? C.amber.withOpacity(.22) : pal.tint,
          borderRadius: BorderRadius.circular(R.pill),
          border: Border.all(
            color: active ? C.amber.withOpacity(.7) : pal.line,
          ),
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              color: active ? pal.text : pal.sub,
            ),
          ),
        ),
      ),
    );
  }

  int _bankOf(AppStore store, String id) => id.startsWith('km4') ? 4 : 1;

  void _detail(BuildContext context, Question q, WrongRec? rec) {
    final store = StoreScope.read(context);
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      constraints: const BoxConstraints(maxWidth: AppBreakpoints.sheet),
      builder: (ctx) {
        final pal = Pal.of(ctx);
        return Container(
          constraints:
              BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * .8),
          padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).padding.bottom),
          decoration: BoxDecoration(
              color: pal.bg,
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(24))),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                      width: 36,
                      height: 4,
                      decoration: BoxDecoration(
                          color: pal.line,
                          borderRadius: BorderRadius.circular(2))),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    TagChip(q.isMultiple ? '多选题' : (q.isJudge ? '判断题' : '单选题'),
                        tone: ChipTone.amber),
                    const Spacer(),
                    if (rec != null)
                      Text('答错 ${rec.count} 次 · 连对 ${rec.streak}/2',
                          style: Txt.micro(ctx)),
                  ],
                ),
                const SizedBox(height: 12),
                Text(q.stem,
                    style: Txt.body(ctx).copyWith(
                        fontSize: 15,
                        height: 1.7,
                        fontWeight: FontWeight.w500)),
                const SizedBox(height: 12),
                ...List.generate(q.options.length, (i) {
                  final isAnswer = q.answer.contains(i);
                  return Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 11),
                    decoration: BoxDecoration(
                      color: isAnswer ? C.mint.withOpacity(.12) : pal.surface,
                      borderRadius: BorderRadius.circular(R.list),
                      border: Border.all(
                          color: isAnswer ? C.mint.withOpacity(.5) : pal.line),
                    ),
                    child: Row(
                      children: [
                        Text('${String.fromCharCode(65 + i)}. ',
                            style: Txt.title(ctx).copyWith(
                                fontSize: 12.5,
                                color: isAnswer ? C.mintDeep : pal.sub)),
                        Expanded(
                            child: Text(q.options[i],
                                style: Txt.body(ctx).copyWith(fontSize: 12.5))),
                        if (isAnswer)
                          const AppIcon(AppIconKind.check,
                              size: 15, color: C.mintDeep),
                      ],
                    ),
                  );
                }),
                const SizedBox(height: 6),
                Text('解析', style: Txt.micro(ctx)),
                const SizedBox(height: 4),
                Text(q.explain, style: Txt.body(ctx)),
                if (q.law.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(q.law,
                      style: Txt.micro(ctx).copyWith(color: C.graphite)),
                ],
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: PillButton(
                        store.isFavorite(q.id) ? '取消收藏' : '收藏',
                        tone: PillTone.ghost,
                        height: 44,
                        expand: true,
                        icon: AppIconKind.star,
                        onTap: () {
                          store.toggleFavorite(q.id);
                          Navigator.pop(ctx);
                          setState(() {});
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 2,
                      child: PillButton('开始重做',
                          icon: AppIconKind.play,
                          height: 44,
                          expand: true, onTap: () {
                        Navigator.pop(ctx);
                        open(
                            context,
                            QuizPage(
                                subject: _bankOf(store, q.id),
                                mode: widget.wrong ? 'wrong' : 'favorite'));
                      }),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
