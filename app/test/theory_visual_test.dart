import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:jiadao/core/repo.dart';
import 'package:jiadao/core/store.dart';
import 'package:jiadao/core/theme.dart';
import 'package:jiadao/features/theory/bank_page.dart';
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

  testWidgets('theory bank home fits a mobile viewport', (tester) async {
    tester.binding.window.physicalSizeTestValue = const Size(390, 844);
    tester.binding.window.devicePixelRatioTestValue = 1;
    addTearDown(tester.binding.window.clearPhysicalSizeTestValue);
    addTearDown(tester.binding.window.clearDevicePixelRatioTestValue);
    final store = await _store(tester);

    await tester.pumpWidget(
      _app(store, Scaffold(body: const BankPage())),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    await expectLater(
      find.byType(Scaffold),
      matchesGoldenFile('goldens/theory_bank_mobile.png'),
    );
  });

  testWidgets('theory quiz feedback fits a mobile viewport', (tester) async {
    tester.binding.window.physicalSizeTestValue = const Size(390, 844);
    tester.binding.window.devicePixelRatioTestValue = 1;
    addTearDown(tester.binding.window.clearPhysicalSizeTestValue);
    addTearDown(tester.binding.window.clearDevicePixelRatioTestValue);
    final store = await _store(tester);
    final question = store.repo.km1.all.first;

    await tester.pumpWidget(
      _app(store, const QuizPage(subject: 1, mode: 'sequence')),
    );
    await tester.pump();
    await tester.tap(find.text(question.options.first).first);
    await tester.pump();

    expect(tester.takeException(), isNull);
    await expectLater(
      find.byType(Scaffold),
      matchesGoldenFile('goldens/theory_quiz_mobile.png'),
    );

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    await store.saveNow();
  });
}
