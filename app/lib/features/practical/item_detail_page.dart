import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../widgets/primitives.dart';
import '../../widgets/shell.dart';
import '../../app.dart';
import '../simulate/sim_page.dart';

class ItemDetailPage extends StatelessWidget {
  final String itemId;
  const ItemDetailPage({super.key, required this.itemId});

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final pal = Pal.of(context);
    final item = store.repo.practicalById(itemId);
    if (item == null) {
      return Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              const AppBarRow(title: '项目详情'),
              const Expanded(child: EmptyState(title: '内容不存在', desc: '该实操项目暂未加载')),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      body: Column(
        children: [
          SafeArea(bottom: false, child: AppBarRow(title: item.name, subtitle: item.subtitle)),
          Expanded(
            child: PageScroll(
              safeTop: false,
              children: [
                Row(
                  children: [
                    TagChip(item.id.startsWith('km2') ? '科目二' : '科目三', tone: ChipTone.amber),
                    const SizedBox(width: 6),
                    if (item.duration.isNotEmpty) TagChip(item.duration),
                    const Spacer(),
                    Row(
                      children: List.generate(5, (i) {
                        return Container(
                          width: 6,
                          height: 6,
                          margin: const EdgeInsets.only(left: 3),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: i < item.difficulty ? C.amberDeep : pal.line,
                          ),
                        );
                      }),
                    ),
                    const SizedBox(width: 4),
                    Text('难度', style: Txt.micro(context)),
                  ],
                ),
                if (item.requirements.isNotEmpty) ...[
                  const SectionHeader('考试要求'),
                  BezelCard(
                    innerPadding: const EdgeInsets.fromLTRB(15, 8, 15, 8),
                    child: Column(
                      children: item.requirements.map((r) => Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 5,
                              height: 5,
                              margin: const EdgeInsets.only(top: 5, right: 8),
                              decoration: const BoxDecoration(color: C.amberDeep, shape: BoxShape.circle),
                            ),
                            Expanded(child: Text(r, style: Txt.body(context).copyWith(fontSize: 12.5))),
                          ],
                        ),
                      )).toList(),
                    ),
                  ),
                ],
                const SectionHeader('分步操作'),
                ...List.generate(item.steps.length, (i) {
                  final step = item.steps[i];
                  final last = i == item.steps.length - 1;
                  return IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Column(
                          children: [
                            Container(
                              width: 26,
                              height: 26,
                              decoration: BoxDecoration(
                                color: i == 0 ? C.amber : pal.tint,
                                borderRadius: BorderRadius.circular(9),
                              ),
                              child: Center(
                                child: Text('${i + 1}',
                                    style: Txt.num(context, 11,
                                        color: i == 0 ? C.ink : pal.sub, w: FontWeight.w700)),
                              ),
                            ),
                            if (!last)
                              Expanded(
                                child: Container(
                                  width: 1.5,
                                  margin: const EdgeInsets.symmetric(vertical: 3),
                                  color: pal.line,
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(width: 11),
                        Expanded(
                          child: Padding(
                            padding: EdgeInsets.only(bottom: last ? 4 : 16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(step.title, style: Txt.title(context).copyWith(fontSize: 12.5)),
                                const SizedBox(height: 3),
                                Text(step.detail, style: Txt.small(context).copyWith(height: 1.65)),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }),
                if (item.mnemonic.isNotEmpty) ...[
                  const SectionHeader('教练口诀'),
                  InkCard(
                    padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
                    child: Row(
                      children: [
                        const AppIcon(AppIconKind.light, size: 22, color: C.amber),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(item.mnemonic,
                              style: const TextStyle(
                                fontSize: 14,
                                height: 1.6,
                                fontWeight: FontWeight.w700,
                                letterSpacing: .3,
                                color: C.amberSoft,
                              )),
                        ),
                      ],
                    ),
                  ),
                ],
                if (item.deductions.isNotEmpty) ...[
                  const SectionHeader('扣分项'),
                  BezelCard(
                    innerPadding: const EdgeInsets.fromLTRB(14, 4, 14, 4),
                    child: Column(
                      children: item.deductions.map((d) {
                        final fatal = d.score >= 100;
                        return Container(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          decoration: BoxDecoration(
                            border: Border(bottom: BorderSide(color: pal.line)),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: 4,
                                height: 16,
                                margin: const EdgeInsets.only(top: 2, right: 9),
                                decoration: BoxDecoration(
                                  color: fatal ? C.red : C.amberDeep,
                                  borderRadius: BorderRadius.circular(2),
                                ),
                              ),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(d.item, style: Txt.title(context).copyWith(fontSize: 12.5)),
                                    if (d.note.isNotEmpty) ...[
                                      const SizedBox(height: 2),
                                      Text(d.note, style: Txt.micro(context).copyWith(height: 1.5)),
                                    ],
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              TagChip(fatal ? '不合格' : '-${d.score} 分', tone: fatal ? ChipTone.red : ChipTone.amber),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ],
                if (item.tips.isNotEmpty) ...[
                  const SectionHeader('教练提示'),
                  ...item.tips.map((t) => Padding(
                        padding: const EdgeInsets.only(bottom: 7),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Padding(
                              padding: EdgeInsets.only(top: 3),
                              child: AppIcon(AppIconKind.check, size: 13, color: C.mintDeep),
                            ),
                            const SizedBox(width: 7),
                            Expanded(child: Text(t, style: Txt.small(context).copyWith(height: 1.65))),
                          ],
                        ),
                      )),
                ],
                const SizedBox(height: 14),
                if (item.simSceneId.isNotEmpty)
                  PillButton(
                    '去 3D 模拟',
                    icon: AppIconKind.wheel,
                    expand: true,
                    onTap: () => open(context, SimPage(sceneId: item.simSceneId)),
                  ),
                const SizedBox(height: 10),
                Center(
                  child: Text('以当地考场实际标线为准', style: Txt.micro(context).copyWith(color: pal.muted)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
