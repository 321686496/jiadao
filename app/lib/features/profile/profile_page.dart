import 'package:flutter/material.dart';
import '../../core/achievements.dart';
import '../../core/store.dart';
import '../../core/theme.dart';
import '../../core/utils.dart';
import '../../widgets/brand.dart';
import '../../widgets/primitives.dart';
import '../../widgets/shell.dart';
import '../../app.dart';
import '../theory/question_list_page.dart';
import 'achievements_page.dart';
import 'exams_page.dart';
import 'settings_page.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final pal = Pal.of(context);
    final profile = store.data.profile;
    final days = U.daysUntil(profile.examDateMs);
    final unlocked =
        Achievements.all.where((a) => store.isUnlocked(a.id)).toList();

    return PageScroll(
      children: [
        const TabHeader(title: '我的', eyebrow: 'PROFILE · 学员档案'),
        const SizedBox(height: 10),
        InkCard(
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const BrandMark(size: 46),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(profile.nickname,
                            style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: Colors.white)),
                        const SizedBox(height: 2),
                        Text(
                          '${profile.city.isEmpty ? "未填写城市" : profile.city} · 目标科目${_cn(profile.targetSubject)}',
                          style: TextStyle(
                              fontSize: 10.5,
                              color: Colors.white.withOpacity(.55)),
                        ),
                      ],
                    ),
                  ),
                  Pressable(
                    onTap: () => _edit(context, store),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 7),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(.1),
                        borderRadius: BorderRadius.circular(R.pill),
                      ),
                      child: const Text('编辑',
                          style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w600,
                              color: Colors.white)),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Container(height: 1, color: Colors.white.withOpacity(.09)),
              const SizedBox(height: 12),
              Row(
                children: [
                  _stat(context, '${store.totalAttempts}', '累计做题'),
                  _stat(context, '${store.accuracy}%', '正确率'),
                  _stat(context, '${store.data.streak.days}', '连续天数'),
                  _stat(context, '${store.examPassCount()}', '模考通过'),
                ],
              ),
              if (profile.examDateMs != null) ...[
                const SizedBox(height: 14),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                  decoration: BoxDecoration(
                    color: C.amber.withOpacity(.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      const AppIcon(AppIconKind.clock,
                          size: 14, color: C.amber),
                      const SizedBox(width: 6),
                      Text(
                        days >= 0
                            ? '距科目${_cn(profile.targetSubject)}考试还有 $days 天'
                            : '考试日期已过，记得更新档案',
                        style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: C.amberSoft),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
        const SectionHeader('科目进度'),
        BezelCard(
          innerPadding: const EdgeInsets.fromLTRB(15, 8, 15, 8),
          child: Column(
            children: [1, 2, 3, 4].map((s) {
              final sceneIds = s == 2
                  ? const ['garage', 'side', 'slope', 'rightangle', 'curve']
                  : s == 3
                      ? const ['start', 'crossroad', 'parking']
                      : const <String>[];
              final ratio = (s == 1 || s == 4)
                  ? store.subjectRatio(s)
                  : (sceneIds.isEmpty
                      ? 0.0
                      : store.data.simPassed.where(sceneIds.contains).length /
                          sceneIds.length);
              final label = s == 1 || s == 4
                  ? '${store.doneCount(s)} / ${store.repo.bank(s).all.length} 题'
                  : s == 2
                      ? '${store.repo.practical.km2.length} 个项目'
                      : '${store.repo.practical.km3.length} 个项目';
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  children: [
                    SizedBox(
                      width: 46,
                      child: Text('科目${_cn(s)}',
                          style: Txt.title(context).copyWith(fontSize: 12)),
                    ),
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(3),
                        child: LinearProgressIndicator(
                          value: ratio,
                          minHeight: 4,
                          backgroundColor: pal.line,
                          valueColor: AlwaysStoppedAnimation<Color>(
                              s == 2 || s == 3 ? C.mint : C.amber),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    SizedBox(
                      width: 74,
                      child: Text(label,
                          style: Txt.micro(context),
                          textAlign: TextAlign.right),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ),
        SectionHeader('学习档案',
            action: '查看全部',
            onAction: () => open(context, const AchievementsPage())),
        BezelCard(
          innerPadding: const EdgeInsets.all(12),
          child: Row(
            children: Achievements.all.take(4).map((a) {
              final has = store.isUnlocked(a.id);
              return Expanded(
                child: Column(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: has ? C.amber.withOpacity(.2) : pal.tint,
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: AppIcon(a.icon,
                            size: 18, color: has ? C.amberDeep : pal.muted),
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(a.name,
                        style: Txt.micro(context)
                            .copyWith(color: has ? pal.text : pal.muted),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis),
                  ],
                ),
              );
            }).toList(),
          ),
        ),
        const SectionHeader('我的工具'),
        _entry(context, AppIconKind.wrong, '错题本',
            '${store.data.wrong.length} 道待巩固', () {
          open(context, const QuestionListPage(wrong: true, title: '错题本'));
        }),
        _entry(context, AppIconKind.star, '收藏夹',
            '${store.data.favorites.length} 道收藏题', () {
          open(context, const QuestionListPage(wrong: false, title: '收藏夹'));
        }),
        _entry(context, AppIconKind.chart, '考试记录',
            '${store.data.exams.length} 次模考', () {
          open(context, const ExamsPage());
        }),
        _entry(context, AppIconKind.trophy, '成就徽章',
            '${unlocked.length} / ${Achievements.all.length} 已点亮', () {
          open(context, const AchievementsPage());
        }),
        _entry(context, AppIconKind.settings, '设置', '深色模式 · 字号 · 数据', () {
          open(context, const SettingsPage());
        }),
        const SizedBox(height: 14),
        Center(
          child: Text('驾道 v1.0 · 数据仅存储在本机',
              style: Txt.micro(context).copyWith(color: pal.muted)),
        ),
      ],
    );
  }

  String _cn(int s) => const {1: '一', 2: '二', 3: '三', 4: '四'}[s] ?? '一';

  Widget _stat(BuildContext context, String value, String label) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(value, style: Txt.num(context, 19, color: Colors.white)),
          const SizedBox(height: 2),
          Text(label,
              style:
                  TextStyle(fontSize: 9, color: Colors.white.withOpacity(.45))),
        ],
      ),
    );
  }

  Widget _entry(BuildContext context, AppIconKind icon, String title,
      String sub, VoidCallback tap) {
    final pal = Pal.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: BezelCard(
        innerPadding: const EdgeInsets.fromLTRB(13, 11, 13, 11),
        onTap: tap,
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                  color: pal.tint, borderRadius: BorderRadius.circular(10)),
              child: Center(child: AppIcon(icon, size: 17, color: pal.text)),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: Txt.title(context).copyWith(fontSize: 12.5)),
                  const SizedBox(height: 1),
                  Text(sub, style: Txt.micro(context)),
                ],
              ),
            ),
            const AppIcon(AppIconKind.right, size: 15, color: C.muted),
          ],
        ),
      ),
    );
  }

  void _edit(BuildContext context, AppStore store) {
    final nameCtrl = TextEditingController(text: store.data.profile.nickname);
    final cityCtrl = TextEditingController(text: store.data.profile.city);
    var subject = store.data.profile.targetSubject;
    var dateMs = store.data.profile.examDateMs;

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      constraints: const BoxConstraints(maxWidth: AppBreakpoints.sheet),
      builder: (ctx) {
        final pal = Pal.of(ctx);
        return StatefulBuilder(builder: (ctx, setSheet) {
          return Container(
            padding: EdgeInsets.only(
                bottom: MediaQuery.of(ctx).viewInsets.bottom +
                    MediaQuery.of(ctx).padding.bottom),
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
                  Text('学员档案', style: Txt.h3(ctx)),
                  const SizedBox(height: 14),
                  _field(ctx, '昵称', nameCtrl),
                  const SizedBox(height: 10),
                  _field(ctx, '城市', cityCtrl),
                  const SizedBox(height: 16),
                  Text('当前目标科目', style: Txt.micro(ctx)),
                  const SizedBox(height: 8),
                  Row(
                    children: [1, 2, 3, 4].map((s) {
                      final active = subject == s;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: GestureDetector(
                          onTap: () => setSheet(() => subject = s),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 8),
                            decoration: BoxDecoration(
                              color: active ? C.amber : pal.tint,
                              borderRadius: BorderRadius.circular(R.pill),
                            ),
                            child: Text('科目${_cn(s)}',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: active ? C.ink : pal.sub,
                                )),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          dateMs == null
                              ? '未设置考试日期'
                              : '考试日期 ${U.dateLabel(dateMs!)}',
                          style: Txt.small(ctx),
                        ),
                      ),
                      TextButton(
                        onPressed: () async {
                          final picked = await showDatePicker(
                            context: ctx,
                            initialDate: dateMs == null
                                ? DateTime.now().add(const Duration(days: 20))
                                : DateTime.fromMillisecondsSinceEpoch(dateMs!),
                            firstDate: DateTime.now()
                                .subtract(const Duration(days: 30)),
                            lastDate:
                                DateTime.now().add(const Duration(days: 365)),
                          );
                          if (picked != null) {
                            setSheet(
                              () => dateMs = picked.millisecondsSinceEpoch,
                            );
                          }
                        },
                        child: const Text('选择日期',
                            style:
                                TextStyle(color: C.amberDeep, fontSize: 11.5)),
                      ),
                      if (dateMs != null)
                        TextButton(
                          onPressed: () => setSheet(() => dateMs = null),
                          child: const Text('清除',
                              style: TextStyle(color: C.red, fontSize: 11.5)),
                        ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  PillButton('保存', expand: true, onTap: () {
                    store.updateProfile(
                      nickname: nameCtrl.text,
                      city: cityCtrl.text,
                      targetSubject: subject,
                      examDateMs: dateMs,
                      clearExamDate: dateMs == null,
                    );
                    Navigator.pop(ctx);
                  }),
                ],
              ),
            ),
          );
        });
      },
    );
  }

  Widget _field(BuildContext context, String hint, TextEditingController ctrl) {
    final pal = Pal.of(context);
    return TextField(
      controller: ctrl,
      style: Txt.body(context)
          .copyWith(fontSize: 13.5, fontWeight: FontWeight.w600),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: Txt.small(context).copyWith(color: pal.muted),
        filled: true,
        fillColor: pal.surface,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(R.list),
            borderSide: BorderSide(color: pal.line)),
        enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(R.list),
            borderSide: BorderSide(color: pal.line)),
        focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(R.list),
            borderSide: const BorderSide(color: C.amber)),
      ),
    );
  }
}
