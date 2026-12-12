import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import '../../core/logic.dart';
import '../../core/theme.dart';

part 'sim_site.dart';

/// 模拟视角：车内第一视角 / 车外跟随 / 俯视
enum SimView { first, chase, top }

/// 灯光挡位：关闭 / 示廓灯 / 近光 / 远光
enum LightMode { off, position, low, high }

/// 雨刷挡位：关闭 / 慢 / 快
enum WiperMode { off, low, high }

/// ---------- 基础几何 ----------
class P3 {
  final double x, y, z;
  const P3(this.x, this.y, this.z);
}

class Seg3 {
  final P3 a, b;
  final Color color;
  final double width;
  final bool dashed;
  final bool boundary;
  const Seg3(this.a, this.b,
      {this.color = Colors.white,
      this.width = .12,
      this.dashed = false,
      this.boundary = false});
}

class Zone3 {
  final double x1, z1, x2, z2;
  final Color color;
  final bool target;
  const Zone3(this.x1, this.z1, this.x2, this.z2,
      {this.color = const Color(0xFFFFC53D), this.target = false});
}

class Crate3 {
  final double x, z, w, d, h;
  final Color color;
  const Crate3(this.x, this.z, this.w, this.d, this.h,
      {this.color = const Color(0xFF3B4753)});
}

/// 轮胎在路面留下的胎痕（世界坐标，渲染时叠加在沥青上）
class SkidMark {
  final double x1, z1, x2, z2;
  const SkidMark(this.x1, this.z1, this.x2, this.z2);
}

/// 车轮扬起的尘土 / 刹车烟
class DustPuff {
  double x, y, z;
  double vx, vy, vz;
  double life;
  final double maxLife;
  double size;
  DustPuff({
    required this.x,
    required this.y,
    required this.z,
    required this.vx,
    required this.vy,
    required this.vz,
    required this.life,
    required this.size,
  }) : maxLife = life;
}

class SimScene {
  final String id, name, instruction;
  final double startX, startZ, startHeading;
  final List<Seg3> lines;
  final List<Zone3> zones;
  final List<Crate3> crates;
  final int timeLimit;
  final bool parkingSuccess;
  final bool requireLeftSignal;
  final bool requireRightSignal;
  final bool checkCrosswalkSpeed;
  final double finishX, finishZ, finishRadius;
  final double maxSpeed;

  const SimScene({
    required this.id,
    required this.name,
    required this.instruction,
    required this.startX,
    required this.startZ,
    required this.startHeading,
    this.lines = const [],
    this.zones = const [],
    this.crates = const [],
    this.timeLimit = 180,
    this.parkingSuccess = false,
    this.requireLeftSignal = false,
    this.requireRightSignal = false,
    this.checkCrosswalkSpeed = false,
    this.finishX = 0,
    this.finishZ = 0,
    this.finishRadius = 0,
    this.maxSpeed = 60,
  });
}

/// ---------- 场景库 ----------
class Scenes {
  static List<SimScene> get all => const [
        garage,
        side,
        slope,
        rightangle,
        curve,
        start,
        crossroad,
        parking,
      ];

  static SimScene? byId(String id) {
    for (final s in all) {
      if (s.id == id) return s;
    }
    return null;
  }

  static const garage = SimScene(
    id: 'garage',
    name: '倒车入库',
    instruction: '挂 R 挡倒车，将车身完整倒入车库，车身不得压线',
    startX: 0,
    startZ: 0,
    startHeading: 0,
    timeLimit: 210,
    parkingSuccess: true,
    lines: [
      Seg3(P3(-3.2, 0, -15.5), P3(-3.2, 0, -3.4),
          color: Colors.white, boundary: true),
      Seg3(P3(3.2, 0, -15.5), P3(3.2, 0, -3.4),
          color: Colors.white, boundary: true),
      Seg3(P3(-3.2, 0, -15.5), P3(3.2, 0, -15.5),
          color: Colors.white, boundary: true),
      Seg3(P3(-9, 0, -20), P3(-9, 0, 10),
          color: Color(0x66FFFFFF), boundary: true),
      Seg3(P3(9, 0, -20), P3(9, 0, 10),
          color: Color(0x66FFFFFF), boundary: true),
      Seg3(P3(-9, 0, 10), P3(9, 0, 10),
          color: Color(0x66FFFFFF), boundary: true),
    ],
    zones: [
      Zone3(-2.7, -15.2, 2.7, -3.6, target: true),
    ],
  );

  static const side = SimScene(
    id: 'side',
    name: '侧方停车',
    instruction: '前行至车位前方，挂 R 挡倒入右侧车位',
    startX: -1,
    startZ: 0,
    startHeading: 0,
    timeLimit: 90,
    parkingSuccess: true,
    requireRightSignal: true,
    lines: [
      Seg3(P3(4.2, 0, 2.6), P3(4.2, 0, 10.4),
          color: Colors.white, boundary: true),
      Seg3(P3(9.4, 0, 2.6), P3(9.4, 0, 10.4),
          color: Colors.white, boundary: true),
      Seg3(P3(4.2, 0, 2.6), P3(9.4, 0, 2.6),
          color: Colors.white, boundary: true),
      Seg3(P3(-5, 0, -8), P3(-5, 0, 18),
          color: Color(0x66FFFFFF), boundary: true),
      Seg3(P3(-5, 0, 18), P3(11, 0, 18),
          color: Color(0x66FFFFFF), boundary: true),
    ],
    zones: [
      Zone3(4.4, 2.8, 9.2, 10.2, target: true),
    ],
  );

  static const slope = SimScene(
    id: 'slope',
    name: '坡道定点停车与起步',
    instruction: '上坡后在定点区域内停稳，再起步继续行驶',
    startX: 0,
    startZ: -4,
    startHeading: 0,
    timeLimit: 120,
    parkingSuccess: true,
    lines: [
      Seg3(P3(-3.6, 0, -6), P3(-3.6, 0, 34),
          color: Colors.white, boundary: true),
      Seg3(P3(3.6, 0, -6), P3(3.6, 0, 34), color: Colors.white, boundary: true),
      Seg3(P3(-3.6, 0, 22.4), P3(3.6, 0, 22.4), color: C.amber, width: .18),
      Seg3(P3(-3.6, 0, 25.2), P3(3.6, 0, 25.2), color: C.amber, width: .18),
    ],
    zones: [
      Zone3(-3.4, 20.0, 3.4, 27.2, target: true),
    ],
  );

  static const rightangle = SimScene(
    id: 'rightangle',
    name: '直角转弯',
    instruction: '驶入直角弯道，一次通过，不得压角压线',
    startX: 0,
    startZ: 0,
    startHeading: 0,
    timeLimit: 120,
    lines: [
      Seg3(P3(-4, 0, -6), P3(-4, 0, 12), color: Colors.white, boundary: true),
      Seg3(P3(4, 0, -6), P3(4, 0, 12), color: Colors.white, boundary: true),
      Seg3(P3(4, 0, 18), P3(26, 0, 18), color: Colors.white, boundary: true),
      Seg3(P3(4, 0, 26), P3(26, 0, 26), color: Colors.white, boundary: true),
      Seg3(P3(4, 0, 12), P3(26, 0, 12), color: Colors.white, boundary: true),
      Seg3(P3(-4, 0, 12), P3(4, 0, 12), color: Colors.white, boundary: true),
    ],
    zones: [
      Zone3(17, 13.6, 24, 24.4),
      Zone3(20, 14.5, 23, 23.5, target: true),
    ],
    finishX: 21,
    finishZ: 19,
    finishRadius: 3.4,
  );

  static const curve = SimScene(
    id: 'curve',
    name: '曲线行驶',
    instruction: '沿 S 弯缓慢通过，车轮不得压线',
    startX: 0,
    startZ: 0,
    startHeading: 0,
    timeLimit: 150,
    lines: [
      Seg3(P3(-4, 0, -6), P3(-4, 0, 8), color: Colors.white, boundary: true),
      Seg3(P3(-4, 0, 8), P3(-2, 0, 16), color: Colors.white, boundary: true),
      Seg3(P3(-2, 0, 16), P3(1.5, 0, 22), color: Colors.white, boundary: true),
      Seg3(P3(1.5, 0, 22), P3(1.5, 0, 30), color: Colors.white, boundary: true),
      Seg3(P3(4, 0, -6), P3(4, 0, 6), color: Colors.white, boundary: true),
      Seg3(P3(4, 0, 6), P3(5.5, 0, 14), color: Colors.white, boundary: true),
      Seg3(P3(5.5, 0, 14), P3(5.5, 0, 30), color: Colors.white, boundary: true),
      Seg3(P3(1.5, 0, 30), P3(9.5, 0, 30), color: Colors.white, boundary: true),
    ],
    finishX: 4.5,
    finishZ: 31,
    finishRadius: 4,
  );

  static const start = SimScene(
    id: 'start',
    name: '起步与直线行驶',
    instruction: '开左转向灯，平稳起步并保持直线行驶',
    startX: 0,
    startZ: 0,
    startHeading: 0,
    timeLimit: 150,
    requireLeftSignal: true,
    finishX: 0,
    finishZ: 48,
    finishRadius: 6,
    maxSpeed: 40,
    lines: [
      Seg3(P3(-3.6, 0, -8), P3(-3.6, 0, 60),
          color: Colors.white, boundary: true),
      Seg3(P3(3.6, 0, -8), P3(3.6, 0, 60), color: Colors.white, boundary: true),
      Seg3(P3(-3.6, 0, 14), P3(3.6, 0, 14),
          color: Color(0x55FFFFFF), dashed: true),
      Seg3(P3(-3.6, 0, 26), P3(3.6, 0, 26),
          color: Color(0x55FFFFFF), dashed: true),
      Seg3(P3(-3.6, 0, 38), P3(3.6, 0, 38),
          color: Color(0x55FFFFFF), dashed: true),
    ],
    zones: [
      Zone3(-3.5, 46, 3.5, 50, color: C.mint, target: true),
    ],
  );

  static const crossroad = SimScene(
    id: 'crossroad',
    name: '通过路口',
    instruction: '提前减速观察，通过人行横道后继续行驶',
    startX: 0,
    startZ: 0,
    startHeading: 0,
    timeLimit: 150,
    checkCrosswalkSpeed: true,
    finishX: 0,
    finishZ: 40,
    finishRadius: 6,
    lines: [
      Seg3(P3(-3.6, 0, -8), P3(-3.6, 0, 44),
          color: Colors.white, boundary: true),
      Seg3(P3(3.6, 0, -8), P3(3.6, 0, 44), color: Colors.white, boundary: true),
      Seg3(P3(-3.6, 0, 12), P3(3.6, 0, 12), color: C.amber, width: .2),
      Seg3(P3(-3.6, 0, 15), P3(3.6, 0, 15), color: C.amber, width: .2),
      Seg3(P3(-3.6, 0, 22), P3(3.6, 0, 22), color: Colors.white),
      Seg3(P3(-16, 0, 18), P3(-3.6, 0, 18),
          color: Colors.white, boundary: true),
      Seg3(P3(3.6, 0, 18), P3(16, 0, 18), color: Colors.white, boundary: true),
    ],
    zones: [
      Zone3(-3.4, 12.2, 3.4, 14.8, color: C.amber),
      Zone3(-3.5, 36, 3.5, 43, color: C.mint, target: true),
    ],
  );

  static const parking = SimScene(
    id: 'parking',
    name: '靠边停车',
    instruction: '开右转向灯，向道路右侧靠边，距边线 30cm 内停稳',
    startX: 0,
    startZ: 0,
    startHeading: 0,
    timeLimit: 150,
    requireRightSignal: true,
    parkingSuccess: true,
    lines: [
      Seg3(P3(-3.6, 0, -8), P3(-3.6, 0, 46),
          color: Colors.white, boundary: true),
      Seg3(P3(3.6, 0, -8), P3(3.6, 0, 46), color: Colors.white, boundary: true),
      Seg3(P3(3.6, 0, 24), P3(3.6, 0, 34), color: C.amber, width: .2),
    ],
    zones: [
      Zone3(1.3, 25, 3.55, 33, target: true),
    ],
  );
}

/// ---------- 引擎 ----------
class SimEngine {
  final SimScene scene;
  double x = 0, z = 0;
  double heading = 0;
  double speed = 0;
  double steer = 0;
  String gear = 'N';
  double throttle = 0;
  double brake = 0;
  double steerInput = 0;
  bool leftSignal = false;
  bool rightSignal = false;
  bool hazard = false;
  bool seatbelt = false;
  bool engineOn = false;
  double clutch = 0;
  LightMode lights = LightMode.off;
  bool fogLight = false;
  WiperMode wiper = WiperMode.off;
  bool driverDoorOpen = false;
  bool passengerDoorOpen = false;
  bool leftRearDoorOpen = false;
  bool rightRearDoorOpen = false;
  bool trunkOpen = false;
  bool handbrake = true;
  double hornTimer = 0;
  double wiperPhase = 0;
  SimView view = SimView.first;
  String hint = '';
  double hintTimer = 0;

  double elapsed = 0;
  bool finished = false;
  bool passed = false;
  String finishReason = '';
  final List<SimEvent> events = [];
  final Map<String, double> _cooldown = {};
  bool _moved = false;
  bool _crosswalkChecked = false;
  bool _speedChecked = false;
  bool _handbrakeWarned = false;

  // ---- 车外视角观感状态（只影响渲染，不参与考试判定）----
  double camYaw = 0;
  double camDist = 5.9;
  double camHeight = 2.55;
  double camFovScale = 1;
  double bodyRoll = 0;
  double bodyPitch = 0;
  double bodyBob = 0;
  double wheelSpin = 0;
  final List<SkidMark> skids = <SkidMark>[];
  final List<DustPuff> dust = <DustPuff>[];
  P3? _skidL;
  P3? _skidR;
  double _prevSpeed = 0;
  bool _visualsReady = false;
  double frontLeftDoor = 0;
  double frontRightDoor = 0;
  double rearLeftDoor = 0;
  double rearRightDoor = 0;
  double viewYawOffset = 0;
  double viewPitchOffset = 0;

  static const double _viewYawLimit = 1.28;
  static const double _viewPitchMin = -.16;
  static const double _viewPitchMax = .22;

  /// 拖动画面环视：车外绕车转，车内向左右观察；双击画面回正。
  void orbitView(double dx, double dy) {
    final yawLimit = view == SimView.chase ? _viewYawLimit : .62;
    final pitchMin = view == SimView.chase ? _viewPitchMin : -.10;
    final pitchMax = view == SimView.chase ? _viewPitchMax : .14;
    viewYawOffset =
        (viewYawOffset + dx * .0055).clamp(-yawLimit, yawLimit).toDouble();
    viewPitchOffset =
        (viewPitchOffset + dy * .0024).clamp(pitchMin, pitchMax).toDouble();
  }

  void resetViewLook() {
    viewYawOffset = 0;
    viewPitchOffset = 0;
  }

  bool get anyDoorOpen =>
      driverDoorOpen ||
      passengerDoorOpen ||
      leftRearDoorOpen ||
      rightRearDoorOpen ||
      trunkOpen;

  /// 是否已经起步，用于显示上车检查清单
  bool get started => _moved;

  static const carWidth = 1.82;
  static const carLength = 4.6;
  static const wheelBase = 2.6;

  SimEngine(this.scene) {
    x = scene.startX;
    z = scene.startZ;
    heading = scene.startHeading;
  }

  int get remaining =>
      (scene.timeLimit - elapsed).ceil().clamp(0, scene.timeLimit);
  double get speedKmh => speed.abs() * 3.6;
  int get score {
    var s = 100;
    for (final e in events) {
      s += e.delta;
    }
    return s.clamp(0, 100);
  }

  bool shift(String g) {
    if (g == gear) return true;
    if (g != 'N' && clutch < .5) {
      _setHint('换挡失败：先踩下离合踏板，再挂挡');
      _addEvent('换挡未踩离合', -10, key: 'clutch');
      return false;
    }
    gear = g;
    _setHint(g == 'N' ? '已挂入空挡' : (g == 'R' ? '已挂入倒挡' : '已挂入 $g 挡'));
    return true;
  }

  /// 点火：非空挡时需先踩离合（手动挡保护）
  bool startEngine() {
    if (engineOn) return true;
    if (gear != 'N' && clutch < .5) {
      _setHint('点火失败：先踩下离合踏板');
      return false;
    }
    engineOn = true;
    _setHint('发动机已启动');
    return true;
  }

  void stopEngine() {
    if (!engineOn) return;
    engineOn = false;
    _setHint('发动机已熄火');
  }

  void _setHint(String text, {double seconds = 2.4}) {
    hint = text;
    hintTimer = seconds;
  }

  void horn() {
    hornTimer = .45;
  }

  void update(double dt) {
    if (finished) return;
    _updateVisuals(dt);
    elapsed += dt;
    hornTimer = math.max(0, hornTimer - dt);
    if (hintTimer > 0) hintTimer = math.max(0, hintTimer - dt);
    if (wiper != WiperMode.off) {
      wiperPhase =
          (wiperPhase + dt * (wiper == WiperMode.high ? 1.8 : .9)) % 1.0;
    }
    if (elapsed >= scene.timeLimit) {
      _addEvent('考试超时', -100, key: 'timeout');
      _finish(false, '考试超时，未在规定时间内完成');
      return;
    }
    final forward = gear != 'R';
    final gearIndex = forward ? (int.tryParse(gear) ?? 1) : 1;
    final accelFactor = forward ? (1.15 - gearIndex * .11) : .8;
    final gearLimit = forward ? (5.0 + gearIndex * 3.3) : 4.5;
    if (throttle > .1) {
      if (!engineOn) {
        _setHint('发动机未启动：先点“点火”，再踩离合挂 1 挡');
      } else if (handbrake) {
        _setHint('手刹未放下：车辆无法行驶');
      } else if (gear == 'N') {
        _setHint('空挡无法行驶：踩离合挂入 1 挡');
      } else if (clutch > .5) {
        _setHint('离合已踩下：动力已断开，先松开离合再给油');
      }
    }
    if (gear == 'N' || !engineOn || handbrake) {
      final decay = handbrake ? 6.0 : (engineOn ? 2.2 : 1.4);
      speed *= (1 - decay * dt);
      if (speed.abs() < .04) speed = 0;
    } else {
      final dir = forward ? 1.0 : -1.0;
      final power = throttle * (1 - clutch);
      if (power > 0) {
        speed += dir * power * 2.6 * accelFactor * dt;
      }
      if (brake > 0) {
        final dec = brake * 5.5 * dt;
        if (speed > 0) {
          speed = math.max(0, speed - dec);
        } else if (speed < 0) {
          speed = math.min(0, speed + dec);
        }
      }
      if (power == 0 && brake == 0) {
        if (clutch < .5 && (gear == '1' || gear == 'R')) {
          // 手动挡怠速蠕行：松离合后不给油也能缓慢移动，避免新手卡在起步
          final creep = gear == 'R' ? -1.0 : 1.0;
          speed += (creep - speed) * math.min(1, dt * 2.0);
        } else {
          speed *= (1 - .7 * dt);
          if (speed.abs() < .05) speed = 0;
        }
      }
      speed = speed.clamp(-4.5, gearLimit);
    }

    if (handbrake && throttle > 0 && !_handbrakeWarned) {
      _handbrakeWarned = true;
      _addEvent('未放下手刹', -10, key: 'handbrake');
    }
    if (!handbrake) _handbrakeWarned = false;

    final speedNorm = (speed.abs() * 3.6 / 65).clamp(0.0, 1.0);
    final steerLimit = .56 - .32 * speedNorm;
    final targetSteer = steerInput * steerLimit;
    final steerRate = steerInput.abs() < .02 ? 3.1 : 5.2;
    steer += (targetSteer - steer) * math.min(1, dt * steerRate);

    heading += speed / wheelBase * math.tan(steer) * dt;
    x += math.sin(heading) * speed * dt;
    z += math.cos(heading) * speed * dt;

    if (anyDoorOpen && speed.abs() > 1.2) {
      _addEvent('行驶中开启车门', -100, key: 'doorMove');
      return;
    }

    if (!_moved && speed.abs() > .4) {
      _moved = true;
      if (anyDoorOpen) {
        _addEvent('车门未关好', -100, key: 'door');
        return;
      }
      if (!seatbelt) {
        _addEvent('起步未系安全带', -10, key: 'seatbelt');
      }
      if (scene.requireLeftSignal && !leftSignal && !hazard) {
        _addEvent('起步未开左转向灯', -10, key: 'signal');
      }
      if (scene.requireRightSignal && !rightSignal && !hazard) {
        _addEvent('未开右转向灯', -10, key: 'signal');
      }
    }

    if (scene.maxSpeed < 60 && speedKmh > scene.maxSpeed && !_speedChecked) {
      _speedChecked = true;
      _addEvent('超速行驶', -100, key: 'speed');
      _finish(false, '超速，直接判定不合格');
      return;
    }

    if (scene.checkCrosswalkSpeed &&
        !_crosswalkChecked &&
        z > 8 &&
        z < 16 &&
        speedKmh > 25) {
      _crosswalkChecked = true;
      _addEvent('人行横道未减速', -10, key: 'crosswalk');
    }

    _checkLines();
    if (finished) return;
    _checkTarget();
    _checkFinish();

    if (x.abs() > 40 || z < -40 || z > 90) {
      _addEvent('驶出考场区域', -100, key: 'out');
      _finish(false, '驶出考场区域，本次不合格');
    }
  }

  /// 只更新镜头的跟随、车身姿态、胎痕与扬尘，不改变物理结果。
  void _updateVisuals(double dt) {
    if (dt <= 0) return;
    if (!_visualsReady) {
      _visualsReady = true;
      camYaw = heading;
      _prevSpeed = speed;
    }
    final spd = speed.abs();
    // 镜头横向滞后：转弯时车尾先甩出去，镜头慢半拍跟上
    final dyaw = ((heading - camYaw + math.pi) % (2 * math.pi)) - math.pi;
    camYaw += dyaw * math.min(1, dt * 3.2);
    final k = (spd / 14).clamp(0.0, 1.0);
    camDist += ((5.45 + k * 1.55) - camDist) * math.min(1, dt * 2.4);
    camHeight += ((2.25 + k * .35) - camHeight) * math.min(1, dt * 2.0);
    camFovScale += ((1 - k * .14) - camFovScale) * math.min(1, dt * 1.5);

    // 车身侧倾 / 俯仰 / 悬挂起伏
    final rollTarget = (-steer * spd * .028).clamp(-.055, .055).toDouble();
    bodyRoll += (rollTarget - bodyRoll) * math.min(1, dt * 7);
    final accel = (speed - _prevSpeed) / dt;
    final pitchTarget = (-accel * .006).clamp(-.05, .05).toDouble();
    bodyPitch += (pitchTarget - bodyPitch) * math.min(1, dt * 5);
    wheelSpin += (speed * dt) / .32;
    bodyBob = math.sin(wheelSpin) * (.006 + spd * .0015);
    frontLeftDoor +=
        ((driverDoorOpen ? 1 : 0) - frontLeftDoor) * math.min(1, dt * 5);
    frontRightDoor +=
        ((passengerDoorOpen ? 1 : 0) - frontRightDoor) * math.min(1, dt * 5);
    rearLeftDoor +=
        ((leftRearDoorOpen ? 1 : 0) - rearLeftDoor) * math.min(1, dt * 5);
    rearRightDoor +=
        ((rightRearDoorOpen ? 1 : 0) - rearRightDoor) * math.min(1, dt * 5);
    _prevSpeed = speed;

    final s = math.sin(heading), c = math.cos(heading);
    P3 wheel(double lx, double lz) =>
        P3(x + c * lx + s * lz, .014, z - s * lx + c * lz);
    final lateral = steer.abs() * spd;
    final slipping = spd > 2.6 && (lateral > 1.9 || brake > .6);
    if (slipping) {
      final l = wheel(-.78, -1.35), r = wheel(.78, -1.35);
      if (_skidL != null && _skidR != null) {
        if (skids.length >= 260) skids.removeRange(0, 2);
        skids.add(SkidMark(_skidL!.x, _skidL!.z, l.x, l.z));
        skids.add(SkidMark(_skidR!.x, _skidR!.z, r.x, r.z));
      }
      _skidL = l;
      _skidR = r;
    } else {
      _skidL = null;
      _skidR = null;
    }

    if ((slipping || (throttle > .5 && spd < 2.2)) && dust.length < 80) {
      final rnd = math.Random();
      final l = wheel(-.78, -1.4);
      dust.add(DustPuff(
        x: l.x + (rnd.nextDouble() - .5) * .5,
        y: .1,
        z: l.z + (rnd.nextDouble() - .5) * .5,
        vx: (rnd.nextDouble() - .5) * .7,
        vy: .35 + rnd.nextDouble() * .45,
        vz: (rnd.nextDouble() - .5) * .7,
        life: .8 + rnd.nextDouble() * .5,
        size: .2 + rnd.nextDouble() * .18,
      ));
    }
    for (final puff in dust) {
      puff.life -= dt;
      puff.x += puff.vx * dt;
      puff.y += puff.vy * dt;
      puff.z += puff.vz * dt;
      puff.vy -= dt * .35;
      puff.vx *= (1 - dt * .8);
      puff.vz *= (1 - dt * .8);
      puff.size += dt * .32;
    }
    dust.removeWhere((puff) => puff.life <= 0);
  }

  void _addEvent(String reason, int delta, {String? key}) {
    final k = key ?? reason;
    final now = elapsed;
    final last = _cooldown[k] ?? -99;
    if (now - last < 2.2) return;
    _cooldown[k] = now;
    events.add(SimEvent((now * 1000).round(), reason, delta));
    if (delta <= -100) {
      _finish(false, reason);
    }
  }

  List<P3> corners() {
    final f = P3(math.sin(heading), 0, math.cos(heading));
    final r = P3(math.cos(heading), 0, -math.sin(heading));
    final hl = carLength / 2, hw = carWidth / 2;
    return [
      P3(x + f.x * hl + r.x * hw, 0, z + f.z * hl + r.z * hw),
      P3(x + f.x * hl - r.x * hw, 0, z + f.z * hl - r.z * hw),
      P3(x - f.x * hl - r.x * hw, 0, z - f.z * hl - r.z * hw),
      P3(x - f.x * hl + r.x * hw, 0, z - f.z * hl + r.z * hw),
    ];
  }

  void _checkLines() {
    for (final seg in scene.lines) {
      if (!seg.boundary) continue;
      for (final c in corners()) {
        if (_distToSeg(c.x, c.z, seg.a.x, seg.a.z, seg.b.x, seg.b.z) < .28) {
          _addEvent('压线', -10);
        }
      }
    }
  }

  void _checkTarget() {
    if (!scene.parkingSuccess) return;
    for (final zone in scene.zones) {
      if (!zone.target) continue;
      var inside = true;
      for (final c in corners()) {
        if (c.x < zone.x1 || c.x > zone.x2 || c.z < zone.z1 || c.z > zone.z2) {
          inside = false;
          break;
        }
      }
      if (inside && speed.abs() < .25) {
        _finish(true, '车身完整入库并停稳，本项目完成');
        return;
      }
    }
  }

  void _checkFinish() {
    if (scene.parkingSuccess) return;
    if (scene.finishRadius <= 0) return;
    final dx = x - scene.finishX;
    final dz = z - scene.finishZ;
    if (math.sqrt(dx * dx + dz * dz) <= scene.finishRadius) {
      _finish(true, '已到达终点，本次考试完成');
    }
  }

  void _finish(bool ok, String reason) {
    if (finished) return;
    finished = true;
    passed = ok;
    finishReason = reason;
  }

  static double _distToSeg(
      double px, double pz, double ax, double az, double bx, double bz) {
    final dx = bx - ax, dz = bz - az;
    final len2 = dx * dx + dz * dz;
    if (len2 == 0) {
      return math.sqrt((px - ax) * (px - ax) + (pz - az) * (pz - az));
    }
    var t = ((px - ax) * dx + (pz - az) * dz) / len2;
    t = t.clamp(0.0, 1.0);
    final cx = ax + t * dx, cz = az + t * dz;
    return math.sqrt((px - cx) * (px - cx) + (pz - cz) * (pz - cz));
  }

  SimResult result() => scoreSim(
        sceneId: scene.id,
        sceneName: scene.name,
        events: events,
        usedSec: elapsed.round(),
      );
}

/// ---------- 相机与投影 ----------
class SimCamera {
  final double yaw, pitch, focal;
  final Offset center;
  final P3 eye;
  SimCamera(
      {required this.yaw,
      required this.pitch,
      required this.focal,
      required this.center,
      required this.eye});

  Offset? project(P3 p) {
    final dx = p.x - eye.x, dy = p.y - eye.y, dz = p.z - eye.z;
    final sx = dx * math.cos(yaw) - dz * math.sin(yaw);
    final fz = dx * math.sin(yaw) + dz * math.cos(yaw);
    final yr = dy * math.cos(pitch) + fz * math.sin(pitch);
    final zr = fz * math.cos(pitch) - dy * math.sin(pitch);
    if (zr < .35) return null;
    return Offset(center.dx + focal * sx / zr, center.dy - focal * yr / zr);
  }

  double depth(P3 p) {
    final dx = p.x - eye.x, dz = p.z - eye.z;
    return dx * math.sin(yaw) + dz * math.cos(yaw);
  }
}

/// ---------- 场景绘制 ----------
class SimCarSprites {
  /// 车外尾随视角（透明底，车头朝画面内）。
  final ui.Image chase;
  final ui.Image? chaseLeft;
  final ui.Image? chaseRight;

  /// 俯视视角（透明底，车头朝上）。
  final ui.Image top;

  /// 驾驶位第一视角（透明挡风玻璃，直接叠在场景上）。
  final ui.Image? cockpit;

  /// 精灵图覆盖的真实车宽 / 车长（米），用于按真实尺寸缩放。
  final double widthMeters;
  final double lengthMeters;
  final double heightMeters;
  final Color accent;

  SimCarSprites({
    required this.chase,
    required this.top,
    this.chaseLeft,
    this.chaseRight,
    this.cockpit,
    this.widthMeters = 1.9,
    this.lengthMeters = 4.6,
    this.heightMeters = 1.42,
    this.accent = const Color(0xFF2D5C88),
  });

  void dispose() {
    chase.dispose();
    chaseLeft?.dispose();
    chaseRight?.dispose();
    top.dispose();
    cockpit?.dispose();
  }
}

class SimSceneArt {
  final ui.Image panorama;
  final ui.Image top;

  SimSceneArt({required this.panorama, required this.top});

  void dispose() {
    panorama.dispose();
    top.dispose();
  }
}

class SimPainter extends CustomPainter {
  final SimEngine engine;
  final double t;
  final bool? topOverride;
  final SimCarSprites? carSprites;
  final SimSceneArt? sceneArt;
  SimPainter(this.engine, this.t,
      {this.topOverride, this.carSprites, this.sceneArt});

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;
    final view = topOverride == true ? SimView.top : engine.view;
    if (view == SimView.top) {
      _paintTop(canvas, size);
    } else {
      _paintScene(canvas, size, view);
    }
  }

  void _paintScene(Canvas canvas, Size size, SimView view) {
    final chase = view == SimView.chase;
    // 真实座舱图按 66° 垂直视场、下俯 0.10 rad 渲染，
    // 场景相机必须使用同样的投影参数，挡风玻璃内外才对得上。
    final realCockpit = !chase && carSprites?.cockpit != null;
    final focal = chase
        ? size.height * 1.02 * engine.camFovScale
        : size.height * (realCockpit ? .77 : .92);
    final basePitch = chase ? .27 : (realCockpit ? .10 : .13);
    final pitch =
        (basePitch + engine.viewPitchOffset).clamp(-.02, .48).toDouble();
    final heading = engine.heading;
    // 车外：镜头在车后上方，并带转向滞后与高速轻微抖动；车内：驾驶员眼位
    final chaseYaw = engine.camYaw + engine.viewYawOffset;
    final shakeX =
        chase ? math.sin(engine.elapsed * 21) * engine.speed.abs() * .012 : 0.0;
    final shakeY =
        chase ? math.cos(engine.elapsed * 17) * engine.speed.abs() * .008 : 0.0;
    final eye = chase
        ? P3(
            engine.x -
                math.sin(chaseYaw) * engine.camDist +
                math.cos(chaseYaw) * engine.steer * .8,
            engine.camHeight + engine.bodyBob,
            engine.z -
                math.cos(chaseYaw) * engine.camDist -
                math.sin(chaseYaw) * engine.steer * .8,
          )
        : P3(engine.x + math.sin(heading) * .15, 1.32,
            engine.z + math.cos(heading) * .15);
    // 挂倒挡时车内镜头随之后转，便于观察库位
    final yaw = chase
        ? chaseYaw
        : (((engine.gear == 'R') ? heading + math.pi : heading) +
            engine.viewYawOffset);
    // 真实座舱整体上移，让仪表台与方向盘避开底部控制台；
    // 场景相机同步下移，挡风玻璃内的地平线仍然对齐。
    final center = Offset(
      size.width / 2 + shakeX,
      size.height * (chase ? .50 : (realCockpit ? .37 : .46)) + shakeY,
    );
    final cam = SimCamera(
        yaw: yaw, pitch: pitch, focal: focal, center: center, eye: eye);
    final horizon = center.dy - focal * math.tan(pitch);

    if (sceneArt != null) {
      _drawPanorama(canvas, size, cam);
    } else {
      _drawSky(canvas, size, horizon);
      _drawSkyline(canvas, size, horizon);
    }
    _drawGround(canvas, size, horizon);
    _drawAsphalt(canvas, size, horizon, cam);
    if (engine.lights == LightMode.low ||
        engine.lights == LightMode.high ||
        engine.fogLight) {
      _drawHeadlightBeam(canvas, cam);
    }

    canvas.save();
    canvas.clipRect(Rect.fromLTWH(0, 0, size.width, size.height));

    // 汇总绘制元素，按深度从远到近
    final items = <_Renderable>[];
    _drawSiteBase(canvas, cam);
    _addSiteProps(canvas, items, cam);
    for (final seg in engine.scene.lines) {
      items.add(_Renderable(cam.depth(seg.a) + cam.depth(seg.b),
          () => _drawSeg(canvas, cam, seg, size)));
    }
    for (final zone in engine.scene.zones) {
      final zc = P3((zone.x1 + zone.x2) / 2, 0, (zone.z1 + zone.z2) / 2);
      items.add(_Renderable(cam.depth(zc), () => _drawZone(canvas, cam, zone)));
    }
    for (final crate in engine.scene.crates) {
      items.add(_Renderable(cam.depth(P3(crate.x, 0, crate.z)),
          () => _drawCrate(canvas, cam, crate)));
    }
    // 路面导向箭头
    if (const {'start', 'crossroad', 'parking'}.contains(engine.scene.id)) {
      for (final az in const [7.0, 24.0]) {
        items.add(_Renderable(
          cam.depth(P3(engine.scene.startX, 0, az)),
          () => _drawRoadArrow(canvas, cam, engine.scene.startX, az),
        ));
      }
    }
    // 车外视角绘制完整车辆模型
    if (chase) {
      items.add(_Renderable(
        cam.depth(P3(engine.x, .8, engine.z)) - .01,
        () => carSprites == null
            ? _drawCar(canvas, cam)
            : _drawCarSprite(canvas, cam, carSprites!),
      ));
    }
    // 路侧灯杆与行道树，增强纵深感
    for (final pz in const [8.0, 22.0, 36.0, 50.0]) {
      final px = engine.scene.startX - 7.4;
      items.add(_Renderable(
        cam.depth(P3(px, 0, pz)),
        () => _drawPole(canvas, cam, px, pz),
      ));
    }
    for (final tz in const [14.0, 30.0, 46.0]) {
      final tx = engine.scene.startX + (tz == 30.0 ? 11.8 : -10.6);
      items.add(_Renderable(
        cam.depth(P3(tx, 0, tz)),
        () => _drawTree(canvas, cam, tx, tz, tz),
      ));
    }
    // 路侧护栏与路牌，增强道路的真实纵深
    if (engine.scene.id != 'garage') {
      final gx = engine.scene.startX - 5.1;
      for (final gz in const [0.0, 8.0, 16.0, 24.0, 32.0, 40.0, 48.0]) {
        items.add(_Renderable(
          cam.depth(P3(gx, 0, gz + 2)),
          () => _drawGuardrailSegment(canvas, cam, gx, gz),
        ));
      }
      final sx = engine.scene.startX + 5.4;
      items.add(_Renderable(
        cam.depth(P3(sx, 0, 16)),
        () => _drawRoadSign(canvas, cam, sx, 16),
      ));
    }
    items.sort((a, b) => b.depth.compareTo(a.depth));
    for (final item in items) {
      item.paint();
    }

    canvas.restore();

    _drawAtmosphere(canvas, size, horizon, chase: chase);
    _drawVignette(canvas, size);
    if (!chase) _paintCockpit(canvas, size);
  }

  /// 优先使用车型自带的真实座舱图：挡风玻璃区域为透明，
  /// 场景（道路、天空、雨刷外的世界）会从玻璃中透出来。
  void _paintCockpit(Canvas canvas, Size size) {
    final image = carSprites?.cockpit;
    if (image == null) {
      _drawCockpit(canvas, size);
      return;
    }
    final iw = image.width.toDouble();
    final ih = image.height.toDouble();
    if (iw <= 0 || ih <= 0) return;
    final scale = size.height / ih;
    final width = iw * scale;
    final dst = Rect.fromLTWH(
      (size.width - width) / 2,
      -size.height * .13,
      width,
      size.height,
    );
    canvas.drawImageRect(
      image,
      Rect.fromLTWH(0, 0, iw, ih),
      dst,
      Paint()..filterQuality = FilterQuality.high,
    );
  }

  /// 统一的光照与空气层：暖色阳光、冷色阴影、地平线薄雾和轻微镜头光晕。
  void _drawAtmosphere(Canvas canvas, Size size, double horizon,
      {required bool chase}) {
    final rect = Offset.zero & size;
    // 右上方暖阳，左下方偏冷，避免整幅画面像平面贴图
    canvas.drawRect(
      rect,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(.72, -.92),
          radius: 1.15,
          colors: [
            const Color(0xFFFFE2A3).withOpacity(chase ? .10 : .15),
            const Color(0xFFFFE2A3).withOpacity(.035),
            Colors.transparent,
          ],
          stops: const [0, .42, 1],
        ).createShader(rect),
    );
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment(-.9, -.2),
          end: Alignment(.8, .9),
          colors: [Color(0x22142C45), Color(0x00142C45)],
        ).createShader(rect),
    );

    // 地平线薄雾，让远处建筑、树木与路面有空气透视
    final hazeTop =
        (horizon - size.height * .08).clamp(0.0, size.height).toDouble();
    final hazeBottom =
        (horizon + size.height * .18).clamp(0.0, size.height).toDouble();
    if (hazeBottom > hazeTop) {
      final haze = Rect.fromLTRB(0, hazeTop, size.width, hazeBottom);
      canvas.drawRect(
        haze,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0x00DDEBF0), Color(0x66DDEBF0), Color(0x00DDEBF0)],
            stops: [0, .45, 1],
          ).createShader(haze),
      );
    }

    // 柔和光束，只在高光区域出现，不遮挡仪表与标线
    final sun = Offset(size.width * .74, horizon * .42);
    for (var i = 0; i < 4; i++) {
      final spread = size.width * (.08 + i * .035);
      final beam = Path()
        ..moveTo(sun.dx - spread, 0)
        ..lineTo(sun.dx + spread, 0)
        ..lineTo(sun.dx + spread * .22, horizon)
        ..lineTo(sun.dx - spread * .22, horizon)
        ..close();
      canvas.drawPath(
          beam, Paint()..color = const Color(0xFFFFF1C8).withOpacity(.018));
    }
    for (final f in const [1.2, 2.1, 3.4]) {
      canvas.drawCircle(
        sun + Offset(size.width * .05 * f, size.height * .035 * f),
        size.height * .006 * f,
        Paint()..color = const Color(0xFFFFF2CC).withOpacity(.12),
      );
    }

    // 轻微色阶：暗部偏蓝，高光偏暖
    canvas.drawRect(
      rect,
      Paint()
        ..blendMode = BlendMode.softLight
        ..shader = const LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [Color(0x33FFD9A0), Color(0x00000000), Color(0x3313263D)],
          stops: [0, .55, 1],
        ).createShader(rect),
    );
  }

  /// 将等距柱状 360° 环境图按当前相机姿态重投影，转到任何方向都能看到真实驾校环境。
  void _drawPanorama(Canvas canvas, Size size, SimCamera cam) {
    final image = sceneArt?.panorama;
    if (image == null) return;
    final iw = image.width.toDouble();
    final ih = image.height.toDouble();
    if (iw <= 0 || ih <= 0) return;

    const cols = 48;
    const rows = 20;
    final positions = Float32List((cols + 1) * (rows + 1) * 2);
    final texCoords = Float32List((cols + 1) * (rows + 1) * 2);
    var pi = 0;
    for (var row = 0; row <= rows; row++) {
      final sy = size.height * row / rows;
      for (var col = 0; col <= cols; col++) {
        final sx = size.width * col / cols;
        final camX = (sx - cam.center.dx) / cam.focal;
        final camY = -(sy - cam.center.dy) / cam.focal;
        const camZ = 1.0;
        final dy = camY * math.cos(cam.pitch) - camZ * math.sin(cam.pitch);
        final fz = camY * math.sin(cam.pitch) + camZ * math.cos(cam.pitch);
        final dx = camX * math.cos(cam.yaw) + fz * math.sin(cam.yaw);
        final dz = -camX * math.sin(cam.yaw) + fz * math.cos(cam.yaw);
        final len = math.sqrt(dx * dx + dy * dy + dz * dz);
        if (len <= 0) continue;
        final nx = dx / len, ny = dy / len, nz = dz / len;
        final yaw = math.atan2(nx, nz);
        final pitch = math.asin(ny.clamp(-1.0, 1.0));
        var u = .5 + yaw / (2 * math.pi);
        u = u - u.floorToDouble();
        final v = (.5 - pitch / math.pi).clamp(0.0, 1.0);
        positions[pi] = sx;
        positions[pi + 1] = sy;
        texCoords[pi] = u * iw;
        texCoords[pi + 1] = v * ih;
        pi += 2;
      }
    }
    final indices = <int>[];
    for (var row = 0; row < rows; row++) {
      for (var col = 0; col < cols; col++) {
        final a = row * (cols + 1) + col;
        final b = a + 1;
        final c = a + cols + 1;
        final d = c + 1;
        indices.addAll([a, c, b, b, c, d]);
      }
    }
    final vertices = ui.Vertices.raw(
      ui.VertexMode.triangles,
      positions,
      textureCoordinates: texCoords,
      indices: Uint16List.fromList(indices),
    );
    final matrix = Float64List.fromList(<double>[
      1,
      0,
      0,
      0,
      0,
      1,
      0,
      0,
      0,
      0,
      1,
      0,
      0,
      0,
      0,
      1,
    ]);
    canvas.drawVertices(
      vertices,
      BlendMode.srcOver,
      Paint()
        ..filterQuality = FilterQuality.high
        ..colorFilter =
            ColorFilter.mode(const Color(0xFAFFFFFF), BlendMode.modulate)
        ..shader = ui.ImageShader(
          image,
          TileMode.repeated,
          TileMode.clamp,
          matrix,
        ),
    );
    vertices.dispose();
  }

  void _drawSceneTopBackdrop(Canvas canvas, Size size) {
    final image = sceneArt?.top;
    if (image == null) return;
    final iw = image.width.toDouble();
    final ih = image.height.toDouble();
    if (iw <= 0 || ih <= 0) return;
    final srcAspect = iw / ih;
    final dstAspect = size.width / size.height;
    Rect src;
    if (srcAspect > dstAspect) {
      final sw = ih * dstAspect;
      src = Rect.fromLTWH((iw - sw) / 2, 0, sw, ih);
    } else {
      final sh = iw / dstAspect;
      src = Rect.fromLTWH(0, (ih - sh) / 2, iw, sh);
    }
    canvas.drawImageRect(
      image,
      src,
      Offset.zero & size,
      Paint()
        ..filterQuality = FilterQuality.high
        ..colorFilter =
            ColorFilter.mode(const Color(0xE6FFFFFF), BlendMode.modulate),
    );
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0x5C071016),
    );
  }

  void _drawVignette(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(0, 0, size.width, size.height);
    canvas.drawRect(
      rect,
      Paint()
        ..shader = RadialGradient(
          radius: .95,
          colors: [Colors.transparent, Colors.black.withOpacity(.38)],
          stops: const [.58, 1],
        ).createShader(rect),
    );
  }

  void _drawPole(Canvas canvas, SimCamera cam, double x, double z) {
    final base = cam.project(P3(x, 0, z));
    final top = cam.project(P3(x, 4.6, z));
    if (base == null || top == null) return;
    final d = math.max(cam.depth(P3(x, 0, z)), .8);
    final width = (5.5 * 260 / d).clamp(.9, 4.5).toDouble();
    final baseShadow = Rect.fromCenter(
        center: base + Offset(width * 2.4, width * 1.1),
        width: width * 7.0,
        height: width * 2.2);
    canvas.drawOval(
      baseShadow,
      Paint()
        ..shader = RadialGradient(colors: [
          Colors.black.withOpacity(.24),
          Colors.black.withOpacity(0),
        ]).createShader(baseShadow),
    );
    canvas.drawOval(
      Rect.fromCenter(center: base, width: width * 3.0, height: width * 1.3),
      Paint()..color = const Color(0xFF686F70),
    );
    canvas.drawLine(
      base,
      top,
      Paint()
        ..color = const Color(0xFF2E3A42)
        ..strokeWidth = width,
    );
    canvas.drawLine(
      base + Offset(-width * .28, 0),
      top + Offset(-width * .28, 0),
      Paint()
        ..color = Colors.white.withOpacity(.09)
        ..strokeWidth = math.max(.6, width * .22),
    );
    // 路灯横臂朝场地内侧伸出
    final dir = x < engine.scene.startX ? 1.0 : -1.0;
    final armEnd = cam.project(P3(x + dir * 1.45, 4.92, z));
    if (armEnd == null) return;
    canvas.drawLine(
      top,
      armEnd,
      Paint()
        ..color = const Color(0xFF39454D)
        ..strokeWidth = width * .62
        ..strokeCap = StrokeCap.round,
    );
    final lampW = (26 * 260 / d).clamp(2.0, 18.0).toDouble();
    final lamp = Rect.fromCenter(
        center: armEnd + Offset(0, lampW * .28),
        width: lampW * 1.5,
        height: lampW * .62);
    canvas.drawRRect(
      RRect.fromRectAndRadius(lamp, Radius.circular(lampW * .3)),
      Paint()..color = const Color(0xFF4A565E),
    );
    canvas.drawOval(
      Rect.fromCenter(
          center: armEnd + Offset(0, lampW * .5),
          width: lampW * 1.15,
          height: lampW * .34),
      Paint()..color = const Color(0xFFFFF1C4).withOpacity(.9),
    );
    canvas.drawCircle(
      armEnd + Offset(0, lampW * .5),
      lampW * 1.9,
      Paint()
        ..color = const Color(0xFFFFE6A8).withOpacity(.16)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, lampW),
    );
  }

  void _drawTree(
      Canvas canvas, SimCamera cam, double x, double z, double seed) {
    final base = cam.project(P3(x, 0, z));
    final mid = cam.project(P3(x, 2.4, z));
    if (base == null || mid == null) return;
    final d = math.max(cam.depth(P3(x, 0, z)), .8);
    final r = (26 * 260 / d).clamp(3.0, 26.0).toDouble();
    // 树冠投影
    final shadow = Rect.fromCenter(
        center: base + Offset(r * .72, r * .12),
        width: r * 2.7,
        height: r * .92);
    canvas.drawOval(
      shadow,
      Paint()
        ..shader = RadialGradient(colors: [
          Colors.black.withOpacity(.28),
          Colors.black.withOpacity(0),
        ]).createShader(shadow),
    );
    // 树干与分叉
    canvas.drawLine(
      base,
      mid,
      Paint()
        ..color = const Color(0xFF4A3929)
        ..strokeWidth = (5.2 * 260 / d).clamp(1.0, 4.8).toDouble()
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawLine(
      mid + Offset(0, r * .12),
      mid + Offset(-r * .55, -r * .42),
      Paint()
        ..color = const Color(0xFF3C2E22)
        ..strokeWidth = math.max(1, (2.4 * 260 / d).toDouble()),
    );
    canvas.drawLine(
      mid + Offset(0, r * .08),
      mid + Offset(r * .58, -r * .48),
      Paint()
        ..color = const Color(0xFF3C2E22)
        ..strokeWidth = math.max(1, (2.2 * 260 / d).toDouble()),
    );
    final tone = (seed % 3) == 0 ? 0.35 : ((seed % 3) == 1 ? 0.6 : 0.85);
    final dark =
        Color.lerp(const Color(0xFF1F3828), const Color(0xFF31533C), tone)!;
    final light =
        Color.lerp(const Color(0xFF5E8A68), const Color(0xFF8AA978), 1 - tone)!;
    // 暗部树冠
    canvas.drawCircle(
        mid + Offset(-r * .62, -r * .10), r * .74, Paint()..color = dark);
    canvas.drawCircle(
        mid + Offset(r * .64, -r * .12), r * .72, Paint()..color = dark);
    canvas.drawCircle(mid + Offset(0, -r * .60), r, Paint()..color = dark);
    // 受光面与叶簇
    canvas.drawCircle(mid + Offset(-r * .30, -r * .72), r * .58,
        Paint()..color = light.withOpacity(.72));
    canvas.drawCircle(mid + Offset(r * .34, -r * .54), r * .42,
        Paint()..color = light.withOpacity(.52));
    final rnd = math.Random(seed.toInt() * 97 + 11);
    for (var i = 0; i < 7; i++) {
      final a = rnd.nextDouble() * math.pi * 2;
      final rr = r * (.22 + rnd.nextDouble() * .62);
      final p =
          mid + Offset(math.cos(a) * rr, -r * .5 + math.sin(a) * rr * .58);
      canvas.drawCircle(p, r * (.11 + rnd.nextDouble() * .10),
          Paint()..color = light.withOpacity(.20 + rnd.nextDouble() * .14));
    }
  }

  /// 路侧波形护栏
  void _drawGuardrailSegment(Canvas canvas, SimCamera cam, double x, double z) {
    final base = cam.project(P3(x, 0, z));
    final top = cam.project(P3(x, .72, z));
    final railA = cam.project(P3(x, .60, z));
    final railB = cam.project(P3(x, .60, z + 8));
    final d = math.max(cam.depth(P3(x, 0, z + 3)), .8);
    if (base != null && top != null) {
      canvas.drawLine(
        base,
        top,
        Paint()
          ..color = const Color(0xFF2F3A41)
          ..strokeWidth = (3.2 * 260 / d).clamp(.8, 4.5).toDouble(),
      );
    }
    if (railA != null && railB != null) {
      canvas.drawLine(
        railA,
        railB,
        Paint()
          ..color = const Color(0xFF87939A)
          ..strokeWidth = (4.2 * 260 / d).clamp(1.0, 5.0).toDouble()
          ..strokeCap = StrokeCap.round,
      );
      canvas.drawLine(
        railA + const Offset(0, -1),
        railB + const Offset(0, -1),
        Paint()
          ..color = Colors.white.withOpacity(.22)
          ..strokeWidth = 1,
      );
    }
  }

  /// 蓝色指路牌
  void _drawRoadSign(Canvas canvas, SimCamera cam, double x, double z) {
    final base = cam.project(P3(x, 0, z));
    final top = cam.project(P3(x, 2.3, z));
    if (base == null || top == null) return;
    final d = math.max(cam.depth(P3(x, 0, z)), .8);
    canvas.drawLine(
      base,
      top,
      Paint()
        ..color = const Color(0xFF3E4A52)
        ..strokeWidth = (3.0 * 260 / d).clamp(.8, 4.0).toDouble(),
    );
    final wpx = (.95 * 480 / d).clamp(12.0, 52.0).toDouble();
    final hpx = wpx * .72;
    final rect = Rect.fromCenter(
        center: top + Offset(0, -hpx * .58), width: wpx, height: hpx);
    final rr = RRect.fromRectAndRadius(rect, Radius.circular(wpx * .12));
    canvas.drawRRect(rr, Paint()..color = const Color(0xFF1C5F92));
    canvas.drawRRect(
      rr,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = Colors.white.withOpacity(.85),
    );
    final cy = rect.center.dy;
    final arrow = Paint()
      ..color = Colors.white
      ..strokeWidth = wpx * .10
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(rect.left + wpx * .18, cy),
        Offset(rect.right - wpx * .26, cy), arrow);
    final head = Path()
      ..moveTo(rect.right - wpx * .24, cy - wpx * .14)
      ..lineTo(rect.right - wpx * .09, cy)
      ..lineTo(rect.right - wpx * .24, cy + wpx * .14);
    canvas.drawPath(head, arrow);
  }

  void _drawSky(Canvas canvas, Size size, double horizon) {
    final h = math.max(1.0, horizon);
    final rect = Rect.fromLTWH(0, 0, size.width, h);
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF2F6FA6), Color(0xFF7FB2D4), Color(0xFFD8EAF3)],
          stops: [0, .55, 1],
        ).createShader(rect),
    );
    // 午后阳光的柔和散射
    final glow = Paint()
      ..shader = RadialGradient(colors: [
        const Color(0xFFFFF0CC).withOpacity(.30),
        const Color(0xFFFFF0CC).withOpacity(0),
      ]).createShader(Rect.fromCircle(
          center: Offset(size.width * .74, horizon * .42),
          radius: size.height * .6));
    canvas.drawRect(rect, glow);

    // 低空云层，增加天空层次
    final rnd = math.Random(engine.scene.id.hashCode);
    for (var i = 0; i < 6; i++) {
      final cx = size.width * (.08 + rnd.nextDouble() * .84);
      final cy = h * (.10 + rnd.nextDouble() * .42);
      final cw = size.width * (.10 + rnd.nextDouble() * .16);
      final ch = cw * .15;
      final cloudRect =
          Rect.fromCenter(center: Offset(cx, cy), width: cw, height: ch);
      canvas.drawOval(
        cloudRect,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.white.withOpacity(.55),
              Colors.white.withOpacity(.02)
            ],
          ).createShader(cloudRect),
      );
    }
    // 太阳
    canvas.drawCircle(
      Offset(size.width * .74, horizon * .42),
      size.height * .045,
      Paint()
        ..shader = RadialGradient(colors: [
          const Color(0xFFFFF6DD).withOpacity(.85),
          const Color(0xFFFFF6DD).withOpacity(0),
        ]).createShader(Rect.fromCircle(
            center: Offset(size.width * .74, horizon * .42),
            radius: size.height * .045)),
    );
  }

  void _drawSkyline(Canvas canvas, Size size, double horizon) {
    var seed = 17;
    for (final unit in engine.scene.id.codeUnits) {
      seed = seed * 31 + unit;
    }
    final rnd = math.Random(seed);
    final base = horizon + 2;
    var x = -12.0;
    while (x < size.width + 12) {
      final bw = 22.0 + rnd.nextDouble() * 46;
      final bh = 10.0 + rnd.nextDouble() * 54;
      final rect = Rect.fromLTWH(x, base - bh, bw, bh);
      canvas.drawRect(
          rect, Paint()..color = const Color(0xFF8C9A96).withOpacity(.94));
      // 零星窗户灯光
      for (var wy = rect.top + 5; wy < base - 4; wy += 7) {
        for (var wx = rect.left + 4; wx < rect.right - 3; wx += 6) {
          if (rnd.nextDouble() > .84) {
            canvas.drawRect(
              Rect.fromLTWH(wx, wy, 2.2, 3),
              Paint()..color = const Color(0xFF4F6B7A).withOpacity(.38),
            );
          }
        }
      }
      x += bw + 2 + rnd.nextDouble() * 10;
    }
    // 地平线雾化
    final fogTop = math.max(0.0, horizon - 18);
    final fogRect = Rect.fromLTWH(0, fogTop, size.width, 26);
    canvas.drawRect(
      fogRect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0x00D8EAF3), Color(0xB3D8EAF3)],
        ).createShader(fogRect),
    );
  }

  void _drawGround(Canvas canvas, Size size, double horizon) {
    final top = math.max(0.0, horizon);
    final height = math.max(1.0, size.height - top);
    final rect = Rect.fromLTWH(0, top, size.width, height);
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFA6ADA9), Color(0xFF949B97), Color(0xFF818885)],
          stops: [0, .35, 1],
        ).createShader(rect),
    );
  }

  /// 沥青纹理：修补块、颗粒、车辙
  void _drawAsphalt(Canvas canvas, Size size, double horizon, SimCamera cam) {
    final top = math.max(0.0, horizon);
    final rect = Rect.fromLTWH(0, top, size.width, size.height - top);
    if (rect.height <= 0) return;
    canvas.save();
    canvas.clipRect(rect);
    final rnd = math.Random(11);

    // 水泥板块伸缩缝，让场地不再是整块灰面
    final joint = Paint()..color = Colors.black.withOpacity(.10);
    for (var z = -12.0; z <= 72; z += 6) {
      final a = cam.project(P3(engine.scene.startX - 10.5, .008, z));
      final b = cam.project(P3(engine.scene.startX + 10.5, .008, z));
      if (a == null || b == null) continue;
      final d = cam.depth(P3(engine.scene.startX, 0, z));
      joint.strokeWidth =
          (.07 * 480 / math.max(d, .8)).clamp(.5, 3.0).toDouble();
      canvas.drawLine(a, b, joint);
    }

    for (var i = 0; i < 6; i++) {
      final cx = rnd.nextDouble() * size.width;
      final cy = top + rect.height * (.16 + rnd.nextDouble() * .72);
      final pw = size.width * (.10 + rnd.nextDouble() * .22);
      final ph = 6 + rnd.nextDouble() * 20;
      final path = Path()
        ..moveTo(cx - pw / 2, cy - ph / 2)
        ..lineTo(cx + pw / 2 + 5, cy - ph / 2 + 2)
        ..lineTo(cx + pw / 2, cy + ph / 2)
        ..lineTo(cx - pw / 2 - 3, cy + ph / 2 - 1)
        ..close();
      canvas.drawPath(
          path,
          Paint()
            ..color =
                (i.isEven ? Colors.black : Colors.white).withOpacity(.05));
    }

    final speck = Paint();
    for (var i = 0; i < 460; i++) {
      final px = rnd.nextDouble() * size.width;
      final py = top + math.pow(rnd.nextDouble(), .55).toDouble() * rect.height;
      final r = .5 + rnd.nextDouble() * 1.6;
      speck.color = (rnd.nextDouble() > .45 ? Colors.white : Colors.black)
          .withOpacity(.02 + rnd.nextDouble() * .055);
      canvas.drawCircle(Offset(px, py), r, speck);
    }

    // 车辙带（世界坐标，随透视收敛）
    for (final dx in const [-.86, .86]) {
      final paint = Paint()
        ..color = Colors.black.withOpacity(.16)
        ..strokeCap = StrokeCap.round;
      for (var z = -8.0; z < 58; z += 4) {
        final a = cam.project(P3(engine.scene.startX + dx, .015, z));
        final b = cam.project(P3(engine.scene.startX + dx, .015, z + 4));
        if (a == null || b == null) continue;
        final d = cam.depth(P3(engine.scene.startX + dx, 0, z + 2));
        paint.strokeWidth =
            (.56 * 480 / math.max(d, .6)).clamp(.8, 18.0).toDouble();
        canvas.drawLine(a, b, paint);
      }
    }

    // 井盖与路面裂缝，打破沥青的单调感
    for (final mz in const [11.0, 28.0, 47.0]) {
      final center = cam.project(P3(engine.scene.startX + .55, .02, mz));
      if (center == null) continue;
      final d = cam.depth(P3(engine.scene.startX + .55, 0, mz));
      final r = (.32 * 480 / math.max(d, .8)).clamp(1.5, 14.0).toDouble();
      canvas.drawCircle(
          center, r, Paint()..color = Colors.black.withOpacity(.20));
      canvas.drawCircle(
        center,
        r * .78,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = Colors.white.withOpacity(.06),
      );
    }
    // 世界坐标裂缝：从近景一直延伸到远处，随透视自然收敛
    final crackPaint = Paint()
      ..color = Colors.black.withOpacity(.13)
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 22; i++) {
      var px = engine.scene.startX - 8.2 + rnd.nextDouble() * 16.4;
      var pz = -6.0 + rnd.nextDouble() * 62.0;
      for (var j = 0; j < 4; j++) {
        final nx = px + (rnd.nextDouble() - .5) * .75;
        final nz = pz + .55 + rnd.nextDouble() * .9;
        final a = cam.project(P3(px, .016, pz));
        final b = cam.project(P3(nx, .016, nz));
        if (a != null && b != null) {
          final d = math.max(cam.depth(P3(px, 0, pz)), .7);
          crackPaint.strokeWidth = (.035 * 480 / d).clamp(.45, 2.2).toDouble();
          canvas.drawLine(a, b, crackPaint);
        }
        px = nx;
        pz = nz;
      }
    }

    // 旧补丁与积水反光
    for (var i = 0; i < 5; i++) {
      final px = engine.scene.startX - 7.2 + rnd.nextDouble() * 14.4;
      final pz = 2.0 + rnd.nextDouble() * 47.0;
      final c = cam.project(P3(px, .018, pz));
      if (c == null) continue;
      final d = math.max(cam.depth(P3(px, 0, pz)), .8);
      final r = ((.55 + rnd.nextDouble() * .45) * 480 / d)
          .clamp(3.0, 34.0)
          .toDouble();
      final rr = Rect.fromCenter(center: c, width: r * 1.7, height: r * .82);
      canvas.drawOval(
        rr,
        Paint()
          ..shader = RadialGradient(
            colors: [
              const Color(0xFFB7D5E5).withOpacity(i.isEven ? .12 : .06),
              const Color(0xFF6C8794).withOpacity(0),
            ],
          ).createShader(rr),
      );
      canvas.drawOval(
        rr,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = Colors.white.withOpacity(.035),
      );
    }

    // 路缘排水沟格栅
    for (final side in const [-1.0, 1.0]) {
      for (final gz in const [7.0, 19.0, 31.0, 43.0, 55.0]) {
        final x = engine.scene.startX + side * 8.7;
        final pts = [
          cam.project(P3(x - .38, .025, gz - .65)),
          cam.project(P3(x + .38, .025, gz - .65)),
          cam.project(P3(x + .38, .025, gz + .65)),
          cam.project(P3(x - .38, .025, gz + .65)),
        ];
        if (pts.any((p) => p == null)) continue;
        final path = Path()..addPolygon(pts.cast<Offset>(), true);
        canvas.drawPath(
            path, Paint()..color = const Color(0xFF363E43).withOpacity(.72));
        for (var k = -2; k <= 2; k++) {
          final a = cam.project(P3(x - .31, .026, gz + k * .17));
          final b = cam.project(P3(x + .31, .026, gz + k * .17));
          if (a != null && b != null) {
            canvas.drawLine(
              a,
              b,
              Paint()
                ..color = Colors.black.withOpacity(.38)
                ..strokeWidth = 1,
            );
          }
        }
      }
    }

    // 阳光在路面的暖色反射带
    final sunBand = Rect.fromLTWH(0, top, size.width, rect.height);
    canvas.drawRect(
      sunBand,
      Paint()
        ..blendMode = BlendMode.softLight
        ..shader = const LinearGradient(
          begin: Alignment(.83, -.1),
          end: Alignment(-.2, 1),
          colors: [Color(0x33FFD995), Color(0x00000000)],
        ).createShader(sunBand),
    );

    canvas.restore();
  }

  /// 夜间大灯在路面上的光锥（远光更宽更亮，雾灯偏黄）
  void _drawHeadlightBeam(Canvas canvas, SimCamera cam) {
    final high = engine.lights == LightMode.high;
    final fog = engine.fogLight;
    final color = fog ? const Color(0xFFFFC85A) : const Color(0xFFFFEDB8);
    final s = math.sin(engine.heading), c = math.cos(engine.heading);
    P3 g(double lx, double lz) =>
        P3(engine.x + c * lx + s * lz, .018, engine.z - s * lx + c * lz);
    void beam(
        double nearW, double farW, double nearZ, double farZ, double opacity) {
      final pts = [
        cam.project(g(-nearW, nearZ)),
        cam.project(g(nearW, nearZ)),
        cam.project(g(farW, farZ)),
        cam.project(g(-farW, farZ)),
      ];
      if (pts.any((e) => e == null)) return;
      canvas.drawPath(
        Path()..addPolygon(pts.cast<Offset>(), true),
        Paint()..color = color.withOpacity(opacity),
      );
    }

    beam(.75, high ? 3.4 : 2.4, 2.1, high ? 26 : 20, high ? .16 : .11);
    beam(.45, high ? 1.8 : 1.2, 2.2, 14, high ? .18 : .13);
    if (fog) beam(1.3, 3.9, 1.6, 12, .10);
  }

  void _drawRoadArrow(Canvas canvas, SimCamera cam, double cx, double cz) {
    final pts = <P3>[
      P3(cx - .16, .02, cz),
      P3(cx + .16, .02, cz),
      P3(cx + .16, .02, cz + 2.0),
      P3(cx + .5, .02, cz + 2.0),
      P3(cx, .02, cz + 2.9),
      P3(cx - .5, .02, cz + 2.0),
      P3(cx - .16, .02, cz + 2.0),
    ];
    _poly(canvas, cam, pts, Colors.white.withOpacity(.30));
  }

  /// 车内座舱：车顶、A 柱、内后视镜、仪表台与中控屏
  void _drawCockpit(Canvas canvas, Size size) {
    final w = size.width, h = size.height;

    final roof = Path()
      ..moveTo(0, 0)
      ..lineTo(w, 0)
      ..lineTo(w, h * .07)
      ..quadraticBezierTo(w * .5, h * .125, 0, h * .07)
      ..close();
    canvas.drawPath(
      roof,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF080B0E), Color(0xFF1C242B)],
        ).createShader(Rect.fromLTWH(0, 0, w, h * .14)),
    );

    final pillarPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF202930), Color(0xFF0C1115)],
      ).createShader(Rect.fromLTWH(0, 0, w, h * .8));
    final leftPillar = Path()
      ..moveTo(0, h * .045)
      ..lineTo(w * .085, h * .075)
      ..lineTo(w * .048, h * .74)
      ..lineTo(0, h * .70)
      ..close();
    final rightPillar = Path()
      ..moveTo(w, h * .045)
      ..lineTo(w * .915, h * .075)
      ..lineTo(w * .952, h * .74)
      ..lineTo(w, h * .70)
      ..close();
    canvas.drawPath(leftPillar, pillarPaint);
    canvas.drawPath(rightPillar, pillarPaint);

    // 内后视镜
    final mirrorOuter = RRect.fromRectAndRadius(
      Rect.fromCenter(
          center: Offset(w * .5, h * .105), width: w * .24, height: h * .052),
      Radius.circular(h * .012),
    );
    canvas.drawRRect(mirrorOuter, Paint()..color = const Color(0xFF0B1014));
    final mirrorInner = RRect.fromRectAndRadius(
      Rect.fromCenter(
          center: Offset(w * .5, h * .105), width: w * .225, height: h * .038),
      Radius.circular(h * .008),
    );
    canvas.drawRRect(
      mirrorInner,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF2A3742), Color(0xFF141C23)],
        ).createShader(mirrorInner.outerRect),
    );

    // 挡风玻璃反光
    final glare = Path()
      ..moveTo(w * .20, h * .13)
      ..lineTo(w * .36, h * .13)
      ..lineTo(w * .12, h * .56)
      ..lineTo(w * .03, h * .56)
      ..close();
    canvas.drawPath(glare, Paint()..color = Colors.white.withOpacity(.035));

    // 引擎盖与雨刷：第一视角也能明显看到自己的车
    final hood = Path()
      ..moveTo(w * .07, h * .735)
      ..quadraticBezierTo(w * .5, h * .645, w * .93, h * .735)
      ..lineTo(w, h * .77)
      ..lineTo(0, h * .77)
      ..close();
    canvas.drawPath(
      hood,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF414C55), Color(0xFF171D22)],
        ).createShader(Rect.fromLTWH(0, h * .64, w, h * .14)),
    );
    // 引擎盖中线高光
    final hoodEdge = Path()
      ..moveTo(w * .07, h * .735)
      ..quadraticBezierTo(w * .5, h * .645, w * .93, h * .735);
    canvas.drawPath(
      hoodEdge,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = Colors.white.withOpacity(.16),
    );
    final wiper = Paint()
      ..color = Colors.black.withOpacity(.62)
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round;
    final sweep = engine.wiper != WiperMode.off
        ? (math.sin(engine.wiperPhase * math.pi * 2) + 1) / 2
        : 0.0;
    for (final pivotX in const [.29, .57]) {
      final pivot = Offset(w * pivotX, h * .742);
      final angle =
          engine.wiper != WiperMode.off ? (-1.08 + sweep * .82) : -.22;
      final len = w * .215;
      final tip = pivot + Offset(math.cos(angle) * len, math.sin(angle) * len);
      canvas.drawLine(pivot, tip, wiper);
    }

    // 仪表台
    final dash = Path()
      ..moveTo(0, h * .77)
      ..quadraticBezierTo(w * .5, h * .745, w, h * .77)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(
      dash,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF242C33), Color(0xFF0E1317)],
        ).createShader(Rect.fromLTWH(0, h * .73, w, h * .27)),
    );
    final dashEdge = Path()
      ..moveTo(0, h * .77)
      ..quadraticBezierTo(w * .5, h * .745, w, h * .77);
    canvas.drawPath(
      dashEdge,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = C.amber.withOpacity(.32),
    );

    // 场景内方向盘：随转向实时旋转，顶部从仪表台上方露出
    // 横屏时按屏幕高度收敛，避免方向盘占满整个视野
    final wheelCenter = Offset(w * .5, h * .86);
    final wheelR = math.min(w * .30, h * .38);
    final steerAngle = engine.steer * 1.5;
    // 双手握点（随方向盘一起转动）
    Offset grip(double a) =>
        wheelCenter +
        Offset(math.cos(a + steerAngle), math.sin(a + steerAngle)) * wheelR;
    final leftGrip = grip(math.pi + .10);
    final rightGrip = grip(-.10);

    // 手臂先画，方向盘会遮住臂弯，形成从身体伸向方向盘的第一人称感觉
    final sleeve = Paint()
      ..color = const Color(0xFF1B242B)
      ..strokeWidth = wheelR * .40
      ..strokeCap = StrokeCap.round;
    final cuff = Paint()
      ..color = const Color(0xFF2B3841)
      ..strokeWidth = wheelR * .31
      ..strokeCap = StrokeCap.round;
    final leftShoulder = Offset(w * .18, h * 1.04);
    final rightShoulder = Offset(w * .82, h * 1.04);
    canvas.drawLine(leftShoulder, leftGrip, sleeve);
    canvas.drawLine(rightShoulder, rightGrip, sleeve);
    canvas.drawLine(
        leftGrip + Offset(-wheelR * .22, wheelR * .16), leftGrip, cuff);
    canvas.drawLine(
        rightGrip + Offset(wheelR * .22, wheelR * .16), rightGrip, cuff);

    canvas.save();
    canvas.translate(wheelCenter.dx, wheelCenter.dy);
    canvas.rotate(steerAngle);
    canvas.drawCircle(
      Offset.zero,
      wheelR,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = wheelR * .17
        ..color = const Color(0xFF10161A),
    );
    canvas.drawCircle(
      Offset.zero,
      wheelR,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = wheelR * .027
        ..color = Colors.white.withOpacity(.14),
    );
    // 缝线细节
    final stitch = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = Colors.white.withOpacity(.16);
    for (var i = 0; i < 22; i++) {
      final a = i / 22 * math.pi * 2;
      canvas.drawLine(
        Offset(math.cos(a), math.sin(a)) * (wheelR - wheelR * .065),
        Offset(math.cos(a), math.sin(a)) * (wheelR + wheelR * .065),
        stitch,
      );
    }
    final spoke = Paint()
      ..strokeWidth = wheelR * .085
      ..strokeCap = StrokeCap.round
      ..color = const Color(0xFF1D262D);
    canvas.drawLine(Offset.zero, Offset(0, -wheelR * .95), spoke);
    canvas.drawLine(Offset.zero, Offset(-wheelR * .82, wheelR * .46), spoke);
    canvas.drawLine(Offset.zero, Offset(wheelR * .82, wheelR * .46), spoke);
    canvas.drawCircle(
        Offset.zero, wheelR * .31, Paint()..color = const Color(0xFF2B353D));
    canvas.drawCircle(
      Offset.zero,
      wheelR * .28,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = C.amber.withOpacity(.45),
    );
    canvas.drawCircle(
        Offset.zero, wheelR * .16, Paint()..color = C.amber.withOpacity(.8));
    canvas.drawCircle(Offset.zero, wheelR * .07, Paint()..color = C.ink);
    canvas.restore();

    // 双手：手掌压在轮圈上，手指扣住内侧，随转向转动
    void drawHand(Offset p, bool left) {
      final skin = Paint()..color = const Color(0xFFD9A27E);
      final skinShade = Paint()
        ..color = const Color(0xFFB87E5C)
        ..strokeWidth = wheelR * .038
        ..strokeCap = StrokeCap.round;
      canvas.save();
      canvas.translate(p.dx, p.dy);
      canvas.rotate(steerAngle);
      // 手掌
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
              center: Offset(0, wheelR * .015),
              width: wheelR * .23,
              height: wheelR * .16),
          Radius.circular(wheelR * .08),
        ),
        skin,
      );
      // 四指扣住轮圈内侧
      for (var i = 0; i < 4; i++) {
        final fx = (i - 1.5) * wheelR * .052;
        canvas.drawLine(
          Offset(fx, -wheelR * .035),
          Offset(fx, -wheelR * .115),
          skinShade,
        );
      }
      // 拇指沿轮圈
      canvas.drawLine(
        Offset(-wheelR * .105, wheelR * .035),
        Offset(wheelR * .105, wheelR * .035),
        skinShade,
      );
      // 手腕高光
      canvas.drawCircle(
        Offset(left ? -wheelR * .02 : wheelR * .02, wheelR * .10),
        wheelR * .045,
        Paint()..color = const Color(0xFFE7B896).withOpacity(.55),
      );
      canvas.restore();
    }

    drawHand(leftGrip, true);
    drawHand(rightGrip, false);
  }

  void _drawSeg(Canvas canvas, SimCamera cam, Seg3 seg, Size size) {
    final d = (cam.depth(seg.a) + cam.depth(seg.b)) / 2;
    if (d < .5) return;
    final w = (seg.width * 480 / d).clamp(.7, 14.0);
    final paint = Paint()
      ..color = seg.color
          .withOpacity(seg.color.opacity.clamp(0.0, 1.0) * (d > 45 ? .45 : 1))
      ..strokeWidth = w
      ..strokeCap = StrokeCap.round;
    if (seg.dashed) {
      final a = seg.a, b = seg.b;
      final steps = 8;
      for (var i = 0; i < steps; i += 2) {
        final p1 = P3(
            a.x + (b.x - a.x) * i / steps, a.y, a.z + (b.z - a.z) * i / steps);
        final p2 = P3(a.x + (b.x - a.x) * (i + 1) / steps, a.y,
            a.z + (b.z - a.z) * (i + 1) / steps);
        final s1 = cam.project(p1), s2 = cam.project(p2);
        if (s1 != null && s2 != null) {
          if (seg.boundary) {
            canvas.drawLine(
              s1,
              s2,
              Paint()
                ..color = Colors.black.withOpacity(.18)
                ..strokeWidth = w * 1.8
                ..strokeCap = StrokeCap.round,
            );
          }
          canvas.drawLine(s1, s2, paint);
        }
      }
      return;
    }
    final s1 = cam.project(seg.a), s2 = cam.project(seg.b);
    if (s1 != null && s2 != null) {
      if (seg.boundary) {
        canvas.drawLine(
          s1,
          s2,
          Paint()
            ..color = Colors.black.withOpacity(.18)
            ..strokeWidth = w * 1.8
            ..strokeCap = StrokeCap.round,
        );
      }
      canvas.drawLine(s1, s2, paint);
    }
  }

  void _drawZone(Canvas canvas, SimCamera cam, Zone3 zone) {
    final pts = [
      P3(zone.x1, .02, zone.z1),
      P3(zone.x2, .02, zone.z1),
      P3(zone.x2, .02, zone.z2),
      P3(zone.x1, .02, zone.z2),
    ];
    final projected = pts.map(cam.project).toList();
    if (projected.any((e) => e == null)) return;
    final path = Path()..addPolygon(projected.cast<Offset>(), true);
    canvas.drawPath(
        path, Paint()..color = zone.color.withOpacity(zone.target ? .14 : .06));
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = zone.color.withOpacity(zone.target ? .85 : .35),
    );
  }

  void _drawCrate(Canvas canvas, SimCamera cam, Crate3 c) {
    final hw = c.w / 2, hd = c.d / 2;
    final bottom = [
      P3(c.x - hw, 0, c.z - hd),
      P3(c.x + hw, 0, c.z - hd),
      P3(c.x + hw, 0, c.z + hd),
      P3(c.x - hw, 0, c.z + hd),
    ];
    final top = bottom.map((p) => P3(p.x, c.h, p.z)).toList();
    final faces = <List<P3>>[
      [bottom[0], bottom[1], top[1], top[0]],
      [bottom[1], bottom[2], top[2], top[1]],
      [bottom[2], bottom[3], top[3], top[2]],
      [bottom[3], bottom[0], top[0], top[3]],
      [top[0], top[1], top[2], top[3]],
    ];
    final sorted = faces.toList()
      ..sort((a, b) {
        final da = a.map(cam.depth).reduce((x, y) => x + y) / a.length;
        final db = b.map(cam.depth).reduce((x, y) => x + y) / b.length;
        return db.compareTo(da);
      });
    for (final face in sorted) {
      final pts = face.map(cam.project).toList();
      if (pts.any((e) => e == null)) continue;
      final path = Path()..addPolygon(pts.cast<Offset>(), true);
      canvas.drawPath(
        path,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [c.color.withOpacity(.95), c.color.withOpacity(.5)],
          ).createShader(path.getBounds()),
      );
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = Colors.black.withOpacity(.35),
      );
    }
  }

  /// 车外可见的整车模型：底盘、座舱玻璃、车轮、灯光与阴影
  void _drawCarSprite(Canvas canvas, SimCamera cam, SimCarSprites sprites) {
    final ground = cam.project(P3(engine.x, 0, engine.z));
    final center = cam.project(P3(engine.x, .58, engine.z));
    if (ground == null || center == null) return;

    final depth = math.max(cam.depth(P3(engine.x, .58, engine.z)), 1.0);
    final relative =
        ((cam.yaw - engine.heading + math.pi) % (2 * math.pi)) - math.pi;
    final image = relative > .18 && sprites.chaseLeft != null
        ? sprites.chaseLeft!
        : (relative < -.18 && sprites.chaseRight != null
            ? sprites.chaseRight!
            : sprites.chase);
    final screenW = cam.focal * sprites.widthMeters / depth;
    final screenH = screenW * image.height / image.width;
    final rect = Rect.fromLTWH(
      center.dx - screenW / 2,
      ground.dy + screenH * .02 - screenH,
      screenW,
      screenH,
    );
    // 接地阴影：车越大越虚，速度快时略微拉长
    final shadowRect = Rect.fromCenter(
      center: Offset(ground.dx, ground.dy + screenW * .015),
      width: screenW * (1.02 + engine.speed.abs() * .004),
      height: screenW * .24,
    );
    canvas.drawOval(
      shadowRect,
      Paint()
        ..shader = RadialGradient(colors: [
          Colors.black.withOpacity(.34),
          Colors.black.withOpacity(.0),
        ]).createShader(shadowRect),
    );

    // 低角度阳光的长投影与地面暖反光
    final castRect = Rect.fromCenter(
      center: Offset(ground.dx - screenW * .30, ground.dy + screenW * .025),
      width: screenW * 1.42,
      height: screenW * .30,
    );
    canvas.drawOval(
      castRect,
      Paint()
        ..shader = RadialGradient(colors: [
          Colors.black.withOpacity(.20),
          Colors.black.withOpacity(0),
        ]).createShader(castRect),
    );
    final bounceRect = Rect.fromCenter(
      center: Offset(ground.dx, ground.dy + screenW * .006),
      width: screenW * .92,
      height: screenW * .12,
    );
    canvas.drawOval(
      bounceRect,
      Paint()
        ..shader = RadialGradient(colors: [
          const Color(0xFFFFE2A8).withOpacity(.13),
          const Color(0xFFFFE2A8).withOpacity(0),
        ]).createShader(bounceRect),
    );

    // 车身姿态：侧倾 + 悬挂起伏 + 轻微俯仰
    canvas.save();
    final pivot = rect.center;
    canvas.translate(pivot.dx, pivot.dy + engine.bodyBob * 26);
    canvas.rotate(engine.bodyRoll);
    canvas.scale(1.0, 1.0 + engine.bodyPitch * .5);
    canvas.translate(-pivot.dx, -pivot.dy);
    canvas.saveLayer(rect.inflate(24), Paint());
    canvas.drawImageRect(
      image,
      Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
      rect,
      Paint()..filterQuality = FilterQuality.high,
    );
    // 阳光反射只落在车身像素上，让车漆、玻璃和棱线更有层次
    canvas.drawRect(
      rect,
      Paint()
        ..blendMode = BlendMode.srcATop
        ..shader = const LinearGradient(
          begin: Alignment(-.85, -.95),
          end: Alignment(.9, .85),
          colors: [
            Color(0x33FFF0C8),
            Color(0x00FFFFFF),
            Color(0x1A0E243D),
          ],
          stops: [0, .46, 1],
        ).createShader(rect),
    );
    canvas.restore();
    canvas.restore();
    _drawWheelContacts(canvas, cam, sprites);
    _drawDoorPanels(canvas, cam, sprites);
    _drawCarGlow(canvas, rect, sprites);
  }

  /// 四个车门按铰链角度向车外展开；只画靠近镜头的一侧，避免穿模。
  void _drawDoorPanels(Canvas canvas, SimCamera cam, SimCarSprites sprites) {
    final amounts = [
      engine.frontLeftDoor,
      engine.frontRightDoor,
      engine.rearLeftDoor,
      engine.rearRightDoor,
    ];
    if (amounts.every((a) => a < .02)) return;
    final sh = math.sin(engine.heading), ch = math.cos(engine.heading);
    P3 w(double lx, double ly, double lz) =>
        P3(engine.x + ch * lx + sh * lz, ly, engine.z - sh * lx + ch * lz);
    final carDepth = cam.depth(P3(engine.x, .6, engine.z));

    void panel(double side, bool front, double open) {
      if (open < .02) return;
      final halfW = sprites.widthMeters * .47;
      final hingeZ = (front ? 1 : -1) * sprites.lengthMeters * .13;
      final edgeClosedZ = (front ? 1 : -1) * sprites.lengthMeters * .36;
      final doorLen = (edgeClosedZ - hingeZ).abs();
      final angle = open * 1.18;
      final hingeX = side * halfW;
      final edgeX = hingeX + side * math.sin(angle) * doorLen;
      final edgeZ = hingeZ + (front ? 1 : -1) * math.cos(angle) * doorLen;
      final mid = w((hingeX + edgeX) / 2, .65, (hingeZ + edgeZ) / 2);
      if (cam.depth(mid) > carDepth + .22) return;

      final bottomH = cam.project(w(hingeX, .27, hingeZ));
      final bottomE = cam.project(w(edgeX, .27, edgeZ));
      final topE = cam.project(w(edgeX, 1.08, edgeZ));
      final topH = cam.project(w(hingeX, 1.08, hingeZ));
      if ([bottomH, bottomE, topE, topH].any((p) => p == null)) return;
      final body = Path()
        ..moveTo(bottomH!.dx, bottomH.dy)
        ..lineTo(bottomE!.dx, bottomE.dy)
        ..lineTo(topE!.dx, topE.dy)
        ..lineTo(topH!.dx, topH.dy)
        ..close();
      canvas.drawPath(body, Paint()..color = sprites.accent.withOpacity(.94));
      canvas.drawPath(
        body,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..color = Colors.black.withOpacity(.34),
      );

      final gbH = cam.project(w(hingeX, .69, hingeZ));
      final gbE = cam.project(w(edgeX, .69, edgeZ));
      final gtE = cam.project(w(edgeX, 1.02, edgeZ));
      final gtH = cam.project(w(hingeX, 1.02, hingeZ));
      if ([gbH, gbE, gtE, gtH].every((p) => p != null)) {
        final glass = Path()
          ..moveTo(gbH!.dx, gbH.dy)
          ..lineTo(gbE!.dx, gbE.dy)
          ..lineTo(gtE!.dx, gtE.dy)
          ..lineTo(gtH!.dx, gtH.dy)
          ..close();
        canvas.drawPath(
          glass,
          Paint()
            ..shader = const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xAA7290A2), Color(0xCC263947)],
            ).createShader(glass.getBounds()),
        );
      }
      final handle = cam.project(w(edgeX - side * .06, .72, edgeZ));
      if (handle != null) {
        canvas.drawCircle(
            handle, 1.7, Paint()..color = Colors.black.withOpacity(.58));
      }
    }

    panel(-1, true, engine.frontLeftDoor);
    panel(1, true, engine.frontRightDoor);
    panel(-1, false, engine.rearLeftDoor);
    panel(1, false, engine.rearRightDoor);
  }

  /// 车外轮胎接触印：前轮随方向盘偏转，胎纹随轮速滚动。
  void _drawWheelContacts(Canvas canvas, SimCamera cam, SimCarSprites sprites) {
    final sh = math.sin(engine.heading), ch = math.cos(engine.heading);
    P3 w(double lx, double lz) =>
        P3(engine.x + ch * lx + sh * lz, .018, engine.z - sh * lx + ch * lz);

    final halfTrack = sprites.widthMeters * .36;
    final axle = sprites.lengthMeters * .30;
    final rollPhase = engine.wheelSpin / (math.pi * 2);
    for (final front in const [true, false]) {
      for (final side in const [-1.0, 1.0]) {
        final base = w(side * halfTrack, front ? -axle : axle);
        final wheelHeading = engine.heading + (front ? engine.steer * 1.35 : 0);
        final fs = math.sin(wheelHeading), fc = math.cos(wheelHeading);
        const half = .29;
        final a = P3(base.x + fs * half, .018, base.z + fc * half);
        final b = P3(base.x - fs * half, .018, base.z - fc * half);
        final pa = cam.project(a), pb = cam.project(b);
        if (pa == null || pb == null) continue;
        final depth = math.max(cam.depth(P3(base.x, 0, base.z)), .8);
        final width = (.15 * cam.focal / depth).clamp(1.5, 12.0).toDouble();
        canvas.drawLine(
          pa,
          pb,
          Paint()
            ..color = Colors.black.withOpacity(front ? .30 : .34)
            ..strokeWidth = width
            ..strokeCap = StrokeCap.round,
        );
        canvas.drawLine(
          pa,
          pb,
          Paint()
            ..color = Colors.white.withOpacity(.055)
            ..strokeWidth = width * .28
            ..strokeCap = StrokeCap.round,
        );

        // 胎纹：沿轮胎长度滚动，转向时整条纹路一起偏转
        final tx = fc * .10, tz = -fs * .10;
        for (var i = 0; i < 5; i++) {
          final t = ((i / 5 + rollPhase) % 1.0) * 2 - 1;
          final cx = base.x + fs * half * t;
          final cz = base.z + fc * half * t;
          final t1 = cam.project(P3(cx - tx, .02, cz - tz));
          final t2 = cam.project(P3(cx + tx, .02, cz + tz));
          if (t1 == null || t2 == null) continue;
          canvas.drawLine(
            t1,
            t2,
            Paint()
              ..color = Colors.black.withOpacity(.14)
              ..strokeWidth = math.max(1, width * .18),
          );
        }
      }
    }
  }

  void _drawCarGlow(Canvas canvas, Rect rect, SimCarSprites sprites) {
    final reverse = engine.gear == 'R';
    final brake = engine.brake > .05;
    final lightsOn = engine.lights != LightMode.off;
    final blinkOn = (engine.elapsed * 4) % 2 < 1;
    final left = (engine.leftSignal || engine.hazard) && blinkOn;
    final right = (engine.rightSignal || engine.hazard) && blinkOn;
    if (!reverse && !brake && !left && !right && !lightsOn) return;

    final y = rect.top + rect.height * .895;
    final centers = [
      Offset(rect.left + rect.width * .205, y),
      Offset(rect.left + rect.width * .795, y),
    ];
    for (var i = 0; i < centers.length; i++) {
      Color? glow;
      var alpha = .9;
      final signal = i == 0 ? left : right;
      if (reverse) {
        glow = const Color(0xFFF4F8FF);
      } else if (brake) {
        glow = const Color(0xFFFF3526);
      } else if (signal) {
        glow = C.amber;
      } else if (lightsOn) {
        glow = const Color(0xFFFF3B2A);
        alpha = .46;
      }
      if (glow == null) continue;
      final r = (rect.width * .055).clamp(2.0, 20.0).toDouble();
      final center = centers[i];
      canvas.drawCircle(
        center,
        r * 2.4,
        Paint()
          ..color = glow.withOpacity(alpha * .18)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 1.1),
      );
      canvas.drawCircle(center, r, Paint()..color = glow.withOpacity(alpha));
      canvas.drawCircle(
        center + Offset(-r * .15, -r * .20),
        r * .42,
        Paint()..color = Colors.white.withOpacity(alpha * .45),
      );
    }
  }

  void _drawCar(Canvas canvas, SimCamera cam) {
    final sh = math.sin(engine.heading), ch = math.cos(engine.heading);
    P3 w(double lx, double ly, double lz) =>
        P3(engine.x + ch * lx + sh * lz, ly, engine.z - sh * lx + ch * lz);

    const body = Color(0xFFD3DADE);
    const glass = Color(0xFF233442);
    const tire = Color(0xFF151A1E);

    // 车底投影
    _poly(
        canvas,
        cam,
        [
          w(-1.04, .012, -2.42),
          w(1.04, .012, -2.42),
          w(1.04, .012, 2.42),
          w(-1.04, .012, 2.42),
        ],
        Colors.black.withOpacity(.36));

    final faces = <_Face3>[];

    // 四个车轮（略宽于车身，车外可见轮胎）
    for (final lz in const [-1.42, 1.42]) {
      for (final lx in const [-.90, .90]) {
        _boxFaces(faces, w, lx, lz, .22, .68, .02, .64, tire);
      }
    }
    // 底盘车身
    _boxFaces(faces, w, 0, 0, 1.78, 4.6, .26, .80, body);
    // 腰线（座舱下沿）
    _boxFaces(faces, w, 0, -.26, 1.62, 2.5, .76, .94, body);

    // 座舱外壳（车身色，保留 A/C 柱）
    final cb = [
      w(-.79, .90, -1.50),
      w(.79, .90, -1.50),
      w(.79, .90, 1.02),
      w(-.79, .90, 1.02),
    ];
    final ct = [
      w(-.66, 1.44, -1.08),
      w(.66, 1.44, -1.08),
      w(.66, 1.44, .54),
      w(-.66, 1.44, .54),
    ];
    faces.add(_Face3([cb[0], cb[1], ct[1], ct[0]], _shade(body, .92)));
    faces.add(_Face3([cb[2], cb[3], ct[3], ct[2]], _shade(body, 1.0)));
    faces.add(_Face3([cb[3], cb[0], ct[0], ct[3]], _shade(body, .88)));
    faces.add(_Face3([cb[1], cb[2], ct[2], ct[1]], _shade(body, .95)));
    faces.add(_Face3([ct[0], ct[1], ct[2], ct[3]], body));

    // 车窗玻璃（略向车外偏移，形成立柱与车窗的层次）
    faces.add(_Face3([
      w(-.63, .99, -1.515),
      w(.63, .99, -1.515),
      w(.52, 1.36, -1.095),
      w(-.52, 1.36, -1.095),
    ], glass));
    faces.add(_Face3([
      w(-.68, .99, 1.035),
      w(.68, .99, 1.035),
      w(.57, 1.36, .565),
      w(-.57, 1.36, .565),
    ], glass));
    faces.add(_Face3([
      w(-.797, 1.0, -1.28),
      w(-.797, 1.0, .82),
      w(-.677, 1.35, .45),
      w(-.677, 1.35, -1.0),
    ], glass));
    faces.add(_Face3([
      w(.797, 1.0, .82),
      w(.797, 1.0, -1.28),
      w(.677, 1.35, -1.0),
      w(.677, 1.35, .45),
    ], glass));

    // 开启的车门：绕前铰链向外摆出，车外视角能直接看到门的状态
    void addDoor(bool open, int side, double hingeZ, double length) {
      if (!open) return;
      const openAngle = .95;
      final hx = side * .80;
      final fx = hx + side * length * math.sin(openAngle);
      final fz = hingeZ - length * math.cos(openAngle);
      faces.add(_Face3([
        w(hx, .30, hingeZ),
        w(fx, .30, fz),
        w(fx, 1.02, fz),
        w(hx, 1.02, hingeZ),
      ], _shade(body, side > 0 ? .92 : .84)));
      // 门板下沿深色护板与自由边厚度
      faces.add(_Face3([
        w(hx, .30, hingeZ),
        w(fx, .30, fz),
        w(fx, .37, fz),
        w(hx, .37, hingeZ),
      ], const Color(0xFF2A343B)));
      faces.add(_Face3([
        w(fx, .30, fz),
        w(fx - side * .035, .30, fz + .012),
        w(fx - side * .035, 1.02, fz + .012),
        w(fx, 1.02, fz),
      ], const Color(0xFF3A464E)));
      // 门玻璃随门一起转出
      faces.add(_Face3([
        w(hx + side * .004, 1.04, hingeZ - .05),
        w(fx + side * .004, 1.04, fz + .05),
        w(fx + side * .004, 1.36, fz + .05),
        w(hx + side * .004, 1.36, hingeZ - .05),
      ], glass));
      // 门把手
      faces.add(_Face3([
        w(fx - side * .02, .86, fz + .08),
        w(fx + side * .02, .86, fz + .02),
        w(fx + side * .02, .92, fz + .02),
        w(fx - side * .02, .92, fz + .08),
      ], const Color(0xFF2B353D)));
    }

    addDoor(engine.driverDoorOpen, -1, .82, .92);
    addDoor(engine.passengerDoorOpen, 1, .82, .92);
    addDoor(engine.leftRearDoorOpen, -1, -.02, .86);
    addDoor(engine.rightRearDoorOpen, 1, -.02, .86);

    // 开启的后备箱盖：绕后窗下方铰链向上掀起
    if (engine.trunkOpen) {
      const trunkAngle = .85;
      const hingeZ = -1.45;
      const lidLen = .84;
      final fz = hingeZ - lidLen * math.cos(trunkAngle);
      final fy = .94 + lidLen * math.sin(trunkAngle);
      faces.add(_Face3([
        w(-.78, .94, hingeZ),
        w(.78, .94, hingeZ),
        w(.78, fy, fz),
        w(-.78, fy, fz),
      ], _shade(body, .78)));
      // 尾盖下沿厚度
      faces.add(_Face3([
        w(-.78, fy, fz),
        w(.78, fy, fz),
        w(.78, fy - .05, fz + .02),
        w(-.78, fy - .05, fz + .02),
      ], const Color(0xFF2A343B)));
      faces.add(_Face3([
        w(-.70, .91, -1.47),
        w(.70, .91, -1.47),
        w(.64, .66, -2.28),
        w(-.64, .66, -2.28),
      ], const Color(0xFF10161B)));
    }

    // 前大灯与尾灯
    final blink = ((engine.elapsed * 2.4).floor() % 2) == 0;
    final leftTurn = (engine.leftSignal || engine.hazard) && blink;
    final rightTurn = (engine.rightSignal || engine.hazard) && blink;
    Color headColor;
    switch (engine.lights) {
      case LightMode.off:
        headColor = const Color(0xFF6F7A80);
        break;
      case LightMode.position:
        headColor = const Color(0xFFFFD98A);
        break;
      case LightMode.low:
        headColor = const Color(0xFFFFF1C9);
        break;
      case LightMode.high:
        headColor = const Color(0xFFFFFFFF);
        break;
    }
    final tailOn = engine.lights != LightMode.off;
    final brakeOn = engine.brake > .05;
    final reverse = engine.gear == 'R';
    for (final lx in const [-.6, .6]) {
      final turn = lx < 0 ? leftTurn : rightTurn;
      _boxFaces(
        faces,
        w,
        lx,
        2.31,
        .38,
        .14,
        .55,
        .74,
        turn ? C.amber : headColor,
      );
      Color tailColor;
      if (turn) {
        tailColor = C.amber;
      } else if (reverse) {
        tailColor = const Color(0xFFF7FAFF);
      } else if (brakeOn) {
        tailColor = const Color(0xFFFF5A42);
      } else if (tailOn) {
        tailColor = const Color(0xFFD84A32);
      } else {
        tailColor = const Color(0xFF8A3527);
      }
      _boxFaces(faces, w, lx, -2.31, .34, .12, .56, .74, tailColor);
    }

    // 后视镜与车牌
    for (final lx in const [-.98, .98]) {
      _boxFaces(faces, w, lx, .66, .18, .12, .96, 1.08, body);
    }
    faces.add(_Face3([
      w(-.22, .38, -2.315),
      w(.22, .38, -2.315),
      w(.22, .54, -2.315),
      w(-.22, .54, -2.315),
    ], const Color(0xFFE6EBEE)));

    faces.sort((a, b) => b.depth(cam).compareTo(a.depth(cam)));
    for (final face in faces) {
      _poly(canvas, cam, face.pts, face.color,
          stroke: Colors.black.withOpacity(.16));
    }

    final centerDepth = cam.depth(P3(engine.x, .8, engine.z));
    void seamIfNear(P3 a, P3 b, Paint paint) {
      final mid = P3((a.x + b.x) / 2, (a.y + b.y) / 2, (a.z + b.z) / 2);
      if (cam.depth(mid) > centerDepth) return;
      final pa = cam.project(a);
      final pb = cam.project(b);
      if (pa == null || pb == null) return;
      canvas.drawLine(pa, pb, paint);
    }

    // 车门缝、把手、引擎盖与后备箱缝
    final seamPaint = Paint()
      ..color = Colors.black.withOpacity(.38)
      ..strokeWidth = 1.2;
    final handlePaint = Paint()
      ..color = const Color(0xFF3C474F)
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round;
    for (final side in const [-1, 1]) {
      final x = side * .802;
      seamIfNear(w(x, .32, .84), w(x, 1.34, .84), seamPaint);
      seamIfNear(w(x, .32, .02), w(x, 1.34, .02), seamPaint);
      seamIfNear(w(x, .32, -.98), w(x, 1.34, -.98), seamPaint);
      for (final hz in const [.18, -.72]) {
        final hp = cam.project(w(x, .86, hz));
        if (hp == null) continue;
        final depth = cam.depth(w(x, .86, hz));
        if (depth > centerDepth) continue;
        final len = (.15 * cam.focal / depth).clamp(3.0, 18.0).toDouble();
        canvas.drawLine(hp, hp + Offset(len, 0), handlePaint);
      }
    }
    seamIfNear(w(-.8, .805, 1.20), w(.8, .805, 1.20), seamPaint);
    seamIfNear(w(-.55, .805, 2.27), w(.55, .805, 2.27), seamPaint);
    seamIfNear(w(-.78, .805, -1.50), w(.78, .805, -1.50), seamPaint);

    // 车顶天线
    final antennaBase = w(0, 1.44, -.86);
    final antennaTop = w(0, 1.70, -.94);
    if (cam.depth(antennaBase) < centerDepth) {
      final a = cam.project(antennaBase);
      final b = cam.project(antennaTop);
      if (a != null && b != null) {
        canvas.drawLine(
          a,
          b,
          Paint()
            ..color = const Color(0xFF2A333A)
            ..strokeWidth = 1.6
            ..strokeCap = StrokeCap.round,
        );
      }
    }

    // 逐灯辉光：只绘制朝向相机一侧的灯，避免穿透车身
    void lampGlow(double lx, double lz, Color color, double r, double opacity) {
      final point = w(lx, .66, lz);
      if (cam.depth(point) >= centerDepth) return;
      final screen = cam.project(point);
      if (screen == null) return;
      canvas.drawCircle(
        screen,
        r,
        Paint()
          ..shader = RadialGradient(colors: [
            color.withOpacity(opacity),
            color.withOpacity(0),
          ]).createShader(Rect.fromCircle(center: screen, radius: r)),
      );
    }

    for (final lx in const [-.6, .6]) {
      final turn = lx < 0 ? leftTurn : rightTurn;
      if (engine.lights != LightMode.off || turn) {
        lampGlow(
          lx,
          2.42,
          turn ? C.amber : headColor,
          engine.lights == LightMode.high ? 34 : 26,
          engine.lights == LightMode.off ? .22 : .34,
        );
      }
      lampGlow(
        lx,
        -2.42,
        turn
            ? C.amber
            : (reverse
                ? const Color(0xFFF7FAFF)
                : (brakeOn
                    ? const Color(0xFFFF5A42)
                    : const Color(0xFFFF8A6E))),
        reverse ? 30 : (brakeOn ? 40 : (turn ? 34 : 22)),
        turn ? .40 : (reverse ? .30 : (brakeOn ? .38 : (tailOn ? .20 : .10))),
      );
    }
  }

  void _boxFaces(
      List<_Face3> out,
      P3 Function(double, double, double) w,
      double lx,
      double lz,
      double bw,
      double bd,
      double y0,
      double y1,
      Color color) {
    final b = [
      w(lx - bw / 2, y0, lz - bd / 2),
      w(lx + bw / 2, y0, lz - bd / 2),
      w(lx + bw / 2, y0, lz + bd / 2),
      w(lx - bw / 2, y0, lz + bd / 2),
    ];
    final t = b.map((p) => P3(p.x, y1, p.z)).toList();
    out.add(_Face3([b[0], b[1], t[1], t[0]], _shade(color, .62)));
    out.add(_Face3([b[1], b[2], t[2], t[1]], _shade(color, .86)));
    out.add(_Face3([b[2], b[3], t[3], t[2]], _shade(color, 1.0)));
    out.add(_Face3([b[3], b[0], t[0], t[3]], _shade(color, .74)));
    out.add(_Face3([t[0], t[1], t[2], t[3]], _shade(color, 1.05)));
  }

  Color _shade(Color c, double f) {
    int ch(int v) => (v * f).round().clamp(0, 255).toInt();
    return Color.fromARGB(c.alpha, ch(c.red), ch(c.green), ch(c.blue));
  }

  void _poly(Canvas canvas, SimCamera cam, List<P3> pts, Color color,
      {Color? stroke}) {
    final projected = pts.map(cam.project).toList();
    if (projected.any((e) => e == null)) return;
    final path = Path()..addPolygon(projected.cast<Offset>(), true);
    canvas.drawPath(path, Paint()..color = color);
    if (stroke != null) {
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = stroke,
      );
    }
  }

  void _drawTopCarSprite(
      Canvas canvas, Offset center, double scale, SimCarSprites sprites) {
    final image = sprites.top;
    final width = sprites.widthMeters * scale;
    final height = sprites.lengthMeters * scale;
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(engine.heading + math.pi);
    canvas.drawImageRect(
      image,
      Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
      Rect.fromCenter(center: Offset.zero, width: width, height: height),
      Paint()..filterQuality = FilterQuality.high,
    );
    canvas.restore();
  }

  /// 俯视轮胎动画层：前轮随方向盘偏转，四条轮胎的胎纹随车速滚动。
  void _drawTopWheelOverlay(
      Canvas canvas, Offset center, double scale, SimCarSprites sprites) {
    final width = sprites.widthMeters * scale;
    final height = sprites.lengthMeters * scale;
    final tw = width * .125;
    final tl = height * .105;
    final phase = engine.wheelSpin / (math.pi * 2);
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(engine.heading + math.pi);
    for (final front in const [true, false]) {
      for (final side in const [-1.0, 1.0]) {
        canvas.save();
        canvas.translate(side * width * .36, (front ? -1 : 1) * height * .30);
        if (front) canvas.rotate(engine.steer * 1.35);
        // 轮胎投影与胎面
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
                center: const Offset(1.2, 1.8),
                width: tw * 1.20,
                height: tl * 1.14),
            Radius.circular(tw * .34),
          ),
          Paint()..color = Colors.black.withOpacity(.32),
        );
        final tire = RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset.zero, width: tw, height: tl),
          Radius.circular(tw * .34),
        );
        canvas.drawRRect(tire, Paint()..color = const Color(0xFF10161A));
        canvas.drawRRect(
          tire,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1
            ..color = Colors.white.withOpacity(.12),
        );
        // 滚动胎纹：移动时连续往前扫，静止时保持真实胎面。
        for (var i = 0; i < 4; i++) {
          final ty = (((i / 4 + phase) % 1.0) - .5) * tl * .78;
          canvas.drawLine(
            Offset(-tw * .38, ty),
            Offset(tw * .38, ty),
            Paint()
              ..color = Colors.white.withOpacity(.10)
              ..strokeWidth = math.max(1, tw * .075),
          );
        }
        // 转向时让前轮中心线可见，俯视更容易判断回正
        if (front && engine.steer.abs() > .02) {
          canvas.drawLine(
            Offset(0, -tl * .58),
            Offset(0, tl * .58),
            Paint()
              ..color = C.amber.withOpacity(.45)
              ..strokeWidth = 1.2,
          );
        }
        canvas.restore();
      }
    }
    // 俯视车门：与开关门状态联动，向车外展开。
    final doors = [
      [-1.0, true, engine.frontLeftDoor],
      [1.0, true, engine.frontRightDoor],
      [-1.0, false, engine.rearLeftDoor],
      [1.0, false, engine.rearRightDoor],
    ];
    for (final d in doors) {
      final side = d[0] as double;
      final front = d[1] as bool;
      final open = d[2] as double;
      if (open < .02) continue;
      final hingeX = side * width * .47;
      final hingeZ = (front ? -1 : 1) * height * .13;
      final doorLen = height * .23;
      final angle = open * 1.18;
      final edgeX = hingeX + side * math.sin(angle) * doorLen;
      final edgeZ = hingeZ + (front ? -1 : 1) * math.cos(angle) * doorLen;
      canvas.drawLine(
        Offset(hingeX, hingeZ),
        Offset(edgeX, edgeZ),
        Paint()
          ..color = sprites.accent.withOpacity(.95)
          ..strokeWidth = math.max(2.2, width * .12)
          ..strokeCap = StrokeCap.round,
      );
      canvas.drawLine(
        Offset(hingeX, hingeZ),
        Offset(edgeX, edgeZ),
        Paint()
          ..color = Colors.white.withOpacity(.22)
          ..strokeWidth = 1,
      );
    }

    canvas.restore();
  }

  void _paintTop(Canvas canvas, Size size) {
    canvas.drawRect(
        Offset.zero & size, Paint()..color = const Color(0xFF11161A));
    _drawSceneTopBackdrop(canvas, size);

    var minX = -12.0, maxX = 12.0, minZ = -22.0, maxZ = 22.0;
    void grow(double x, double z) {
      if (x < minX) minX = x;
      if (x > maxX) maxX = x;
      if (z < minZ) minZ = z;
      if (z > maxZ) maxZ = z;
    }

    for (final s in engine.scene.lines) {
      grow(s.a.x, s.a.z);
      grow(s.b.x, s.b.z);
    }
    for (final zn in engine.scene.zones) {
      grow(zn.x1, zn.z1);
      grow(zn.x2, zn.z2);
    }
    grow(engine.scene.finishX, engine.scene.finishZ);
    grow(engine.x, engine.z);
    minX -= 2;
    maxX += 2;
    minZ -= 2;
    maxZ += 2;
    final scale =
        math.min(size.width / (maxX - minX), size.height / (maxZ - minZ));
    final ox = (size.width - (maxX - minX) * scale) / 2;
    final oy = (size.height - (maxZ - minZ) * scale) / 2;
    Offset toScreen(double x, double z) =>
        Offset(ox + (x - minX) * scale, oy + (maxZ - z) * scale);

    final grid = Paint()
      ..color = Colors.white.withOpacity(.05)
      ..strokeWidth = 1;
    for (var gx = minX.floorToDouble(); gx <= maxX; gx += 5) {
      canvas.drawLine(toScreen(gx, minZ), toScreen(gx, maxZ), grid);
    }
    for (var gz = minZ.floorToDouble(); gz <= maxZ; gz += 5) {
      canvas.drawLine(toScreen(minX, gz), toScreen(maxX, gz), grid);
    }

    for (final zn in engine.scene.zones) {
      final rect =
          Rect.fromPoints(toScreen(zn.x1, zn.z2), toScreen(zn.x2, zn.z1));
      canvas.drawRect(
          rect, Paint()..color = zn.color.withOpacity(zn.target ? .22 : .1));
      canvas.drawRect(
        rect,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4
          ..color = zn.color.withOpacity(.8),
      );
    }
    for (final s in engine.scene.lines) {
      canvas.drawLine(
        toScreen(s.a.x, s.a.z),
        toScreen(s.b.x, s.b.z),
        Paint()
          ..color = s.color.withOpacity(.8)
          ..strokeWidth = (s.width * 6).clamp(1.0, 4.0),
      );
    }
    // 车（车身、车窗、四轮、前后灯与阴影）
    final center = toScreen(engine.x, engine.z);
    if (carSprites != null) {
      _drawTopCarSprite(canvas, center, scale, carSprites!);
      _drawTopWheelOverlay(canvas, center, scale, carSprites!);
    } else {
      canvas.save();
      canvas.translate(center.dx, center.dy);
      canvas.rotate(engine.heading);
      final cw = SimEngine.carWidth * scale;
      final cl = SimEngine.carLength * scale;
      final bodyRect =
          Rect.fromCenter(center: Offset.zero, width: cw, height: cl);

      // 阴影
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
              center: Offset(0, cl * .03), width: cw * 1.2, height: cl * 1.08),
          Radius.circular(cw * .3),
        ),
        Paint()..color = Colors.black.withOpacity(.35),
      );
      // 车轮
      final wheelPaint = Paint()..color = const Color(0xFF10161A);
      for (final wz in const [-.62, .62]) {
        for (final wx in const [-.5, .5]) {
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromCenter(
                  center: Offset(wx * cw, wz * cl),
                  width: cw * .17,
                  height: cl * .17),
              Radius.circular(cw * .05),
            ),
            wheelPaint,
          );
        }
      }
      // 车身
      final carRect =
          RRect.fromRectAndRadius(bodyRect, Radius.circular(cw * .24));
      canvas.drawRRect(
        carRect,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFF4F6F7), Color(0xFFBAC4CB)],
          ).createShader(bodyRect),
      );
      canvas.drawRRect(
        carRect,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = Colors.black.withOpacity(.4),
      );
      // 前挡与车顶
      final cabinRect = Rect.fromCenter(
          center: Offset(0, cl * .02), width: cw * .74, height: cl * .34);
      canvas.drawRRect(
        RRect.fromRectAndRadius(cabinRect, Radius.circular(cw * .09)),
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF2C3C4A), Color(0xFF17222C)],
          ).createShader(cabinRect),
      );
      // 前风挡高光
      canvas.drawRect(
        Rect.fromCenter(
            center: Offset(0, cl * .02 - cl * .11),
            width: cw * .58,
            height: cl * .11),
        Paint()..color = Colors.white.withOpacity(.16),
      );
      // 前灯（车头朝上）与尾灯
      final headPaint = Paint()
        ..color = engine.leftSignal || engine.rightSignal || engine.hazard
            ? C.amber
            : const Color(0xFFFFE9A8);
      final tailPaint = Paint()
        ..color = engine.brake > 0
            ? const Color(0xFFFF5B45)
            : const Color(0xFF8E3A2E);
      for (final sx in const [-.32, .32]) {
        canvas.drawCircle(Offset(sx * cw, -cl * .455), cw * .07, headPaint);
        canvas.drawCircle(Offset(sx * cw, cl * .455), cw * .065, tailPaint);
      }
      // 转向指示
      if (engine.leftSignal || engine.hazard) {
        canvas.drawCircle(
            Offset(-cw * .48, -cl * .455), cw * .055, Paint()..color = C.amber);
      }
      if (engine.rightSignal || engine.hazard) {
        canvas.drawCircle(
            Offset(cw * .48, -cl * .455), cw * .055, Paint()..color = C.amber);
      }
      canvas.restore();
    }

    // 终点
    if (engine.scene.finishRadius > 0) {
      canvas.drawCircle(
        toScreen(engine.scene.finishX, engine.scene.finishZ),
        engine.scene.finishRadius * scale,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..color = C.mint.withOpacity(.55),
      );
    }
  }

  @override
  bool shouldRepaint(covariant SimPainter oldDelegate) => true;
}

class _Face3 {
  final List<P3> pts;
  final Color color;
  _Face3(this.pts, this.color);

  double depth(SimCamera cam) {
    var d = 0.0;
    for (final p in pts) {
      d += cam.depth(p);
    }
    return d / pts.length;
  }
}

class _Renderable {
  final double depth;
  final VoidCallback paint;
  _Renderable(this.depth, this.paint);
}
