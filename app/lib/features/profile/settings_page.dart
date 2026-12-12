import 'package:flutter/material.dart';
import '../../core/store.dart';
import '../../core/theme.dart';
import '../../widgets/brand.dart';
import '../../widgets/primitives.dart';
import '../../widgets/shell.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final pal = Pal.of(context);
    final s = store.data.settings;

    return Scaffold(
      body: Column(
        children: [
          SafeArea(bottom: false, child: AppBarRow(title: '设置', subtitle: '显示 · 数据 · 关于')),
          Expanded(
            child: PageScroll(
              safeTop: false,
              children: [
                const SectionHeader('显示'),
                BezelCard(
                  innerPadding: const EdgeInsets.fromLTRB(15, 4, 15, 4),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          const AppIcon(AppIconKind.moon, size: 18, color: C.graphite),
                          const SizedBox(width: 11),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('深色模式', style: Txt.title(context).copyWith(fontSize: 12.5)),
                                Text('夜间刷题更省眼', style: Txt.micro(context)),
                              ],
                            ),
                          ),
                          Switch.adaptive(
                            value: s.dark,
                            activeColor: C.amber,
                            onChanged: (_) => store.toggleDark(),
                          ),
                        ],
                      ),
                      Divider(height: 1, color: pal.line),
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        child: Row(
                          children: [
                            const AppIcon(AppIconKind.book, size: 18, color: C.graphite),
                            const SizedBox(width: 11),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('字号', style: Txt.title(context).copyWith(fontSize: 12.5)),
                                  Text('影响全局正文与标题', style: Txt.micro(context)),
                                ],
                              ),
                            ),
                            Row(
                              children: [1.0, 1.12].map((v) {
                                final active = (s.fontScale - v).abs() < .01;
                                return GestureDetector(
                                  onTap: () => store.setFontScale(v),
                                  child: Container(
                                    margin: const EdgeInsets.only(left: 6),
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                                    decoration: BoxDecoration(
                                      color: active ? C.amber : pal.tint,
                                      borderRadius: BorderRadius.circular(R.pill),
                                    ),
                                    child: Text(v == 1.0 ? '标准' : '大',
                                        style: TextStyle(
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w600,
                                          color: active ? C.ink : pal.sub,
                                        )),
                                  ),
                                );
                              }).toList(),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SectionHeader('数据'),
                BezelCard(
                  innerPadding: const EdgeInsets.fromLTRB(15, 4, 15, 4),
                  child: Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: Row(
                          children: [
                            const AppIcon(AppIconKind.lock, size: 18, color: C.graphite),
                            const SizedBox(width: 11),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('本地存储', style: Txt.title(context).copyWith(fontSize: 12.5)),
                                  Text(
                                    store.storageOk ? '学习记录已保存在本机，不上传云端' : (store.storageError ?? '本机存储不可用'),
                                    style: Txt.micro(context).copyWith(color: store.storageOk ? null : C.red),
                                  ),
                                ],
                              ),
                            ),
                            TagChip(store.storageOk ? '正常' : '异常',
                                tone: store.storageOk ? ChipTone.mint : ChipTone.red),
                          ],
                        ),
                      ),
                      Divider(height: 1, color: pal.line),
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => _confirmClear(context, store),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          child: Row(
                            children: [
                              const AppIcon(AppIconKind.trash, size: 18, color: C.red),
                              const SizedBox(width: 11),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('清除学习数据', style: Txt.title(context).copyWith(fontSize: 12.5, color: C.red)),
                                    Text('进度、错题、收藏、记录与成就', style: Txt.micro(context)),
                                  ],
                                ),
                              ),
                              const AppIcon(AppIconKind.right, size: 15, color: C.muted),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SectionHeader('关于'),
                BezelCard(
                  innerPadding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      const BrandWordmark(markSize: 38, slogan: true),
                      const SizedBox(height: 14),
                      Text(
                        '驾道是一款完全离线的学车工具：题库、实操攻略、3D 预演与进阶路书全部内置。\n所有学习数据仅保存在本机，不收集任何个人信息。',
                        style: Txt.small(context).copyWith(height: 1.8),
                      ),
                      const SizedBox(height: 12),
                      Container(height: 1, color: pal.line),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Text('版本', style: Txt.micro(context)),
                          const Spacer(),
                          Text('v1.0.0 (1)', style: Txt.micro(context).copyWith(color: pal.text)),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Text('内容量', style: Txt.micro(context)),
                          const Spacer(),
                          Text(
                            '${store.repo.km1.all.length + store.repo.km4.all.length} 题 · '
                            '${store.repo.practical.km2.length + store.repo.practical.km3.length} 项 · '
                            '${store.repo.articles.length} 篇',
                            style: Txt.micro(context).copyWith(color: pal.text),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(13),
                  decoration: BoxDecoration(
                    color: pal.tint,
                    borderRadius: BorderRadius.circular(R.list),
                  ),
                  child: Text(
                    '免责声明：本应用内容用于学习参考，实际考试规则、扣分标准以当地车管所与考场公示为准。3D 模拟不能替代实车训练。',
                    style: Txt.micro(context).copyWith(height: 1.7, color: pal.muted),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _confirmClear(BuildContext context, AppStore store) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Pal.of(ctx).surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: Text('清除全部学习数据？', style: Txt.h3(ctx)),
        content: Text('进度、错题、收藏、考试记录与成就都会被清空，且无法恢复。', style: Txt.small(ctx)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('取消', style: TextStyle(color: C.graphite))),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              store.resetAll();
              toast(context, '学习数据已清除');
            },
            child: const Text('确认清除', style: TextStyle(color: C.red, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }
}
