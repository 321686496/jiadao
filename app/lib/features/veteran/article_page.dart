import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../widgets/primitives.dart';
import '../../widgets/shell.dart';

class ArticlePage extends StatefulWidget {
  final String articleId;
  const ArticlePage({super.key, required this.articleId});

  @override
  State<ArticlePage> createState() => _ArticlePageState();
}

class _ArticlePageState extends State<ArticlePage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final store = StoreScope.read(context);
      store.markArticleRead(widget.articleId);
    });
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final pal = Pal.of(context);
    final a = store.repo.articleById(widget.articleId);
    if (a == null) {
      return Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              const AppBarRow(title: '攻略'),
              const Expanded(child: EmptyState(icon: AppIconKind.road, title: '文章不存在')),
            ],
          ),
        ),
      );
    }
    final fav = store.isArticleFavorite(a.id);

    return Scaffold(
      body: Column(
        children: [
          SafeArea(
            bottom: false,
            child: AppBarRow(
              title: a.topic,
              subtitle: '${a.minutes} 分钟阅读 · ${a.level}',
              trailing: Pressable(
                onTap: () {
                  store.toggleArticleFavorite(a.id);
                  setState(() {});
                },
                child: Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(color: pal.tint, shape: BoxShape.circle),
                  child: Center(
                    child: AppIcon(AppIconKind.star, size: 19,
                        color: fav ? C.amber : pal.muted, stroke: fav ? 2.2 : 1.8),
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: PageScroll(
              safeTop: false,
              children: [
                Text(a.title, style: Txt.h1(context).copyWith(fontSize: 25, height: 1.35)),
                const SizedBox(height: 8),
                Text(a.summary, style: Txt.small(context).copyWith(height: 1.7)),
                const SizedBox(height: 16),
                if (a.points.isNotEmpty)
                  BezelCard(
                    innerPadding: const EdgeInsets.fromLTRB(15, 12, 15, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('要点', style: Txt.micro(context)),
                        const SizedBox(height: 8),
                        ...a.points.map((p) => Padding(
                              padding: const EdgeInsets.only(bottom: 7),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    width: 5,
                                    height: 5,
                                    margin: const EdgeInsets.only(top: 6, right: 8),
                                    decoration: const BoxDecoration(color: C.amberDeep, shape: BoxShape.circle),
                                  ),
                                  Expanded(
                                    child: Text(p, style: Txt.body(context).copyWith(fontSize: 12.5, height: 1.65)),
                                  ),
                                ],
                              ),
                            )),
                      ],
                    ),
                  ),
                const SizedBox(height: 6),
                ...a.sections.map((s) => Padding(
                      padding: const EdgeInsets.only(top: 14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(s.h, style: Txt.h3(context)),
                          const SizedBox(height: 6),
                          Text(s.p, style: Txt.body(context).copyWith(fontSize: 13, height: 1.85)),
                        ],
                      ),
                    )),
                if (a.mnemonic.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  InkCard(
                    padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
                    child: Row(
                      children: [
                        const AppIcon(AppIconKind.light, size: 22, color: C.amber),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('记一句', style: TextStyle(fontSize: 8.5, letterSpacing: 2, color: Colors.white.withOpacity(.45))),
                              const SizedBox(height: 4),
                              Text(a.mnemonic,
                                  style: const TextStyle(
                                    fontSize: 13.5,
                                    height: 1.6,
                                    fontWeight: FontWeight.w700,
                                    color: C.amberSoft,
                                  )),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                if (a.mistakes.isNotEmpty) ...[
                  const SectionHeader('常见误区'),
                  ...a.mistakes.map((m) => Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Padding(
                              padding: EdgeInsets.only(top: 2),
                              child: AppIcon(AppIconKind.close, size: 13, color: C.red),
                            ),
                            const SizedBox(width: 8),
                            Expanded(child: Text(m, style: Txt.small(context).copyWith(height: 1.7))),
                          ],
                        ),
                      )),
                ],
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: PillButton(
                        fav ? '已收藏' : '收藏这篇',
                        icon: AppIconKind.star,
                        tone: fav ? PillTone.mint : PillTone.amber,
                        expand: true,
                        onTap: () {
                          store.toggleArticleFavorite(a.id);
                          setState(() {});
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Center(
                  child: Text('安全驾驶，从每一次预判开始',
                      style: Txt.micro(context).copyWith(color: pal.muted)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
