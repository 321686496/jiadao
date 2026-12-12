import 'package:flutter/material.dart';

import '../../core/models.dart';
import '../../core/store.dart';
import '../../core/theme.dart';
import '../../core/theory_query.dart';
import '../../widgets/primitives.dart';
import '../../widgets/shell.dart';

class QuestionBrowserPage extends StatefulWidget {
  final int subject;
  final String? initialChapterId;
  final String? initialType;
  final QuestionStatus initialStatus;

  const QuestionBrowserPage({
    super.key,
    required this.subject,
    this.initialChapterId,
    this.initialType,
    this.initialStatus = QuestionStatus.all,
  });

  @override
  State<QuestionBrowserPage> createState() => _QuestionBrowserPageState();
}

class _QuestionBrowserPageState extends State<QuestionBrowserPage> {
  final TextEditingController _search = TextEditingController();
  late String _type;
  late QuestionStatus _status;

  @override
  void initState() {
    super.initState();
    _type = widget.initialType ?? '';
    _status = widget.initialStatus;
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final bank = store.repo.bank(widget.subject);
    final progress = store.data.progressOf(widget.subject);
    final index = QuestionIndex.of(bank);
    final list = index.filter(
      QuestionFilter(
        subject: widget.subject,
        chapterId: widget.initialChapterId ?? '',
        type: _type,
        status: _status,
        keyword: _search.text,
        done: progress.done,
        wrong: store.data.wrong.keys.toSet(),
        favorites: store.data.favorites,
      ),
    );

    return Scaffold(
      body: Column(
        children: [
          SafeArea(
            bottom: false,
            child: AppBarRow(
              title: '题目浏览',
              subtitle: '${bank.title} · ${bank.all.length} 题',
            ),
          ),
          Expanded(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 620),
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
                      child: BezelCard(
                        innerPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 3,
                        ),
                        child: Row(
                          children: [
                            const AppIcon(
                              AppIconKind.search,
                              size: 18,
                              color: C.muted,
                            ),
                            const SizedBox(width: 9),
                            Expanded(
                              child: TextField(
                                controller: _search,
                                onChanged: (_) => setState(() {}),
                                style: Txt.body(context),
                                decoration: InputDecoration(
                                  hintText: '搜索题干、解析或知识点',
                                  hintStyle: Txt.small(context),
                                  border: InputBorder.none,
                                  isDense: true,
                                ),
                              ),
                            ),
                            if (_search.text.isNotEmpty)
                              GestureDetector(
                                onTap: () {
                                  _search.clear();
                                  setState(() {});
                                },
                                child: const Padding(
                                  padding: EdgeInsets.all(8),
                                  child: AppIcon(
                                    AppIconKind.close,
                                    size: 15,
                                    color: C.muted,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
                      child: Row(
                        children: [
                          _typeChip('', '全部'),
                          const SizedBox(width: 7),
                          _typeChip('single', '单选'),
                          const SizedBox(width: 7),
                          _typeChip('multiple', '多选'),
                          const SizedBox(width: 7),
                          _typeChip('judge', '判断'),
                          const SizedBox(width: 14),
                          _statusChip(QuestionStatus.undone, '未做'),
                          const SizedBox(width: 7),
                          _statusChip(QuestionStatus.wrong, '错题'),
                          const SizedBox(width: 7),
                          _statusChip(QuestionStatus.favorite, '收藏'),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(22, 0, 22, 8),
                      child: Row(
                        children: [
                          Text(
                            '搜索到 ${list.length} 题',
                            style: Txt.micro(context),
                          ),
                          const Spacer(),
                          Text(
                            '按题库顺序',
                            style: Txt.micro(context),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: list.isEmpty
                          ? const EmptyState(
                              icon: AppIconKind.search,
                              title: '没有找到题目',
                              desc: '换一个关键词，或清除题型与状态筛选',
                            )
                          : ListView.builder(
                              padding: const EdgeInsets.fromLTRB(20, 2, 20, 24),
                              physics: const BouncingScrollPhysics(),
                              itemCount: list.length,
                              itemBuilder: (context, i) {
                                return _questionRow(context, store, list[i]);
                              },
                            ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _typeChip(String value, String label) {
    final active = _type == value;
    final pal = Pal.of(context);
    return GestureDetector(
      onTap: () => setState(() => _type = value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        height: 30,
        padding: const EdgeInsets.symmetric(horizontal: 13),
        decoration: BoxDecoration(
          color: active ? pal.text : pal.tint,
          borderRadius: BorderRadius.circular(R.pill),
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              color: active ? pal.bg : pal.sub,
            ),
          ),
        ),
      ),
    );
  }

  Widget _statusChip(QuestionStatus status, String label) {
    final active = _status == status;
    final pal = Pal.of(context);
    return GestureDetector(
      onTap: () =>
          setState(() => _status = active ? QuestionStatus.all : status),
      child: Container(
        height: 30,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: active ? C.amber.withOpacity(.22) : pal.tint,
          borderRadius: BorderRadius.circular(R.pill),
          border: active
              ? Border.all(color: C.amber.withOpacity(.65))
              : Border.all(color: pal.line),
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

  Widget _questionRow(BuildContext context, AppStore store, Question q) {
    final qp = store.data.questionProgress[q.id];
    final done = qp != null && qp.attempts > 0;
    final accuracy = store.questionAccuracy(q.id);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: BezelCard(
        innerPadding: const EdgeInsets.all(13),
        onTap: () => _showDetail(q),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                TagChip(q.typeLabel, tone: ChipTone.amber),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    q.knowledgePoint,
                    style: Txt.micro(context),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (store.data.favorites.contains(q.id))
                  const AppIcon(
                    AppIconKind.star,
                    size: 14,
                    color: C.amberDeep,
                    stroke: 2.1,
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              q.stem,
              style: Txt.body(context).copyWith(
                fontSize: 13,
                height: 1.55,
                fontWeight: FontWeight.w500,
              ),
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Text(
                  done ? '已练 ${qp.attempts} 次 · 正确率 $accuracy%' : '未练习',
                  style: Txt.micro(context),
                ),
                const Spacer(),
                Text(
                  q.type == 'single'
                      ? '1 个正确选项'
                      : (q.isJudge ? '判断正误' : '${q.answer.length} 个正确选项'),
                  style: Txt.micro(context),
                ),
                const SizedBox(width: 3),
                const AppIcon(AppIconKind.right, size: 13, color: C.muted),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _showDetail(Question q) {
    final store = StoreScope.read(context);
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      constraints: const BoxConstraints(maxWidth: AppBreakpoints.sheet),
      builder: (ctx) {
        final pal = Pal.of(ctx);
        return Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(ctx).size.height * .84,
          ),
          decoration: BoxDecoration(
            color: pal.bg,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
          ),
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              20,
              12,
              20,
              24 + MediaQuery.of(ctx).padding.bottom,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: pal.line,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    TagChip(q.typeLabel, tone: ChipTone.amber),
                    const SizedBox(width: 7),
                    TagChip(q.knowledgePoint),
                    const Spacer(),
                    Text('难度 ${q.difficulty}', style: Txt.micro(ctx)),
                  ],
                ),
                const SizedBox(height: 13),
                Text(
                  q.stem,
                  style: Txt.body(ctx).copyWith(
                    fontSize: 15,
                    height: 1.7,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 13),
                ...List.generate(q.options.length, (i) {
                  final correct = q.answer.contains(i);
                  return Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 11,
                    ),
                    decoration: BoxDecoration(
                      color: correct ? C.mint.withOpacity(.12) : pal.surface,
                      borderRadius: BorderRadius.circular(R.list),
                      border: Border.all(
                        color: correct ? C.mint.withOpacity(.5) : pal.line,
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${String.fromCharCode(65 + i)}. ',
                          style: Txt.title(ctx).copyWith(
                            fontSize: 12.5,
                            color: correct ? C.mintDeep : pal.sub,
                          ),
                        ),
                        Expanded(
                          child: Text(
                            q.options[i],
                            style: Txt.body(ctx).copyWith(fontSize: 12.5),
                          ),
                        ),
                        if (correct)
                          const AppIcon(
                            AppIconKind.check,
                            size: 15,
                            color: C.mintDeep,
                          ),
                      ],
                    ),
                  );
                }),
                const SizedBox(height: 4),
                _detailBlock(
                  ctx,
                  title: '解析',
                  body: q.explain,
                  icon: AppIconKind.info,
                ),
                const SizedBox(height: 8),
                _detailBlock(
                  ctx,
                  title: '法规依据',
                  body: q.citation,
                  icon: AppIconKind.book,
                ),
                const SizedBox(height: 16),
                PillButton(
                  store.data.favorites.contains(q.id) ? '取消收藏' : '收藏本题',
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
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _detailBlock(
    BuildContext context, {
    required String title,
    required String body,
    required AppIconKind icon,
  }) {
    final pal = Pal.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: pal.surface,
        borderRadius: BorderRadius.circular(R.list),
        border: Border.all(color: pal.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              AppIcon(icon, size: 13, color: pal.muted),
              const SizedBox(width: 5),
              Text(title, style: Txt.micro(context)),
            ],
          ),
          const SizedBox(height: 6),
          Text(body, style: Txt.small(context).copyWith(height: 1.65)),
        ],
      ),
    );
  }
}
