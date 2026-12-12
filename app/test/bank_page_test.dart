import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:jiadao/core/repo.dart';
import 'package:jiadao/core/store.dart';
import 'package:jiadao/core/theme.dart';
import 'package:jiadao/features/theory/bank_page.dart';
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
    child: MaterialApp(theme: AppTheme.build(false), home: const BankPage()),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('bank shows subject totals and type specialties', (tester) async {
    final store = await _store(tester);
    await tester.pumpWidget(_app(store));
    await tester.pump();
    expect(find.text('题库'), findsOneWidget);
    expect(find.text('500'), findsWidgets);
    await tester.scrollUntilVisible(
      find.text('题型专项'),
      240,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();

    expect(find.text('题型专项'), findsOneWidget);
    expect(find.text('单选题'), findsOneWidget);
    expect(find.text('判断题'), findsOneWidget);
  });

  testWidgets('switching to subject four exposes multiple choice specialty', (
    tester,
  ) async {
    final store = await _store(tester);
    await tester.pumpWidget(_app(store));
    await tester.pump();

    await tester.tap(find.text('科目四'));
    await tester.pumpAndSettle();
    expect(find.text('400'), findsWidgets);
    await tester.scrollUntilVisible(
      find.text('题型专项'),
      240,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();

    expect(find.text('多选题'), findsOneWidget);
  });

  testWidgets('chapter card opens chapter overview', (tester) async {
    final store = await _store(tester);
    await tester.pumpWidget(_app(store));
    await tester.pump();

    await tester.scrollUntilVisible(
      find.text('交通法规与规章'),
      240,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('交通法规与规章'));
    await tester.pumpAndSettle();

    expect(find.text('开始本章'), findsOneWidget);
    expect(find.textContaining('知识点'), findsWidgets);
    expect(find.text('随机 10 题'), findsOneWidget);
  });

  testWidgets('chapter practice mode opens chapter picker', (tester) async {
    final store = await _store(tester);
    await tester.pumpWidget(_app(store));
    await tester.pump();

    await tester.scrollUntilVisible(
      find.text('章节练习'),
      180,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.text('章节练习'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('章节练习'));
    await tester.pumpAndSettle();

    expect(find.text('选择章节'), findsOneWidget);
    expect(find.text('交通信号'), findsWidgets);
  });
}
