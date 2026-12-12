import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:jiadao/core/repo.dart';
import 'package:jiadao/core/store.dart';
import 'package:jiadao/core/theme.dart';
import 'package:jiadao/features/home/home_page.dart';
import 'package:jiadao/features/theory/bank_page.dart';
import 'package:jiadao/features/theory/chapter_overview_sheet.dart';
import 'package:jiadao/widgets/primitives.dart';
import 'package:jiadao/widgets/shell.dart';

Future<AppStore> _store(WidgetTester tester) async {
  SharedPreferences.setMockInitialValues({});
  late AppStore store;
  await tester.runAsync(() async {
    final repo = await ContentRepo.load();
    store = await AppStore.load(repo);
  });
  return store;
}

Widget _app(AppStore store) {
  return StoreScope(
    store: store,
    child: MaterialApp(
      theme: AppTheme.build(false),
      home: RootShell(store: store),
    ),
  );
}

Future<void> _setViewport(WidgetTester tester, Size size) async {
  tester.binding.window.physicalSizeTestValue = size;
  tester.binding.window.devicePixelRatioTestValue = 1;
  addTearDown(tester.binding.window.clearPhysicalSizeTestValue);
  addTearDown(tester.binding.window.clearDevicePixelRatioTestValue);
}

Future<void> _pumpApp(WidgetTester tester, AppStore store) async {
  await tester.pumpWidget(_app(store));
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 80));
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('tablet landscape uses side navigation', (tester) async {
    await _setViewport(tester, const Size(1280, 800));
    final store = await _store(tester);

    await _pumpApp(tester, store);

    expect(find.byKey(const Key('tablet-navigation')), findsOneWidget);
    expect(find.byKey(const Key('phone-navigation')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('tablet portrait uses side navigation', (tester) async {
    await _setViewport(tester, const Size(800, 1280));
    final store = await _store(tester);

    await _pumpApp(tester, store);

    expect(find.byKey(const Key('tablet-navigation')), findsOneWidget);
    expect(find.byKey(const Key('phone-navigation')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('phone keeps bottom navigation', (tester) async {
    await _setViewport(tester, const Size(390, 844));
    final store = await _store(tester);

    await _pumpApp(tester, store);

    expect(find.byKey(const Key('phone-navigation')), findsOneWidget);
    expect(find.byKey(const Key('tablet-navigation')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('tablet page content expands to its bounded width', (
    tester,
  ) async {
    await _setViewport(tester, const Size(1280, 800));

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.build(false),
        home: const Scaffold(
          body: PageScroll(
            children: [SizedBox(height: 120)],
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.byKey(const Key('page-content')), findsOneWidget);
    expect(
      tester.getSize(find.byKey(const Key('page-content'))).width,
      1120,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('tablet home uses four subject columns', (tester) async {
    await _setViewport(tester, const Size(1280, 800));
    final store = await _store(tester);

    await _pumpApp(tester, store);

    final grid = tester.widget<GridView>(
      find.descendant(
        of: find.byType(HomePage),
        matching: find.byType(GridView),
      ),
    );
    final delegate =
        grid.gridDelegate as SliverGridDelegateWithFixedCrossAxisCount;
    expect(delegate.crossAxisCount, 4);
    expect(tester.takeException(), isNull);
  });

  testWidgets('tablet bottom sheets stay at a readable width', (tester) async {
    await _setViewport(tester, const Size(1280, 800));
    final store = await _store(tester);
    final chapter = store.repo.km1.chapters.first;

    await tester.pumpWidget(
      StoreScope(
        store: store,
        child: MaterialApp(
          theme: AppTheme.build(false),
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => showChapterOverview(
                  context,
                  subject: 1,
                  chapter: chapter,
                ),
                child: const Text('打开章节'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('打开章节'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('adaptive-sheet')), findsOneWidget);
    expect(
      tester.getSize(find.byKey(const Key('adaptive-sheet'))).width,
      lessThanOrEqualTo(AppBreakpoints.sheet),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('tablet bank layout matches the wide-screen baseline', (
    tester,
  ) async {
    await _setViewport(tester, const Size(1280, 800));
    final store = await _store(tester);
    await _pumpApp(tester, store);

    await tester.tap(
      find.descendant(
        of: find.byKey(const Key('tablet-navigation')),
        matching: find.text('题库'),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.byType(BankPage), findsOneWidget);
    expect(tester.takeException(), isNull);
    await expectLater(
      find.byType(Scaffold),
      matchesGoldenFile('goldens/bank_tablet.png'),
    );
  });
}
