import 'dart:async';
import 'package:flutter/material.dart';
import 'core/repo.dart';
import 'core/store.dart';
import 'core/theme.dart';
import 'widgets/brand.dart';
import 'widgets/shell.dart';

final GlobalKey<ScaffoldMessengerState> messengerKey = GlobalKey<ScaffoldMessengerState>();

/// 280ms 页面过渡
Future<T?> open<T>(BuildContext context, Widget page) {
  return Navigator.of(context).push<T>(
    PageRouteBuilder<T>(
      transitionDuration: const Duration(milliseconds: 280),
      reverseTransitionDuration: const Duration(milliseconds: 220),
      pageBuilder: (_, __, ___) => page,
      transitionsBuilder: (_, animation, __, child) {
        final curved = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic, reverseCurve: Curves.easeInCubic);
        return FadeTransition(
          opacity: curved,
          child: SlideTransition(
            position: Tween<Offset>(begin: const Offset(0, .035), end: Offset.zero).animate(curved),
            child: child,
          ),
        );
      },
    ),
  );
}

class JiaDaoApp extends StatefulWidget {
  const JiaDaoApp({super.key});

  @override
  State<JiaDaoApp> createState() => _JiaDaoAppState();
}

class _JiaDaoAppState extends State<JiaDaoApp> {
  AppStore? _store;
  String? _error;
  bool _dark = false;
  double _fontScale = 1.0;

  @override
  void initState() {
    super.initState();
    _boot();
  }

  Future<void> _boot() async {
    final started = DateTime.now();
    try {
      final repo = await ContentRepo.load();
      final store = await AppStore.load(repo);
      final elapsed = DateTime.now().difference(started).inMilliseconds;
      if (elapsed < 900) {
        await Future<void>.delayed(Duration(milliseconds: 900 - elapsed));
      }
      if (!mounted) return;
      _dark = store.data.settings.dark;
      _fontScale = store.data.settings.fontScale;
      store.addListener(_onStoreChange);
      setState(() => _store = store);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    }
  }

  void _onStoreChange() {
    final store = _store;
    if (store == null) return;
    // 主题 / 字号变化时才重建 MaterialApp
    final s = store.data.settings;
    if (s.dark != _dark || s.fontScale != _fontScale) {
      _dark = s.dark;
      _fontScale = s.fontScale;
      if (mounted) setState(() {});
    }
    final unlocked = store.takeUnlocked();
    if (unlocked.isEmpty) return;
    final messenger = messengerKey.currentState;
    if (messenger == null) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.emoji_events_rounded, color: C.amber, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  '解锁成就 · ${unlocked.length > 1 ? "${unlocked.length} 枚新徽章" : _achievementName(unlocked.first)}',
                  style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: Colors.white),
                ),
              ),
            ],
          ),
          backgroundColor: C.ink,
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          duration: const Duration(milliseconds: 2200),
        ),
      );
  }

  String _achievementName(String id) {
    return const {
          'first_exam': '初次上路',
          'km1_pass': '科目一通关',
          'km1_full': '满分学员',
          'km4_pass': '文明驾驶',
          'q100': '百题斩',
          'streak7': '七日不断',
          'wrong_clear': '错题清零',
          'sim_garage': '一把入库',
          'sim_all': '场地全通',
          'quiz_pass': '实操过关',
          'light_master': '灯光满分',
          'article10': '路书读者',
        }[id] ??
        '新徽章';
  }

  @override
  void dispose() {
    _store?.removeListener(_onStoreChange);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_error != null) {
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.build(false),
        home: Scaffold(
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Text('内容加载失败\n$_error', textAlign: TextAlign.center, style: const TextStyle(color: C.red)),
            ),
          ),
        ),
      );
    }
    final store = _store;
    if (store == null) {
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.build(false),
        home: const _Splash(),
      );
    }
    return StoreScope(
      store: store,
      child: MaterialApp(
        title: '驾道',
        debugShowCheckedModeBanner: false,
        scaffoldMessengerKey: messengerKey,
        theme: AppTheme.build(store.data.settings.dark),
        home: RootShell(store: store),
        builder: (context, child) {
          final media = MediaQuery.of(context);
          return MediaQuery(
            data: media.copyWith(textScaleFactor: store.data.settings.fontScale),
            child: child ?? const SizedBox.shrink(),
          );
        },
      ),
    );
  }
}

class _Splash extends StatelessWidget {
  const _Splash();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: C.ink,
      body: Stack(
        children: [
          Positioned(
            right: -120,
            top: -80,
            child: Container(
              width: 420,
              height: 420,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(colors: [C.amber.withOpacity(.22), C.amber.withOpacity(0)]),
              ),
            ),
          ),
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const BrandMark(size: 92),
                const SizedBox(height: 22),
                const Text(
                  '驾道',
                  style: TextStyle(fontSize: 30, height: 1.1, fontWeight: FontWeight.w800, letterSpacing: 2, color: Colors.white),
                ),
                const SizedBox(height: 8),
                Text(
                  '从考场到路口，一路有解',
                  style: TextStyle(fontSize: 12, letterSpacing: 3, color: Colors.white.withOpacity(.45)),
                ),
              ],
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 54,
            child: Center(
              child: SizedBox(
                width: 26,
                height: 26,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(C.amber.withOpacity(.75)),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
