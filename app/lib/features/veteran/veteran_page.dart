import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../widgets/primitives.dart';
import '../../widgets/shell.dart';
import '../../app.dart';
import 'article_page.dart';

class VeteranPage extends StatefulWidget {
  const VeteranPage({super.key});

  @override
  State<VeteranPage> createState() => _VeteranPageState();
}

class _VeteranPageState extends State<VeteranPage> {
  String? _topic;

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final pal = Pal.of(context);
    final all = store.repo.articles;
    final list = _topic == null ? all : all.where((a) => a.topic == _topic).toList();
    final read = store.readCount();

    return PageScroll(
      children: [
        TabHeader(
          title: '进阶',
          eyebrow: 'BEYOND · 拿证之后',
          trailing: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(color: pal.tint, borderRadius: BorderRadius.circular(R.pill)),
            child: Text('已读 $read/${all.length}', style: Txt.micro(context)),
          ),
        ),
        const SizedBox(height: 10),
        InkCard(
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const TagChip('老司机路书', tone: ChipTone.dark),
              const SizedBox(height: 12),
              Text('拿证只是开始，\n真正的路在考场之外。',
                  style: Txt.h2(context).copyWith(color: Colors.white, fontSize: 21, height: 1.35)),
              const SizedBox(height: 8),
              Text('${store.repo.topics.length} 个主题 · ${all.length} 篇攻略 · 从不敢上路到从容变道',
                  style: TextStyle(fontSize: 11, color: Colors.white.withOpacity(.55))),
              const SizedBox(height: 14),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: all.isEmpty ? 0 : read / all.length,
                  minHeight: 4,
                  backgroundColor: Colors.white.withOpacity(.12),
                  valueColor: const AlwaysStoppedAnimation<Color>(C.mint),
                ),
              ),
            ],
          ),
        ),
        const SectionHeader('主题'),
        SizedBox(
          height: 30,
          child: ListView(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            children: [
              _chip('全部', null),
              ...store.repo.topics.map((t) => _chip(t.name, t.name)),
            ],
          ),
        ),
        const SizedBox(height: 10),
        ...list.map((a) {
          final read = store.isArticleRead(a.id);
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: BezelCard(
              innerPadding: const EdgeInsets.all(13),
              onTap: () => open(context, ArticlePage(articleId: a.id)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      TagChip(a.topic, tone: ChipTone.amber),
                      const SizedBox(width: 6),
                      TagChip(a.level, tone: a.level == '老手' ? ChipTone.mint : ChipTone.neutral),
                      const Spacer(),
                      if (read)
                        Text('已读', style: Txt.micro(context).copyWith(color: C.mintDeep))
                      else
                        Text('${a.minutes} 分钟', style: Txt.micro(context)),
                    ],
                  ),
                  const SizedBox(height: 9),
                  Text(a.title, style: Txt.title(context).copyWith(fontSize: 13.5)),
                  const SizedBox(height: 3),
                  Text(a.summary, style: Txt.small(context), maxLines: 2, overflow: TextOverflow.ellipsis),
                ],
              ),
            ),
          );
        }),
        const SizedBox(height: 6),
        Center(
          child: Text('内容来自公开驾驶经验整理，仅供参考',
              style: Txt.micro(context).copyWith(color: pal.muted)),
        ),
      ],
    );
  }

  Widget _chip(String label, String? value) {
    final active = _topic == value;
    final pal = Pal.of(context);
    return Padding(
      padding: const EdgeInsets.only(right: 7),
      child: GestureDetector(
        onTap: () => setState(() => _topic = value),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          height: 30,
          padding: const EdgeInsets.symmetric(horizontal: 14),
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
      ),
    );
  }
}
