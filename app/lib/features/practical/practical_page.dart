import 'package:flutter/material.dart';
import '../../core/models.dart';
import '../../core/store.dart';
import '../../core/theme.dart';
import '../../widgets/primitives.dart';
import '../../widgets/shell.dart';
import '../../app.dart';
import 'item_detail_page.dart';
import 'lights_page.dart';
import '../simulate/sim_select_page.dart';

class PracticalSubjectPage extends StatelessWidget {
  final int subject;
  const PracticalSubjectPage({super.key, required this.subject});

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final pal = Pal.of(context);
    final items = store.repo.practical.of(subject);
    final name = subject == 2 ? '科目二' : '科目三';
    final phases = <String>[];
    for (final i in items) {
      if (i.phase.isNotEmpty && !phases.contains(i.phase)) phases.add(i.phase);
    }

    return Scaffold(
      body: Column(
        children: [
          SafeArea(
            bottom: false,
            child: AppBarRow(
              title: name,
              subtitle: subject == 2 ? '场地驾驶 · ${items.length} 个项目' : '道路驾驶 · ${items.length} 个项目',
            ),
          ),
          Expanded(
            child: PageScroll(
              safeTop: false,
              children: [
                InkCard(
                  padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          TagChip(subject == 2 ? '场地实操' : '道路实操', tone: ChipTone.dark),
                          const Spacer(),
                          Text('满分 100 · 80 分合格', style: TextStyle(fontSize: 10, color: Colors.white.withOpacity(.5))),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        subject == 2 ? '先记点位，再练节奏' : '把流程做成肌肉记忆',
                        style: Txt.h2(context).copyWith(color: Colors.white, fontSize: 21),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        subject == 2
                            ? '每个项目都有分步操作、扣分项与教练口诀，配合第一视角 3D 反复预演。'
                            : '上车准备到靠边停车，${items.length} 项流程逐条过一遍；灯光模拟单独练。',
                        style: TextStyle(fontSize: 11.5, height: 1.65, color: Colors.white.withOpacity(.6)),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          PillButton('3D 模拟', icon: AppIconKind.wheel, height: 40, onTap: () {
                            open(context, SimSelectPage(initialSubject: subject));
                          }),
                          const SizedBox(width: 9),
                          if (subject == 3)
                            PillButton('灯光模拟', icon: AppIconKind.light, tone: PillTone.ghost, height: 40, onTap: () {
                              open(context, const LightsPage());
                            }),
                        ],
                      ),
                    ],
                  ),
                ),
                if (subject == 3 && store.repo.practical.lights.isNotEmpty) ...[
                  const SectionHeader('专项训练'),
                  BezelCard(
                    innerPadding: const EdgeInsets.all(14),
                    onTap: () => open(context, const LightsPage()),
                    child: Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(color: C.amber.withOpacity(.18), borderRadius: BorderRadius.circular(12)),
                          child: const Center(child: AppIcon(AppIconKind.light, size: 20, color: C.amberDeep)),
                        ),
                        const SizedBox(width: 11),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('夜间灯光模拟考试', style: Txt.title(context).copyWith(fontSize: 13)),
                              const SizedBox(height: 2),
                              Text('${store.repo.practical.lights.length} 道场景指令 · 即时判定',
                                  style: Txt.micro(context)),
                            ],
                          ),
                        ),
                        Text('最佳 ${store.data.lightsBest}/10', style: Txt.micro(context)),
                        const SizedBox(width: 4),
                        const AppIcon(AppIconKind.right, size: 15, color: C.muted),
                      ],
                    ),
                  ),
                ],
                if (phases.isEmpty)
                  ..._itemList(context, store, items)
                else
                  ...phases.expand((p) => [
                        SectionHeader(p),
                        ..._itemList(context, store, items.where((i) => i.phase == p).toList()),
                      ]),
                const SizedBox(height: 6),
                Center(
                  child: Text('扣分标准以当地考场公示为准，本内容用于学习参考',
                      style: Txt.micro(context).copyWith(color: pal.muted)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _itemList(BuildContext context, AppStore store, List<PracticalItem> items) {
    final pal = Pal.of(context);
    final all = store.repo.practical.of(subject);
    return items.map((item) {
      final index = all.indexWhere((e) => e.id == item.id);
      return Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: BezelCard(
          innerPadding: const EdgeInsets.fromLTRB(13, 12, 13, 12),
          onTap: () => open(context, ItemDetailPage(itemId: item.id)),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(color: pal.tint, borderRadius: BorderRadius.circular(11)),
                child: Center(
                  child: Text('${index + 1}', style: Txt.num(context, 14, color: pal.sub)),
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(item.name, style: Txt.title(context).copyWith(fontSize: 13)),
                    const SizedBox(height: 2),
                    Text(item.subtitle, style: Txt.micro(context), maxLines: 1, overflow: TextOverflow.ellipsis),
                  ],
                ),
              ),
              if (item.simSceneId.isNotEmpty)
                Container(
                  width: 24,
                  height: 24,
                  margin: const EdgeInsets.only(right: 6),
                  decoration: BoxDecoration(color: C.mint.withOpacity(.14), shape: BoxShape.circle),
                  child: const Center(child: AppIcon(AppIconKind.play, size: 11, color: C.mintDeep)),
                ),
              const AppIcon(AppIconKind.right, size: 15, color: C.muted),
            ],
          ),
        ),
      );
    }).toList();
  }
}
