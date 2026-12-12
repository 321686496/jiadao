import 'dart:ui';
import 'package:flutter/material.dart';
import '../core/store.dart';
import '../core/theme.dart';
import 'brand.dart';
import 'primitives.dart';
import '../features/home/home_page.dart';
import '../features/theory/bank_page.dart';
import '../features/simulate/sim_select_page.dart';
import '../features/veteran/veteran_page.dart';
import '../features/profile/profile_page.dart';

class StoreScope extends InheritedNotifier<AppStore> {
  const StoreScope({super.key, required AppStore store, required Widget child})
      : super(notifier: store, child: child);

  static AppStore of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<StoreScope>();
    assert(scope != null, 'StoreScope 未找到');
    return scope!.notifier!;
  }

  /// 不建立依赖，用于事件回调中读取
  static AppStore read(BuildContext context) {
    final scope = context.findAncestorWidgetOfExactType<StoreScope>();
    assert(scope != null, 'StoreScope 未找到');
    return scope!.notifier!;
  }
}

class RootShell extends StatefulWidget {
  final AppStore store;
  const RootShell({super.key, required this.store});

  @override
  State<RootShell> createState() => _RootShellState();
}

class _RootShellState extends State<RootShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final tablet = AppBreakpoints.isTablet(context);
    final pages = <Widget>[
      HomePage(onTab: (i) => setState(() => _index = i)),
      const BankPage(),
      const SimSelectPage(),
      const VeteranPage(),
      const ProfilePage(),
    ];
    final content = IndexedStack(
      index: _index,
      children: pages.map((p) => _KeepAlive(child: p)).toList(),
    );
    return Scaffold(
      body: tablet
          ? Row(
              children: [
                _TabletNav(
                  index: _index,
                  onChanged: (i) => setState(() => _index = i),
                ),
                Expanded(child: content),
              ],
            )
          : Column(
              children: [
                Expanded(child: content),
                _NavBar(
                  index: _index,
                  onChanged: (i) => setState(() => _index = i),
                ),
              ],
            ),
    );
  }
}

class _KeepAlive extends StatefulWidget {
  final Widget child;
  const _KeepAlive({required this.child});

  @override
  State<_KeepAlive> createState() => _KeepAliveState();
}

class _KeepAliveState extends State<_KeepAlive>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return widget.child;
  }
}

class _NavItem {
  final String label;
  final AppIconKind icon;
  const _NavItem(this.label, this.icon);
}

const _navItems = [
  _NavItem('首页', AppIconKind.home),
  _NavItem('题库', AppIconKind.book),
  _NavItem('模拟', AppIconKind.wheel),
  _NavItem('进阶', AppIconKind.road),
  _NavItem('我的', AppIconKind.user),
];

class _NavBar extends StatelessWidget {
  final int index;
  final ValueChanged<int> onChanged;
  const _NavBar({required this.index, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final pal = Pal.of(context);
    return ClipRect(
      key: const Key('phone-navigation'),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Container(
          decoration: BoxDecoration(
            color: pal.bg.withOpacity(.88),
            border: Border(top: BorderSide(color: pal.line)),
          ),
          child: SafeArea(
            top: false,
            child: SizedBox(
              height: 62,
              child: Row(
                children: List.generate(_navItems.length, (i) {
                  final selected = i == index;
                  return Expanded(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => onChanged(i),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 220),
                            curve: Curves.easeOutCubic,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 4),
                            decoration: BoxDecoration(
                              color: selected
                                  ? C.amber.withOpacity(.16)
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: AppIcon(
                              _navItems[i].icon,
                              size: 20,
                              stroke: selected ? 2.1 : 1.8,
                              color: selected ? pal.text : pal.muted,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            _navItems[i].label,
                            style: TextStyle(
                              fontSize: 9.5,
                              height: 1,
                              letterSpacing: .2,
                              fontWeight:
                                  selected ? FontWeight.w700 : FontWeight.w500,
                              color: selected ? pal.text : pal.muted,
                            ),
                          ),
                          const SizedBox(height: 3),
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 220),
                            width: selected ? 4 : 0,
                            height: 4,
                            decoration: const BoxDecoration(
                                color: C.amber, shape: BoxShape.circle),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TabletNav extends StatelessWidget {
  final int index;
  final ValueChanged<int> onChanged;
  const _TabletNav({required this.index, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final pal = Pal.of(context);
    return Container(
      key: const Key('tablet-navigation'),
      width: 104,
      decoration: BoxDecoration(
        color: pal.bg,
        border: Border(right: BorderSide(color: pal.line)),
      ),
      child: SafeArea(
        right: false,
        child: Column(
          children: [
            const SizedBox(height: 18),
            const BrandMark(size: 34),
            const SizedBox(height: 8),
            Text(
              '驾道',
              style: Txt.title(context).copyWith(
                fontWeight: FontWeight.w800,
                letterSpacing: 1,
              ),
            ),
            const SizedBox(height: 28),
            for (var i = 0; i < _navItems.length; i++)
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 0, 10, 8),
                child: _TabletNavItem(
                  item: _navItems[i],
                  selected: i == index,
                  onTap: () => onChanged(i),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _TabletNavItem extends StatelessWidget {
  final _NavItem item;
  final bool selected;
  final VoidCallback onTap;
  const _TabletNavItem({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final pal = Pal.of(context);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        height: 62,
        decoration: BoxDecoration(
          color: selected ? C.amber.withOpacity(.14) : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
          border: selected
              ? Border.all(color: C.amber.withOpacity(.24))
              : Border.all(color: Colors.transparent),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AppIcon(
              item.icon,
              size: 21,
              stroke: selected ? 2.1 : 1.8,
              color: selected ? pal.text : pal.muted,
            ),
            const SizedBox(height: 5),
            Text(
              item.label,
              style: TextStyle(
                fontSize: 10.5,
                height: 1,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: selected ? pal.text : pal.muted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 通用页面头部（用于 Tab 页）
class TabHeader extends StatelessWidget {
  final String title;
  final String? eyebrow;
  final Widget? trailing;
  const TabHeader(
      {super.key, required this.title, this.eyebrow, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (eyebrow != null)
                  Text(eyebrow!.toUpperCase(), style: Txt.label(context)),
                Text(title, style: Txt.h1(context).copyWith(fontSize: 25)),
              ],
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}
