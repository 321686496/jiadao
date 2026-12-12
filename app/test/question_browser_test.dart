import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:jiadao/core/repo.dart';
import 'package:jiadao/core/store.dart';
import 'package:jiadao/core/theme.dart';
import 'package:jiadao/features/theory/question_browser_page.dart';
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

Widget _app(AppStore store, Widget home) {
  return StoreScope(
    store: store,
    child: MaterialApp(theme: AppTheme.build(false), home: home),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('keyword search narrows the question list', (tester) async {
    final store = await _store(tester);
    await tester.pumpWidget(
      _app(store, const QuestionBrowserPage(subject: 1)),
    );
    await tester.pump();

    await tester.enterText(find.byType(TextField), '安全带');
    await tester.pump();

    expect(find.text('安全带'), findsWidgets);
    expect(find.textContaining('搜索到'), findsOneWidget);
  });

  testWidgets('empty search shows a clear empty state', (tester) async {
    final store = await _store(tester);
    await tester.pumpWidget(
      _app(store, const QuestionBrowserPage(subject: 1)),
    );
    await tester.pump();

    await tester.enterText(find.byType(TextField), '绝对不存在的题干关键词');
    await tester.pump();

    expect(find.text('没有找到题目'), findsOneWidget);
  });

  testWidgets('type filter shows multiple-choice questions for subject four', (
    tester,
  ) async {
    final store = await _store(tester);
    await tester.pumpWidget(
      _app(store, const QuestionBrowserPage(subject: 4)),
    );
    await tester.pump();

    await tester.tap(find.text('多选'));
    await tester.pumpAndSettle();

    expect(find.text('多选题'), findsWidgets);
    expect(find.text('单选题'), findsNothing);
  });
}
