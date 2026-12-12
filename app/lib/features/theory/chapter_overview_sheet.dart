import 'package:flutter/material.dart';

import '../../core/models.dart';
import '../../core/theme.dart';
import '../../widgets/primitives.dart';
import '../../widgets/shell.dart';

enum ChapterAction { start, wrong, random }

Future<ChapterAction?> showChapterOverview(
  BuildContext context, {
  required int subject,
  required Chapter chapter,
}) {
  return showModalBottomSheet<ChapterAction>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    constraints: const BoxConstraints(maxWidth: AppBreakpoints.sheet),
    builder: (_) => _ChapterOverviewSheet(subject: subject, chapter: chapter),
  );
}

class _ChapterOverviewSheet extends StatelessWidget {
  final int subject;
  final Chapter chapter;

  const _ChapterOverviewSheet({required this.subject, required this.chapter});

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final pal = Pal.of(context);
    final total = chapter.questions.length;
    final done = chapter.questions
        .where((q) => store.data.progressOf(subject).done.contains(q.id))
        .length;
    var attempts = 0;
    var correct = 0;
    final typeCounts = <String, int>{};
    for (final q in chapter.questions) {
      final progress = store.data.questionProgress[q.id];
      attempts += progress?.attempts ?? 0;
      correct += progress?.correct ?? 0;
      typeCounts[q.type] = (typeCounts[q.type] ?? 0) + 1;
    }
    final accuracy = attempts == 0 ? 0 : (correct * 100 / attempts).round();
    final ratio = total == 0 ? 0.0 : done / total;
    final knowledgePoints = chapter.knowledgePoints.isNotEmpty
        ? chapter.knowledgePoints
        : _fallbackKnowledge(chapter);

    return Container(
      key: const Key('adaptive-sheet'),
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * .82,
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
          22 + MediaQuery.of(context).padding.bottom,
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
            const SizedBox(height: 18),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '第 ${chapter.id.split('c').last} 章',
                        style: Txt.micro(context),
                      ),
                      const SizedBox(height: 4),
                      Text(chapter.title, style: Txt.h2(context)),
                    ],
                  ),
                ),
                ProgressRing(
                  value: ratio,
                  size: 62,
                  stroke: 5,
                  center: Text(
                    '${(ratio * 100).round()}%',
                    style: Txt.num(context, 14),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            BezelCard(
              innerPadding: const EdgeInsets.symmetric(
                horizontal: 8,
                vertical: 14,
              ),
              child: Row(
                children: [
                  Expanded(child: StatCell('$done/$total', '已练')),
                  _divider(pal),
                  Expanded(
                    child: StatCell(
                      '$accuracy%',
                      '正确率',
                      valueColor: accuracy >= 90 ? C.mintDeep : null,
                    ),
                  ),
                  _divider(pal),
                  Expanded(child: StatCell('${knowledgePoints.length}', '知识点')),
                ],
              ),
            ),
            const SectionHeader('题型构成',
                padding: EdgeInsets.fromLTRB(2, 16, 2, 8)),
            Wrap(
              spacing: 7,
              runSpacing: 7,
              children: [
                for (final type in ['single', 'multiple', 'judge'])
                  if ((typeCounts[type] ?? 0) > 0)
                    TagChip(
                      '${_typeLabel(type)} ${typeCounts[type]}',
                      tone: type == 'multiple'
                          ? ChipTone.amber
                          : ChipTone.neutral,
                    ),
              ],
            ),
            const SectionHeader('知识点',
                padding: EdgeInsets.fromLTRB(2, 16, 2, 8)),
            Wrap(
              spacing: 7,
              runSpacing: 7,
              children: [
                for (final point in knowledgePoints.take(12))
                  TagChip(point.title),
              ],
            ),
            const SizedBox(height: 18),
            PillButton(
              '开始本章',
              icon: AppIconKind.play,
              height: 46,
              expand: true,
              onTap: () => Navigator.pop(context, ChapterAction.start),
            ),
            const SizedBox(height: 9),
            Row(
              children: [
                Expanded(
                  child: PillButton(
                    '错题重做',
                    tone: PillTone.ghost,
                    height: 42,
                    expand: true,
                    icon: AppIconKind.wrong,
                    onTap: () => Navigator.pop(context, ChapterAction.wrong),
                  ),
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: PillButton(
                    '随机 10 题',
                    tone: PillTone.ghost,
                    height: 42,
                    expand: true,
                    icon: AppIconKind.refresh,
                    onTap: () => Navigator.pop(context, ChapterAction.random),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _divider(Pal pal) => Container(width: 1, height: 26, color: pal.line);

  List<KnowledgePoint> _fallbackKnowledge(Chapter chapter) {
    final points = <KnowledgePoint>[];
    final seen = <String>{};
    for (final q in chapter.questions) {
      final title = q.knowledgePoint.isNotEmpty
          ? q.knowledgePoint
          : (q.tags.isEmpty ? '综合知识' : q.tags.first);
      if (seen.add(title)) {
        points.add(
          KnowledgePoint(
            id: q.knowledgePointId.isNotEmpty ? q.knowledgePointId : title,
            title: title,
          ),
        );
      }
    }
    return points;
  }

  String _typeLabel(String type) {
    if (type == 'multiple') return '多选题';
    if (type == 'judge') return '判断题';
    return '单选题';
  }
}
