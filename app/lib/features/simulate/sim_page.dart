import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/scheduler.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/logic.dart';
import '../../core/theme.dart';
import '../../core/utils.dart';
import '../../widgets/primitives.dart';
import '../../widgets/shell.dart';
import 'car_catalog.dart';
import 'engine.dart';

class SimPage extends StatefulWidget {
  final String sceneId;
  final String? carId;
  const SimPage({super.key, required this.sceneId, this.carId});

  @override
  State<SimPage> createState() => _SimPageState();
}

class _SimPageState extends State<SimPage> with SingleTickerProviderStateMixin {
  late SimScene _scene;
  late final SimCarModel _car;
  late SimEngine _engine;
  Ticker? _ticker;
  Duration _last = Duration.zero;
  bool _resultShown = false;
  SimResult? _result;
  double _steerValue = 0;
  double _brakeTarget = 0;
  double _throttleTarget = 0;
  SimCarSprites? _carSprites;
  SimSceneArt? _sceneArt;

  @override
  void initState() {
    super.initState();
    // 驾驶模拟固定横屏，视野更宽、仪表台更接近真车比例
    SystemChrome.setPreferredOrientations(const [
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    _scene = Scenes.byId(widget.sceneId) ?? Scenes.garage;
    _car = SimCarSelection.byId(widget.carId ?? SimCarSelection.id);
    _reset();
    _loadCarSprites();
    _loadSceneArt();
  }

  Future<ui.Image> _loadImage(String path) async {
    final data = await rootBundle.load(path);
    final codec = await ui.instantiateImageCodec(
      data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
    );
    final frame = await codec.getNextFrame();
    codec.dispose();
    return frame.image;
  }

  Future<ui.Image?> _loadOptionalImage(String path) async {
    try {
      return await _loadImage(path);
    } catch (_) {
      return null;
    }
  }

  Future<void> _loadCarSprites() async {
    final car = _car;
    try {
      final images = await Future.wait([
        _loadImage(car.asset('chase.png')),
        _loadImage(car.asset('top.png')),
      ]);
      ui.Image? cockpit;
      try {
        cockpit = await _loadImage(car.asset('cockpit.png'));
      } catch (error) {
        debugPrint('Cockpit asset missing for ${car.id}: $error');
      }
      final chaseLeft = await _loadOptionalImage(car.asset('chase_l.png'));
      final chaseRight = await _loadOptionalImage(car.asset('chase_r.png'));
      if (!mounted) {
        for (final image in images) {
          image.dispose();
        }
        cockpit?.dispose();
        chaseLeft?.dispose();
        chaseRight?.dispose();
        return;
      }
      _carSprites?.dispose();
      setState(() {
        _carSprites = SimCarSprites(
          chase: images[0],
          top: images[1],
          cockpit: cockpit,
          chaseLeft: chaseLeft,
          chaseRight: chaseRight,
          widthMeters: car.widthMeters,
          lengthMeters: car.lengthMeters,
          heightMeters: car.heightMeters,
        );
      });
    } catch (error) {
      debugPrint('Car sprite load failed: $error');
    }
  }

  Future<void> _loadSceneArt() async {
    try {
      final images = await Future.wait([
        _loadImage('assets/scenes/driving_school/panorama.jpg'),
        _loadImage('assets/scenes/driving_school/top.png'),
      ]);
      if (!mounted) {
        for (final image in images) {
          image.dispose();
        }
        return;
      }
      _sceneArt?.dispose();
      setState(() {
        _sceneArt = SimSceneArt(panorama: images[0], top: images[1]);
      });
    } catch (error) {
      debugPrint('Scene art load failed: $error');
    }
  }

  void _reset() {
    _ticker?.stop();
    _ticker?.dispose();
    _engine = SimEngine(_scene);
    _resultShown = false;
    _result = null;
    _steerValue = 0;
    _brakeTarget = 0;
    _throttleTarget = 0;
    _last = Duration.zero;
    _ticker = createTicker(_tick)..start();
  }

  void _tick(Duration elapsed) {
    if (!mounted) return;
    if (_last == Duration.zero) {
      _last = elapsed;
      return;
    }
    var dt = (elapsed - _last).inMicroseconds / 1000000.0;
    _last = elapsed;
    if (dt <= 0) return;
    if (dt > .06) dt = .06;
    // 踏板行程缓动：像真车一样逐渐踩下 / 抬起，而不是瞬间开关
    _engine.brake += (_brakeTarget - _engine.brake) * math.min(1, dt * 9);
    _engine.throttle +=
        (_throttleTarget - _engine.throttle) * math.min(1, dt * 6);
    _engine.update(dt);
    if (_engine.finished && !_resultShown) {
      _resultShown = true;
      _ticker?.stop();
      _result = _engine.result();
      StoreScope.read(context)
          .setSimResult(_scene.id, _result!.score, _result!.passed);
    }
    setState(() {});
  }

  @override
  void dispose() {
    _ticker?.stop();
    _ticker?.dispose();
    _carSprites?.dispose();
    _sceneArt?.dispose();
    SystemChrome.setPreferredOrientations(const [
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pal = Pal.of(context);
    final landscape =
        MediaQuery.of(context).orientation == Orientation.landscape;
    final width = MediaQuery.of(context).size.width;
    return Scaffold(
      backgroundColor: const Color(0xFF0A0E12),
      body: Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(
              key: const ValueKey('sim-canvas'),
              behavior: HitTestBehavior.opaque,
              onPanUpdate: _orbitView,
              onDoubleTap: _resetViewLook,
              child: RepaintBoundary(
                child: CustomPaint(
                  key: ValueKey(_engine.view),
                  painter: SimPainter(_engine, _engine.elapsed,
                      carSprites: _carSprites, sceneArt: _sceneArt),
                ),
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: EdgeInsets.fromLTRB(landscape ? 12 : 16,
                  landscape ? 6 : 8, landscape ? 12 : 16, 0),
              child: Column(
                children: [
                  _hud(context),
                  SizedBox(height: landscape ? 6 : 10),
                  if (landscape)
                    Align(
                      alignment: Alignment.topLeft,
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                            maxWidth: math.min(width * .48, 420)),
                        child: _bubble(context, compact: true),
                      ),
                    )
                  else
                    _bubble(context),
                  const Spacer(),
                ],
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: _controls(context, pal),
          ),
          if (_resultShown && _result != null)
            _resultOverlay(context, _result!),
        ],
      ),
    );
  }

  Widget _hud(BuildContext context) {
    return Row(
      children: [
        Pressable(
          onTap: () => Navigator.of(context).maybePop(),
          child: Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
                color: Colors.black.withOpacity(.35), shape: BoxShape.circle),
            child: const Center(
                child:
                    AppIcon(AppIconKind.left, size: 19, color: Colors.white)),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(_scene.name,
                  style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: Colors.white)),
              Text(
                  '科目${_isKm2 ? '二' : '三'} · $_viewLabel视角 · ${_car.brand} ${_car.name}'
                  '${(_engine.viewYawOffset.abs() > .03) ? ' · 环视中' : ''}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontSize: 9.5, color: Colors.white.withOpacity(.5))),
            ],
          ),
        ),
        _hudChip(AppIconKind.clock, U.duration(_engine.remaining),
            color: _engine.remaining < 30 ? C.red : Colors.white),
        const SizedBox(width: 6),
        _hudChip(AppIconKind.target, '${_engine.score} 分',
            color: _engine.score >= 80 ? C.mintLight : C.red),
        const SizedBox(width: 6),
        if (_engine.view != SimView.top &&
            (_engine.viewYawOffset.abs() > .03 ||
                _engine.viewPitchOffset.abs() > .03)) ...[
          const SizedBox(width: 6),
          Pressable(
            onTap: _resetViewLook,
            child: Container(
              key: const ValueKey('sim-view-reset'),
              height: 38,
              padding: const EdgeInsets.symmetric(horizontal: 9),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(.35),
                borderRadius: BorderRadius.circular(R.pill),
                border: Border.all(color: Colors.white.withOpacity(.14)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const AppIcon(AppIconKind.target, size: 14, color: C.amber),
                  const SizedBox(width: 4),
                  Text('回正',
                      style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: Colors.white.withOpacity(.86))),
                ],
              ),
            ),
          ),
        ],
        const SizedBox(width: 6),
        Pressable(
          onTap: _cycleView,
          child: Container(
            key: const ValueKey('sim-view'),
            height: 38,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(.35),
              borderRadius: BorderRadius.circular(R.pill),
              border: Border.all(color: Colors.white.withOpacity(.14)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                AppIcon(_viewIcon, size: 15, color: Colors.white),
                const SizedBox(width: 4),
                Text(_viewLabel,
                    style: const TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: Colors.white)),
              ],
            ),
          ),
        ),
      ],
    );
  }

  String get _viewLabel {
    switch (_engine.view) {
      case SimView.first:
        return '车内';
      case SimView.chase:
        return '车外';
      case SimView.top:
        return '俯视';
    }
  }

  AppIconKind get _viewIcon {
    switch (_engine.view) {
      case SimView.first:
        return AppIconKind.car;
      case SimView.chase:
        return AppIconKind.road;
      case SimView.top:
        return AppIconKind.chart;
    }
  }

  void _orbitView(DragUpdateDetails details) {
    if (_engine.view == SimView.top) return;
    setState(() => _engine.orbitView(details.delta.dx, details.delta.dy));
  }

  void _resetViewLook() {
    setState(() => _engine.resetViewLook());
  }

  void _cycleView() {
    setState(() {
      _engine.resetViewLook();
      switch (_engine.view) {
        case SimView.first:
          _engine.view = SimView.chase;
          break;
        case SimView.chase:
          _engine.view = SimView.top;
          break;
        case SimView.top:
          _engine.view = SimView.first;
          break;
      }
    });
  }

  bool get _isKm2 => const ['garage', 'side', 'slope', 'rightangle', 'curve']
      .contains(_scene.id);

  Widget _hudChip(AppIconKind icon, String text, {Color color = Colors.white}) {
    return Container(
      height: 32,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
          color: Colors.black.withOpacity(.35),
          borderRadius: BorderRadius.circular(R.pill)),
      child: Row(
        children: [
          AppIcon(icon, size: 13, color: color),
          const SizedBox(width: 5),
          Text(text,
              style: TextStyle(
                  fontSize: 11.5, fontWeight: FontWeight.w700, color: color)),
        ],
      ),
    );
  }

  Widget _bubble(BuildContext context, {bool compact = false}) {
    final last = _engine.events.isEmpty ? null : _engine.events.last;
    return Column(
      children: [
        Container(
          padding: EdgeInsets.symmetric(
              horizontal: compact ? 10 : 14, vertical: compact ? 7 : 9),
          decoration: BoxDecoration(
            color: Colors.black.withOpacity(compact ? .46 : .52),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Colors.white.withOpacity(.12)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const AppIcon(AppIconKind.info, size: 13, color: C.amber),
              const SizedBox(width: 7),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(_scene.instruction,
                        style: TextStyle(
                            fontSize: compact ? 10 : 11,
                            height: 1.4,
                            color: Colors.white)),
                    const SizedBox(height: 2),
                    Text(
                      _engine.view == SimView.top
                          ? '拖动画面切换视角 · 俯视用于判断车身与库位'
                          : '拖动画面环视 · 双击画面或点“回正”复位',
                      style: TextStyle(
                          fontSize: compact ? 8 : 8.8,
                          height: 1.25,
                          color: Colors.white.withOpacity(.46)),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (last != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              '${last.reason} ${last.delta} 分',
              style: TextStyle(
                  fontSize: compact ? 9.5 : 11,
                  fontWeight: FontWeight.w700,
                  color: C.red),
            ),
          ),
        if (_engine.hintTimer > 0 && _engine.hint.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              _engine.hint,
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: compact ? 9.5 : 10.5,
                  fontWeight: FontWeight.w700,
                  color: C.amber),
            ),
          ),
        if (!_engine.started) _startChecklist(compact: compact),
        if (_engine.started && _engine.gear == 'N')
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              '空挡：踩下离合，挂入 1 挡前进或 R 挡倒车',
              style: TextStyle(
                  fontSize: compact ? 9.5 : 10.5,
                  fontWeight: FontWeight.w600,
                  color: C.amber.withOpacity(.9)),
            ),
          ),
        if (_engine.started && _engine.handbrake)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              '手刹已拉起：车辆无法行驶，点“手刹”放下后可继续',
              style: TextStyle(
                  fontSize: compact ? 9.5 : 10.5,
                  fontWeight: FontWeight.w600,
                  color: C.red.withOpacity(.9)),
            ),
          ),
        if (_engine.hornTimer > 0)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text('嘀——',
                style: TextStyle(
                    fontSize: 14, fontWeight: FontWeight.w800, color: C.amber)),
          ),
        if (_engine.started && !_engine.seatbelt)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text('安全带未系：已被扣 10 分',
                style: TextStyle(
                    fontSize: compact ? 9.5 : 10.5,
                    fontWeight: FontWeight.w600,
                    color: C.red.withOpacity(.9))),
          ),
      ],
    );
  }

  /// 上车起步检查清单：未完成项可直接点按完成
  Widget _startChecklist({bool compact = false}) {
    final items = <List<Object>>[
      ['车门关闭', !_engine.anyDoorOpen, _closeAllDoors],
      ['系安全带', _engine.seatbelt, () => setState(() => _engine.seatbelt = true)],
      ['点火', _engine.engineOn, _toggleEngine],
      ['踩离合挂 $_guideGear 挡', _engine.gear != 'N', _guideShift],
      [
        '放下手刹',
        !_engine.handbrake,
        () => setState(() => _engine.handbrake = false)
      ],
    ];
    return Padding(
      padding: EdgeInsets.only(top: compact ? 6 : 8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Wrap(
            spacing: compact ? 4 : 5,
            runSpacing: 4,
            alignment: WrapAlignment.center,
            children: items.map((item) {
              final label = item[0] as String;
              final ok = item[1] as bool;
              final tap = item[2] as VoidCallback;
              return GestureDetector(
                onTap: ok ? null : tap,
                child: Container(
                  padding: EdgeInsets.symmetric(
                      horizontal: compact ? 6 : 7, vertical: compact ? 2 : 3),
                  decoration: BoxDecoration(
                    color: (ok ? C.mint : C.amber).withOpacity(ok ? .16 : .10),
                    borderRadius: BorderRadius.circular(R.pill),
                    border: Border.all(
                        color: ok
                            ? C.mint.withOpacity(.55)
                            : C.amber.withOpacity(.45)),
                  ),
                  child: Text(
                    '${ok ? '✓' : '＋'} $label',
                    style: TextStyle(
                      fontSize: compact ? 8 : 9,
                      fontWeight: FontWeight.w700,
                      color: ok ? C.mintLight : C.amber,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          if (!compact) ...[
            const SizedBox(height: 4),
            Text('点按未完成项可自动完成，也可用下方实车控件操作',
                style: TextStyle(
                    fontSize: 8.5, color: Colors.white.withOpacity(.38))),
          ],
        ],
      ),
    );
  }

  String get _guideGear => _scene.id == 'garage' ? 'R' : '1';

  void _closeAllDoors() {
    setState(() {
      _engine.driverDoorOpen = false;
      _engine.passengerDoorOpen = false;
      _engine.leftRearDoorOpen = false;
      _engine.rightRearDoorOpen = false;
      _engine.trunkOpen = false;
    });
  }

  /// 代踩离合挂挡后立即松开，避免新手卡在离合状态
  void _guideShift() {
    setState(() {
      _engine.clutch = 1;
      _engine.shift(_guideGear);
      _engine.clutch = 0;
    });
  }

  Widget _controls(BuildContext context, Pal pal) {
    final landscape =
        MediaQuery.of(context).orientation == Orientation.landscape;
    return Container(
      padding: EdgeInsets.fromLTRB(landscape ? 14 : 16, landscape ? 8 : 10,
          landscape ? 14 : 16, landscape ? 4 : 8),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF1A232A), Color(0xFF0A0F13)],
        ),
        border: Border.all(color: Colors.white.withOpacity(.08)),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(.55),
              blurRadius: 20,
              offset: const Offset(0, -4))
        ],
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: SafeArea(
        top: false,
        child: landscape ? _landscapeControls() : _portraitControls(),
      ),
    );
  }

  Widget _portraitControls() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            _speedBox(),
            const SizedBox(width: 8),
            Expanded(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: ['1', '2', '3', '4', '5', 'R', 'N']
                      .map((g) => _gearChip(g))
                      .toList(),
                ),
              ),
            ),
            const SizedBox(width: 6),
            _statusChip(_engine.engineOn ? '已点火' : '点火', _engine.engineOn,
                _toggleEngine,
                activeColor: _engine.engineOn ? C.mint : C.red),
            const SizedBox(width: 4),
            _statusChip('手刹', _engine.handbrake,
                () => setState(() => _engine.handbrake = !_engine.handbrake),
                activeColor: C.red),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _smallChip(_engine.seatbelt ? '安全带' : '系安全带', _engine.seatbelt,
                () => setState(() => _engine.seatbelt = !_engine.seatbelt)),
            _lightChip('左转', _engine.leftSignal, _toggleLeftSignal),
            _lightChip('右转', _engine.rightSignal, _toggleRightSignal),
            _lightChip('双闪', _engine.hazard,
                () => setState(() => _engine.hazard = !_engine.hazard)),
            _smallChip('喇叭', _engine.hornTimer > 0, _honk,
                activeColor: C.amber),
          ],
        ),
        const SizedBox(height: 6),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _smallChip('灯光·$_lightLabel', _engine.lights != LightMode.off,
                _cycleLights,
                activeColor: C.amber),
            _smallChip(
                '雨刷·$_wiperLabel', _engine.wiper != WiperMode.off, _cycleWiper),
            _smallChip(_engine.anyDoorOpen ? '车门未关 !' : '车门·更多',
                _engine.anyDoorOpen, _openMoreSheet,
                activeColor: C.red),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            _miniMap(),
            const SizedBox(width: 10),
            Expanded(child: Center(child: _wheel())),
            const SizedBox(width: 10),
            _pedals(),
          ],
        ),
      ],
    );
  }

  /// 横屏仪表台：左方向盘、中间仪表与按键、右踏板，接近真车坐姿
  Widget _landscapeControls() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        _miniMap(size: 92),
        const SizedBox(width: 10),
        _wheel(large: true),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  _speedBox(large: true),
                  const SizedBox(width: 9),
                  Expanded(
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: ['1', '2', '3', '4', '5', 'R', 'N']
                            .map((g) => _gearChip(g))
                            .toList(),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 7),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                alignment: WrapAlignment.start,
                children: [
                  _smallChip(_engine.engineOn ? '已点火' : '点火', _engine.engineOn,
                      _toggleEngine,
                      activeColor: _engine.engineOn ? C.mint : C.red),
                  _smallChip(
                      '手刹',
                      _engine.handbrake,
                      () => setState(
                          () => _engine.handbrake = !_engine.handbrake),
                      activeColor: C.red),
                  _smallChip(
                      _engine.seatbelt ? '安全带' : '系安全带',
                      _engine.seatbelt,
                      () =>
                          setState(() => _engine.seatbelt = !_engine.seatbelt)),
                  _smallChip('左转', _engine.leftSignal, _toggleLeftSignal,
                      activeColor: C.mint),
                  _smallChip('右转', _engine.rightSignal, _toggleRightSignal,
                      activeColor: C.mint),
                  _smallChip('双闪', _engine.hazard,
                      () => setState(() => _engine.hazard = !_engine.hazard),
                      activeColor: C.amber),
                  _smallChip('灯光·$_lightLabel', _engine.lights != LightMode.off,
                      _cycleLights,
                      activeColor: C.amber),
                  _smallChip('雨刷·$_wiperLabel', _engine.wiper != WiperMode.off,
                      _cycleWiper),
                  _smallChip('喇叭', _engine.hornTimer > 0, _honk,
                      activeColor: C.amber),
                  _smallChip(_engine.anyDoorOpen ? '车门未关 !' : '车门·更多',
                      _engine.anyDoorOpen, _openMoreSheet,
                      activeColor: C.red),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        _pedals(large: true),
      ],
    );
  }

  void _toggleLeftSignal() {
    setState(() {
      _engine.leftSignal = !_engine.leftSignal;
      if (_engine.leftSignal) _engine.rightSignal = false;
    });
  }

  void _toggleRightSignal() {
    setState(() {
      _engine.rightSignal = !_engine.rightSignal;
      if (_engine.rightSignal) _engine.leftSignal = false;
    });
  }

  void _honk() {
    _engine.horn();
    HapticFeedback.mediumImpact().catchError((Object _) {});
    setState(() {});
  }

  Widget _speedBox({bool large = false}) {
    return Container(
      width: large ? 62 : 50,
      height: large ? 46 : 36,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF10171C), Color(0xFF05090C)],
        ),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: C.amber.withOpacity(.25)),
        boxShadow: [BoxShadow(color: C.amber.withOpacity(.06), blurRadius: 8)],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text('${_engine.speedKmh.round()}',
              style: TextStyle(
                  fontSize: large ? 22 : 17,
                  height: 1,
                  fontWeight: FontWeight.w800,
                  color: C.amber)),
          Text('km/h',
              style: TextStyle(
                  fontSize: large ? 8 : 7,
                  height: 1.4,
                  color: Colors.white.withOpacity(.45))),
        ],
      ),
    );
  }

  Widget _gearChip(String g) {
    final active = _engine.gear == g;
    return GestureDetector(
      onTap: () => setState(() => _engine.shift(g)),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: 24,
        height: 36,
        margin: const EdgeInsets.only(right: 3),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: active
                ? [const Color(0xFFFFD66B), const Color(0xFFE0A21F)]
                : [
                    Colors.white.withOpacity(.12),
                    Colors.white.withOpacity(.035)
                  ],
          ),
          borderRadius: BorderRadius.circular(7),
          border: Border.all(
              color: active ? C.amber : Colors.white.withOpacity(.10)),
          boxShadow: active
              ? [BoxShadow(color: C.amber.withOpacity(.45), blurRadius: 8)]
              : null,
        ),
        child: Center(
          child: Text(g,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: active ? C.ink : Colors.white.withOpacity(.62),
              )),
        ),
      ),
    );
  }

  Widget _statusChip(String label, bool active, VoidCallback tap,
      {Color activeColor = C.mint}) {
    return GestureDetector(
      onTap: tap,
      child: Container(
        width: 46,
        height: 36,
        decoration: BoxDecoration(
          color: active
              ? activeColor.withOpacity(.2)
              : Colors.white.withOpacity(.06),
          borderRadius: BorderRadius.circular(9),
          border: Border.all(
              color: active ? activeColor.withOpacity(.6) : Colors.transparent),
        ),
        child: Center(
          child: Text(label,
              style: TextStyle(
                fontSize: 9,
                fontWeight: FontWeight.w700,
                color: active ? activeColor : Colors.white.withOpacity(.55),
              )),
        ),
      ),
    );
  }

  Widget _smallChip(String label, bool active, VoidCallback tap,
      {Color activeColor = C.mint}) {
    return GestureDetector(
      onTap: tap,
      child: Container(
        height: 28,
        margin: const EdgeInsets.only(right: 6),
        padding: const EdgeInsets.symmetric(horizontal: 8),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: active
                ? [activeColor.withOpacity(.34), activeColor.withOpacity(.10)]
                : [
                    Colors.white.withOpacity(.10),
                    Colors.white.withOpacity(.025)
                  ],
          ),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
              color: active
                  ? activeColor.withOpacity(.65)
                  : Colors.white.withOpacity(.10)),
          boxShadow: active
              ? [BoxShadow(color: activeColor.withOpacity(.25), blurRadius: 7)]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 5,
              height: 5,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: active ? activeColor : Colors.white.withOpacity(.16),
                boxShadow: active
                    ? [BoxShadow(color: activeColor, blurRadius: 4)]
                    : null,
              ),
            ),
            const SizedBox(width: 5),
            Text(label,
                style: TextStyle(
                  fontSize: 9.5,
                  fontWeight: FontWeight.w700,
                  color: active ? activeColor : Colors.white.withOpacity(.55),
                )),
          ],
        ),
      ),
    );
  }

  Widget _lightChip(String label, bool active, VoidCallback tap) {
    return GestureDetector(
      onTap: tap,
      child: Container(
        height: 28,
        margin: const EdgeInsets.only(right: 6),
        padding: const EdgeInsets.symmetric(horizontal: 8),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: active
                ? [C.mint.withOpacity(.34), C.mint.withOpacity(.10)]
                : [
                    Colors.white.withOpacity(.10),
                    Colors.white.withOpacity(.025)
                  ],
          ),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
              color: active
                  ? C.mint.withOpacity(.65)
                  : Colors.white.withOpacity(.10)),
          boxShadow: active
              ? [BoxShadow(color: C.mint.withOpacity(.25), blurRadius: 7)]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 5,
              height: 5,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: active ? C.mint : Colors.white.withOpacity(.16),
                boxShadow:
                    active ? [BoxShadow(color: C.mint, blurRadius: 4)] : null,
              ),
            ),
            const SizedBox(width: 5),
            Text(label,
                style: TextStyle(
                  fontSize: 9.5,
                  fontWeight: FontWeight.w600,
                  color: active ? C.mintLight : Colors.white.withOpacity(.6),
                )),
          ],
        ),
      ),
    );
  }

  String get _lightLabel {
    switch (_engine.lights) {
      case LightMode.off:
        return '关';
      case LightMode.position:
        return '示廓';
      case LightMode.low:
        return '近光';
      case LightMode.high:
        return '远光';
    }
  }

  String get _wiperLabel {
    switch (_engine.wiper) {
      case WiperMode.off:
        return '关';
      case WiperMode.low:
        return '慢';
      case WiperMode.high:
        return '快';
    }
  }

  void _cycleLights() {
    setState(() {
      switch (_engine.lights) {
        case LightMode.off:
          _engine.lights = LightMode.position;
          break;
        case LightMode.position:
          _engine.lights = LightMode.low;
          break;
        case LightMode.low:
          _engine.lights = LightMode.high;
          break;
        case LightMode.high:
          _engine.lights = LightMode.off;
          break;
      }
    });
  }

  void _cycleWiper() {
    setState(() {
      switch (_engine.wiper) {
        case WiperMode.off:
          _engine.wiper = WiperMode.low;
          break;
        case WiperMode.low:
          _engine.wiper = WiperMode.high;
          break;
        case WiperMode.high:
          _engine.wiper = WiperMode.off;
          break;
      }
    });
  }

  /// 点火 / 熄火：非空挡点火需要先踩离合
  void _toggleEngine() {
    setState(() {
      if (_engine.engineOn) {
        _engine.stopEngine();
      } else {
        if (!_engine.startEngine()) {
          HapticFeedback.heavyImpact().catchError((Object _) {});
        }
      }
    });
  }

  void _openMoreSheet() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF11171C),
      constraints: const BoxConstraints(maxWidth: AppBreakpoints.sheet),
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) {
        return StatefulBuilder(builder: (ctx, setSheet) {
          void update(void Function() fn) {
            fn();
            setSheet(() {});
            setState(() {});
          }

          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 8),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Text('车辆状态',
                            style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: Colors.white)),
                        const Spacer(),
                        Text(_engine.anyDoorOpen ? '车门未关好' : '车门已关闭',
                            style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w600,
                                color: _engine.anyDoorOpen ? C.red : C.mint)),
                      ],
                    ),
                    const SizedBox(height: 4),
                    _sheetSwitch('左前门', _engine.driverDoorOpen,
                        (v) => update(() => _engine.driverDoorOpen = v)),
                    _sheetSwitch('右前门', _engine.passengerDoorOpen,
                        (v) => update(() => _engine.passengerDoorOpen = v)),
                    _sheetSwitch('左后门', _engine.leftRearDoorOpen,
                        (v) => update(() => _engine.leftRearDoorOpen = v)),
                    _sheetSwitch('右后门', _engine.rightRearDoorOpen,
                        (v) => update(() => _engine.rightRearDoorOpen = v)),
                    _sheetSwitch('后备箱', _engine.trunkOpen,
                        (v) => update(() => _engine.trunkOpen = v)),
                    _sheetSwitch('安全带', _engine.seatbelt,
                        (v) => update(() => _engine.seatbelt = v)),
                    _sheetSwitch('雾灯', _engine.fogLight,
                        (v) => update(() => _engine.fogLight = v)),
                  ],
                ),
              ),
            ),
          );
        });
      },
    );
  }

  Widget _sheetSwitch(String label, bool value, ValueChanged<bool> onChanged) {
    return SwitchListTile(
      dense: true,
      contentPadding: EdgeInsets.zero,
      title: Text(label,
          style: const TextStyle(fontSize: 12.5, color: Colors.white)),
      value: value,
      activeColor: C.mint,
      onChanged: onChanged,
    );
  }

  Widget _miniMap({double size = 76}) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          border: Border.all(color: Colors.white.withOpacity(.14)),
          borderRadius: BorderRadius.circular(12),
        ),
        child: CustomPaint(painter: SimPainter(_engine, 0, topOverride: true)),
      ),
    );
  }

  Widget _wheel({bool large = false}) {
    final degree = (_steerValue * 480).round();
    final w = large ? 154.0 : 104.0;
    final h = large ? 108.0 : 72.0;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onPanUpdate: (d) {
            setState(() {
              // 松手后保留转角，方向不会自动回正
              _steerValue = (_steerValue + d.delta.dx / (large ? 160 : 110))
                  .clamp(-1.0, 1.0);
              _engine.steerInput = _steerValue;
            });
          },
          onDoubleTap: _centerSteer,
          child: SizedBox(
            key: const ValueKey('sim-wheel'),
            width: w,
            height: h,
            child: CustomPaint(painter: _WheelPainter(_steerValue)),
          ),
        ),
        const SizedBox(height: 2),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              degree == 0
                  ? '方向盘居中'
                  : '${degree > 0 ? '右' : '左'} ${degree.abs()}°',
              style:
                  TextStyle(fontSize: 8.5, color: Colors.white.withOpacity(.5)),
            ),
            const SizedBox(width: 6),
            GestureDetector(
              onTap: _centerSteer,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(.08),
                  borderRadius: BorderRadius.circular(R.pill),
                ),
                child: Text('回正',
                    style: TextStyle(
                        fontSize: 8.5,
                        fontWeight: FontWeight.w600,
                        color: Colors.white.withOpacity(.72))),
              ),
            ),
          ],
        ),
      ],
    );
  }

  void _centerSteer() {
    setState(() {
      _steerValue = 0;
      _engine.steerInput = 0;
    });
  }

  /// 三踏板：离合为点按切换，刹车 / 油门为长按
  Widget _pedals({bool large = false}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        _clutchPedal(large: large),
        SizedBox(width: large ? 6 : 4),
        _holdPedal('刹车', C.red, _engine.brake, (v) => _brakeTarget = v, large),
        SizedBox(width: large ? 6 : 4),
        _holdPedal(
            '油门', C.mint, _engine.throttle, (v) => _throttleTarget = v, large),
      ],
    );
  }

  Widget _clutchPedal({bool large = false}) {
    final down = _engine.clutch > .5;
    return GestureDetector(
      onTap: () => setState(() => _engine.clutch = down ? 0 : 1),
      child: _pedalVisual('离合', down ? '踩下' : '松开', C.amber, down,
          large: large, travel: down ? 1 : 0),
    );
  }

  Widget _holdPedal(String label, Color color, double value,
      ValueChanged<double> onChange, bool large) {
    final down = value > .05;
    return Listener(
      onPointerDown: (_) => setState(() => onChange(1)),
      onPointerUp: (_) => setState(() => onChange(0)),
      onPointerCancel: (_) => setState(() => onChange(0)),
      child: _pedalVisual(label, down ? '踩下' : '松开', color, down,
          large: large, travel: value),
    );
  }

  Widget _pedalVisual(String label, String state, Color color, bool active,
      {bool large = false, double travel = 0}) {
    final w = large ? 46.0 : 36.0;
    final h = large ? 100.0 : 76.0;
    return SizedBox(
      width: w,
      height: h,
      child: Column(
        children: [
          Expanded(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 90),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: active
                      ? [color.withOpacity(.50), color.withOpacity(.14)]
                      : [const Color(0xFF3A444C), const Color(0xFF141A1F)],
                ),
                borderRadius: BorderRadius.circular(7),
                border: Border.all(
                  color: active
                      ? color.withOpacity(.9)
                      : Colors.white.withOpacity(.16),
                  width: active ? 1.4 : 1,
                ),
                boxShadow: active
                    ? [BoxShadow(color: color.withOpacity(.32), blurRadius: 10)]
                    : null,
              ),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Align(
                    alignment: Alignment.bottomCenter,
                    child: FractionallySizedBox(
                      heightFactor: travel.clamp(0.0, 1.0).toDouble(),
                      widthFactor: 1,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: color.withOpacity(.18),
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                    ),
                  ),
                  CustomPaint(
                    painter: _PedalTreadPainter(
                        active ? color : Colors.white.withOpacity(.20)),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 3),
          Text(label,
              style: TextStyle(
                  fontSize: 9.5,
                  fontWeight: FontWeight.w800,
                  color: active ? color : Colors.white.withOpacity(.6))),
          Text(state,
              style: TextStyle(
                  fontSize: 7.5,
                  color: active
                      ? Colors.white.withOpacity(.8)
                      : Colors.white.withOpacity(.32))),
        ],
      ),
    );
  }

  Widget _resultOverlay(BuildContext context, SimResult result) {
    return Positioned.fill(
      child: Container(
        color: Colors.black.withOpacity(.62),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: InkCard(
                padding: const EdgeInsets.all(22),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TagChip(result.passed ? '本次合格' : '本次不合格',
                          tone: result.passed ? ChipTone.mint : ChipTone.red),
                      const SizedBox(height: 10),
                      Text('${result.score}',
                          style: Txt.num(context, 56, color: Colors.white)),
                      Text('分 · ${result.passed ? "已通过" : "80 分及格"}',
                          style: TextStyle(
                              fontSize: 10.5,
                              color: Colors.white.withOpacity(.5))),
                      const SizedBox(height: 12),
                      Text(_engine.finishReason,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              fontSize: 11.5,
                              height: 1.6,
                              color: Colors.white.withOpacity(.72))),
                      if (result.events.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxHeight: 130),
                          child: SingleChildScrollView(
                            child: SingleChildScrollView(
                              child: Column(
                                children: result.events.map((e) {
                                  return Padding(
                                    padding:
                                        const EdgeInsets.symmetric(vertical: 3),
                                    child: Row(
                                      children: [
                                        Expanded(
                                          child: Text(e.reason,
                                              style: TextStyle(
                                                  fontSize: 10.5,
                                                  color: Colors.white
                                                      .withOpacity(.6))),
                                        ),
                                        Text('${e.delta}',
                                            style: const TextStyle(
                                                fontSize: 10.5,
                                                fontWeight: FontWeight.w700,
                                                color: C.red)),
                                      ],
                                    ),
                                  );
                                }).toList(),
                              ),
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: PillButton('再试一次',
                                icon: AppIconKind.refresh,
                                height: 44,
                                expand: true, onTap: () {
                              setState(_reset);
                            }),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: PillButton('退出',
                                tone: PillTone.ghost,
                                height: 44,
                                expand: true,
                                onTap: () => Navigator.of(context).pop()),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _WheelPainter extends CustomPainter {
  final double value;
  _WheelPainter(this.value);

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) * .43;
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(value * .95);
    // 皮革轮圈
    canvas.drawCircle(
        Offset.zero, radius, Paint()..color = const Color(0xFF1A2228));
    canvas.drawCircle(
      Offset.zero,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = radius * .24
        ..color = const Color(0xFF232D34),
    );
    canvas.drawCircle(
      Offset.zero,
      radius + radius * .10,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = Colors.white.withOpacity(.16),
    );
    // 缝线
    final stitch = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = Colors.white.withOpacity(.22);
    for (var i = 0; i < 24; i++) {
      final a = i / 24 * math.pi * 2;
      final p1 = Offset(math.cos(a), math.sin(a)) * (radius - radius * .09);
      final p2 = Offset(math.cos(a), math.sin(a)) * (radius + radius * .09);
      canvas.drawLine(p1, p2, stitch);
    }
    // 金属辐条
    final spoke = Paint()
      ..strokeWidth = radius * .15
      ..strokeCap = StrokeCap.round
      ..shader = const LinearGradient(
        colors: [Color(0xFF4A5862), Color(0xFF202A31)],
      ).createShader(Rect.fromCircle(center: Offset.zero, radius: radius));
    canvas.drawLine(Offset.zero, Offset(0, -radius * .92), spoke);
    canvas.drawLine(Offset.zero, Offset(-radius * .8, radius * .46), spoke);
    canvas.drawLine(Offset.zero, Offset(radius * .8, radius * .46), spoke);
    // 中心盖与品牌色
    canvas.drawCircle(
        Offset.zero, radius * .34, Paint()..color = const Color(0xFF1B242B));
    canvas.drawCircle(
      Offset.zero,
      radius * .30,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = C.amber.withOpacity(.55),
    );
    canvas.drawCircle(
        Offset.zero, radius * .16, Paint()..color = C.amber.withOpacity(.9));
    canvas.drawCircle(Offset.zero, radius * .07, Paint()..color = C.ink);
    // 顶部标记，便于观察当前转角
    canvas.drawCircle(
        Offset(0, -radius), radius * .10, Paint()..color = C.amber);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _WheelPainter oldDelegate) =>
      oldDelegate.value != value;
}

class _PedalTreadPainter extends CustomPainter {
  final Color color;
  _PedalTreadPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final groove = Paint()
      ..color = color.withOpacity(.34)
      ..strokeWidth = 1.2
      ..strokeCap = StrokeCap.round;
    for (var i = 1; i <= 4; i++) {
      final y = size.height * i / 5;
      canvas.drawLine(
          Offset(size.width * .18, y), Offset(size.width * .82, y), groove);
    }
    final edge = Paint()
      ..color = Colors.white.withOpacity(.10)
      ..strokeWidth = 1;
    canvas.drawLine(Offset(size.width * .12, 5),
        Offset(size.width * .12, size.height - 5), edge);
    canvas.drawLine(Offset(size.width * .88, 5),
        Offset(size.width * .88, size.height - 5), edge);
  }

  @override
  bool shouldRepaint(covariant _PedalTreadPainter oldDelegate) =>
      oldDelegate.color != color;
}
