import 'package:flutter/material.dart';
import '../../core/achievements.dart';
import '../../core/theme.dart';
import '../../widgets/primitives.dart';
import '../../widgets/shell.dart';

class AchievementsPage extends StatelessWidget {
  const AchievementsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final pal = Pal.of(context);
    final unlocked = Achievements.all.where((a) => store.isUnlocked(a.id)).length;

    return Scaffold(
      body: Column(
        children: [
          SafeArea(
            bottom: false,
            child: AppBarRow(title: '成就', subtitle: '$unlocked / ${Achievements.all.length} 已点亮'),
          ),
          Expanded(
            child: PageScroll(
              safeTop: false,
              children: [
                InkCard(
                  padding: const EdgeInsets.all(20),
                  child: Row(
                    children: [
                      const AppIcon(AppIconKind.trophy, size: 38, color: C.amber),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('$unlocked', style: Txt.num(context, 34, color: Colors.white)),
                            Text('枚徽章已点亮',
                                style: TextStyle(fontSize: 10.5, color: Colors.white.withOpacity(.55))),
                          ],
                        ),
                      ),
                      SizedBox(
                        width: 96,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: unlocked / Achievements.all.length,
                            minHeight: 5,
                            backgroundColor: Colors.white.withOpacity(.12),
                            valueColor: const AlwaysStoppedAnimation<Color>(C.amber),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SectionHeader('全部徽章'),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  padding: EdgeInsets.zero,
                  itemCount: Achievements.all.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 9,
                    crossAxisSpacing: 9,
                    mainAxisExtent: 132,
                  ),
                  itemBuilder: (_, i) {
                    final a = Achievements.all[i];
                    final has = store.isUnlocked(a.id);
                    return Container(
                      padding: const EdgeInsets.all(13),
                      decoration: BoxDecoration(
                        color: has ? pal.surface : pal.tint,
                        borderRadius: BorderRadius.circular(R.card),
                        border: Border.all(color: has ? C.amber.withOpacity(.35) : pal.line),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              color: has ? C.amber.withOpacity(.2) : pal.bg,
                              shape: BoxShape.circle,
                            ),
                            child: Center(
                              child: AppIcon(a.icon, size: 19, color: has ? C.amberDeep : pal.muted),
                            ),
                          ),
                          const Spacer(),
                          Text(a.name,
                              style: Txt.title(context).copyWith(
                                fontSize: 12.5,
                                color: has ? pal.text : pal.muted,
                              )),
                          const SizedBox(height: 2),
                          Text(a.desc, style: Txt.micro(context), maxLines: 2, overflow: TextOverflow.ellipsis),
                        ],
                      ),
                    );
                  },
                ),
                const SizedBox(height: 10),
                Center(
                  child: Text('继续练习，徽章会自动点亮', style: Txt.micro(context).copyWith(color: pal.muted)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
