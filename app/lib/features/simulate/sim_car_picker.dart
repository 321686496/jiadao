import 'package:flutter/material.dart';
import '../../core/theme.dart';
import 'car_catalog.dart';

/// 车型选择器：按品牌筛选，横向浏览，点选即切换。
class SimCarPicker extends StatefulWidget {
  final SimCarModel selected;
  final ValueChanged<SimCarModel> onSelect;

  const SimCarPicker(
      {super.key, required this.selected, required this.onSelect});

  @override
  State<SimCarPicker> createState() => _SimCarPickerState();
}

class _SimCarPickerState extends State<SimCarPicker> {
  String? _brand;

  @override
  Widget build(BuildContext context) {
    final pal = Pal.of(context);
    final cars = _brand == null ? kSimCars : SimCarSelection.ofBrand(_brand!);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 30,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              _brandChip('全部', null),
              for (final brand in SimCarSelection.brands) ...[
                const SizedBox(width: 6),
                _brandChip(brand, brand),
              ],
            ],
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 168,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.only(right: 2),
            itemCount: cars.length,
            separatorBuilder: (_, __) => const SizedBox(width: 10),
            itemBuilder: (context, index) {
              final car = cars[index];
              return _CarCard(
                car: car,
                selected: car.id == widget.selected.id,
                onTap: () => widget.onSelect(car),
              );
            },
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
          decoration: BoxDecoration(
            color: pal.tint,
            borderRadius: BorderRadius.circular(R.list),
            border: Border.all(color: pal.line),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(widget.selected.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Txt.title(context).copyWith(fontSize: 14)),
                        ),
                        const SizedBox(width: 7),
                        Flexible(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 7, vertical: 2),
                            decoration: BoxDecoration(
                              color: _accent(widget.selected.accent)
                                  .withOpacity(.14),
                              borderRadius: BorderRadius.circular(R.pill),
                            ),
                            child: Text(widget.selected.bodyType,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Txt.micro(context).copyWith(
                                    color: _accent(widget.selected.accent),
                                    fontWeight: FontWeight.w700)),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${widget.selected.power} · ${widget.selected.year} 年款 · 左舵',
                      style: Txt.micro(context)
                          .copyWith(color: pal.sub, fontSize: 10),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Flexible(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _stat('车长',
                          '${widget.selected.lengthMeters.toStringAsFixed(2)} m'),
                      const SizedBox(width: 12),
                      _stat('车宽',
                          '${widget.selected.widthMeters.toStringAsFixed(2)} m'),
                      const SizedBox(width: 12),
                      _stat('车高',
                          '${widget.selected.heightMeters.toStringAsFixed(2)} m'),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Text(
          '内饰与驾驶位按各车型独立标定：中控、仪表、方向盘、A 柱视野均来自原车模型。',
          style: Txt.micro(context).copyWith(color: pal.muted, fontSize: 9),
        ),
      ],
    );
  }

  Widget _brandChip(String label, String? brand) {
    final active = _brand == brand;
    final pal = Pal.of(context);
    return GestureDetector(
      onTap: () => setState(() => _brand = brand),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        height: 30,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: active ? pal.text : pal.tint,
          borderRadius: BorderRadius.circular(R.pill),
          border: Border.all(color: active ? pal.text : pal.line),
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

  Widget _stat(String label, String value) {
    final pal = Pal.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Txt.title(context).copyWith(fontSize: 12, color: pal.text)),
        Text(label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Txt.micro(context).copyWith(fontSize: 8.5)),
      ],
    );
  }
}

class _CarCard extends StatelessWidget {
  final SimCarModel car;
  final bool selected;
  final VoidCallback onTap;

  const _CarCard(
      {required this.car, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final accent = _accent(car.accent);
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: 208,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(R.list),
          border: Border.all(
            color: selected ? accent : Colors.black.withOpacity(.10),
            width: selected ? 1.8 : 1,
          ),
          boxShadow: selected
              ? [
                  BoxShadow(
                      color: accent.withOpacity(.28),
                      blurRadius: 18,
                      offset: const Offset(0, 8))
                ]
              : null,
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(R.list - 2),
          child: Stack(
            fit: StackFit.expand,
            children: [
              ColoredBox(
                color: const Color(0xFF10161C),
                child: Image.asset(
                  car.asset('card.png'),
                  fit: BoxFit.cover,
                  alignment: Alignment.bottomCenter,
                  filterQuality: FilterQuality.high,
                ),
              ),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      Color(0x05000000),
                      Color(0xD9000000)
                    ],
                    stops: [.34, .55, 1],
                  ),
                ),
              ),
              Positioned(
                left: 10,
                top: 10,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(.42),
                    borderRadius: BorderRadius.circular(R.pill),
                    border: Border.all(color: Colors.white.withOpacity(.18)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                          width: 5,
                          height: 5,
                          decoration: BoxDecoration(
                              color: accent, shape: BoxShape.circle)),
                      const SizedBox(width: 5),
                      Text(car.brand,
                          style: const TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w700,
                              color: Colors.white)),
                    ],
                  ),
                ),
              ),
              if (selected)
                Positioned(
                  right: 9,
                  top: 9,
                  child: Container(
                    width: 20,
                    height: 20,
                    decoration: BoxDecoration(
                      color: accent,
                      shape: BoxShape.circle,
                      border: Border.all(
                          color: Colors.white.withOpacity(.85), width: 1.4),
                    ),
                    child: const Icon(Icons.check_rounded,
                        size: 13, color: Colors.white),
                  ),
                ),
              Positioned(
                left: 11,
                right: 11,
                bottom: 10,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(car.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 14.5,
                            height: 1.2,
                            fontWeight: FontWeight.w800,
                            color: Colors.white)),
                    const SizedBox(height: 3),
                    Text(
                      '${car.year} · ${car.bodyType}',
                      style: TextStyle(
                          fontSize: 9.5, color: Colors.white.withOpacity(.66)),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Color _accent(String hex) {
  final value = int.tryParse(hex.replaceFirst('#', '0xFF')) ?? 0xFF1C69D4;
  return Color(value);
}
