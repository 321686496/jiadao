import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../widgets/primitives.dart';
import '../../widgets/shell.dart';
import '../../app.dart';
import '../quiz_practical/quiz_page.dart';
import 'car_catalog.dart';
import 'engine.dart';
import 'sim_car_picker.dart';
import 'sim_page.dart';

class SimSelectPage extends StatefulWidget {
  final int? initialSubject;
  const SimSelectPage({super.key, this.initialSubject});

  @override
  State<SimSelectPage> createState() => _SimSelectPageState();
}

class _SimSelectPageState extends State<SimSelectPage> {
  int? _filter;
  late SimCarModel _car;

  @override
  void initState() {
    super.initState();
    _filter = widget.initialSubject;
    _car = SimCarSelection.current;
    SimCarSelection.load().then((_) {
      if (mounted) setState(() => _car = SimCarSelection.current);
    });
  }

  Future<void> _pickCar(SimCarModel car) async {
    if (car.id == _car.id) return;
    setState(() => _car = car);
    await SimCarSelection.select(car.id);
  }

  bool _isKm2(String id) =>
      const ['garage', 'side', 'slope', 'rightangle', 'curve'].contains(id);

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final pal = Pal.of(context);
    final scenes = Scenes.all
        .where((s) =>
            _filter == null || (_filter == 2 ? _isKm2(s.id) : !_isKm2(s.id)))
        .toList();
    final passed = store.data.simPassed.length;
    final brandLine = SimCarSelection.brands.join(' / ');
    final carLine = '车型：${kSimCars.length} 款 · $brandLine';

    return PageScroll(
      children: [
        if (Navigator.of(context).canPop()) ...[
          const AppBarRow(
            title: '3D 实操模拟',
            subtitle: '选择场景 · 车内 / 车外 / 俯视',
            padding: EdgeInsets.fromLTRB(0, 4, 0, 4),
          ),
          const SizedBox(height: 6),
        ],
        TabHeader(
          title: '模拟',
          eyebrow: 'SIMULATE · 上车预演',
          trailing: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
                color: pal.tint, borderRadius: BorderRadius.circular(R.pill)),
            child: Text('已通关 $passed/${Scenes.all.length}',
                style: Txt.micro(context)),
          ),
        ),
        const SizedBox(height: 10),
        InkCard(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: const [
                  TagChip('3D 多视角', tone: ChipTone.dark),
                  SizedBox(width: 6),
                  TagChip('离线运行', tone: ChipTone.dark),
                ],
              ),
              const SizedBox(height: 12),
              Text('先在场外，把车开熟。',
                  style: Txt.h2(context)
                      .copyWith(color: Colors.white, fontSize: 22)),
              const SizedBox(height: 5),
              Text(
                  '上车照检查清单操作：关车门 → 系安全带 → 点火 → 踩离合挂 1 挡 → 松手刹 → 给油松离合。三踏板中离合点按切换，刹车 / 油门长按；方向盘拖动后保持转角（双击或点“回正”复位）。灯光（示廓 / 近光 / 远光 / 雾灯）、雨刷、喇叭、转向灯、双闪、四门与后备箱均可操作；右上角切换车内 / 车外 / 俯视视角。压线、超时、未打灯、车门未关都会实时扣分。',
                  style: TextStyle(
                      fontSize: 11.5,
                      height: 1.65,
                      color: Colors.white.withOpacity(.6))),
              const SizedBox(height: 14),
              Row(
                children: [
                  PillButton('开始模拟', icon: AppIconKind.play, height: 42,
                      onTap: () {
                    open(
                        context,
                        SimPage(
                            sceneId:
                                scenes.isEmpty ? 'garage' : scenes.first.id,
                            carId: _car.id));
                  }),
                  const SizedBox(width: 10),
                  Text('满分 100 · 80 分合格',
                      style: TextStyle(
                          fontSize: 10, color: Colors.white.withOpacity(.45))),
                ],
              ),
            ],
          ),
        ),
        const SectionHeader('驾驶车型', padding: EdgeInsets.fromLTRB(2, 20, 2, 4)),
        Text('真实量产车型，每台车的仪表台、方向盘与 A 柱视野都单独标定',
            style: Txt.micro(context).copyWith(color: pal.sub, fontSize: 10)),
        const SizedBox(height: 10),
        SimCarPicker(selected: _car, onSelect: _pickCar),
        const SectionHeader('选择场景'),
        Row(
          children: [
            _chip('全部', null),
            const SizedBox(width: 7),
            _chip('科目二', 2),
            const SizedBox(width: 7),
            _chip('科目三', 3),
          ],
        ),
        const SizedBox(height: 10),
        ...scenes.map((s) {
          final done = store.data.simPassed.contains(s.id);
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: BezelCard(
              innerPadding: const EdgeInsets.all(13),
              onTap: () =>
                  open(context, SimPage(sceneId: s.id, carId: _car.id)),
              child: Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: done ? C.mint.withOpacity(.14) : pal.tint,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Center(
                      child: AppIcon(
                          _isKm2(s.id) ? AppIconKind.car : AppIconKind.road,
                          size: 20,
                          color: done ? C.mintDeep : pal.sub),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(s.name,
                                style:
                                    Txt.title(context).copyWith(fontSize: 13)),
                            const SizedBox(width: 6),
                            if (done) const TagChip('已通过', tone: ChipTone.mint),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(s.instruction,
                            style: Txt.micro(context),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text('${(s.timeLimit / 60).ceil()} 分钟',
                      style: Txt.micro(context)),
                  const SizedBox(width: 4),
                  const AppIcon(AppIconKind.right, size: 15, color: C.muted),
                ],
              ),
            ),
          );
        }),
        const SectionHeader('知识演练'),
        BezelCard(
          innerPadding: const EdgeInsets.all(14),
          onTap: () => open(context, const PracticalQuizPage()),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                    color: C.amber.withOpacity(.18),
                    borderRadius: BorderRadius.circular(12)),
                child: const Center(
                    child: AppIcon(AppIconKind.target,
                        size: 20, color: C.amberDeep)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('答题式实操考场',
                        style: Txt.title(context).copyWith(fontSize: 13)),
                    const SizedBox(height: 2),
                    Text('20 题混合选择与填空 · 每题 5 分', style: Txt.micro(context)),
                  ],
                ),
              ),
              Text('最佳 ${store.data.quizBest}', style: Txt.micro(context)),
              const SizedBox(width: 4),
              const AppIcon(AppIconKind.right, size: 15, color: C.muted),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Center(
          child: Text('3D 场景为实时绘制，用于点位与流程预演，不替代实车训练',
              style: Txt.micro(context).copyWith(color: pal.muted)),
        ),
        const SizedBox(height: 4),
        Center(
          child: Text(
            '$carLine\n'
            '3D 模型均来自 Sketchfab，授权 CC BY 4.0，作者与原始链接见 assets/models/car/CREDITS.md\n'
            '车标与车型名称为各自品牌商标，此处仅用于识别车辆，不代表品牌授权或官方背书',
            textAlign: TextAlign.center,
            style: Txt.micro(context)
                .copyWith(color: pal.muted, fontSize: 9, height: 1.5),
          ),
        ),
      ],
    );
  }

  Widget _chip(String label, int? value) {
    final active = _filter == value;
    final pal = Pal.of(context);
    return GestureDetector(
      onTap: () => setState(() => _filter = value),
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
    );
  }
}
