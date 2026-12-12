import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:jiadao/core/repo.dart';
import 'package:jiadao/core/store.dart';
import 'package:jiadao/core/theme.dart';
import 'package:jiadao/features/theory/quiz_page.dart';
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

  testWidgets('quiz shows knowledge point and citation after judging', (
    tester,
  ) async {
    final store = await _store(tester);
    final question = store.repo.km1.all.first;
    await tester.pumpWidget(
      _app(store, const QuizPage(subject: 1, mode: 'sequence')),
    );
    await tester.pump();

    await tester.tap(find.text(question.options.first).first);
    await tester.pump();

    expect(find.text('知识点'), findsOneWidget);
    expect(find.text('法规依据'), findsOneWidget);
    expect(find.text(question.knowledgePoint), findsWidgets);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    await store.saveNow();
  });

  testWidgets('exam answer card supports flagged questions', (tester) async {
    final store = await _store(tester);
    await tester.pumpWidget(
      _app(store, const QuizPage(subject: 1, mode: 'exam', seed: 7)),
    );
    await tester.pump();

    await tester.tap(find.byTooltip('标记疑题'));
    await tester.pump();
    await tester.tap(find.byTooltip('答题卡'));
    await tester.pumpAndSettle();

    expect(find.text('疑题'), findsWidgets);
    expect(find.text('已标记 1 题'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    await store.saveNow();
  });
}
