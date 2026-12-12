import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:jiadao/core/repo.dart';
import 'package:jiadao/core/store.dart';
import 'package:jiadao/core/theme.dart';
import 'package:jiadao/features/theory/exam_intro_page.dart';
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

  testWidgets('模考须知页可进入答题页', (tester) async {
    final store = await _store(tester);
    await tester.pumpWidget(_app(store, const ExamIntroPage(subject: 1)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('考试须知'), findsOneWidget);
    await tester.tap(find.text('开始考试'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    expect(find.text('模拟考试'), findsWidgets);
    expect(find.textContaining('/ 100 题'), findsOneWidget);
    expect(find.text('交卷'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    await store.saveNow();
  });

  testWidgets('交卷后生成成绩报告', (tester) async {
    final store = await _store(tester);
    await tester.pumpWidget(_app(store, const QuizPage(subject: 1, mode: 'exam', seed: 7)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    await tester.tap(find.text('交卷'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('确认交卷？'), findsOneWidget);

    await tester.tap(find.text('交卷').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('成绩报告'), findsOneWidget);
    expect(find.text('薄弱章节'), findsOneWidget);
    expect(find.text('题型表现'), findsOneWidget);
    expect(find.text('薄弱知识点'), findsOneWidget);
    expect(store.data.exams.length, 1);
    expect(store.data.exams.first.score, 0);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    await store.saveNow();
  });
}
