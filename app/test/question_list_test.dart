import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:jiadao/core/repo.dart';
import 'package:jiadao/core/store.dart';
import 'package:jiadao/core/theme.dart';
import 'package:jiadao/features/theory/question_list_page.dart';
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

  testWidgets('favorite list can filter by question type', (tester) async {
    final store = await _store(tester);
    final single = store.repo.km4.all.firstWhere((q) => q.type == 'single');
    final multiple = store.repo.km4.all.firstWhere((q) => q.isMultiple);
    store.data.favorites
      ..add(single.id)
      ..add(multiple.id);
    store.notifyListeners();

    await tester.pumpWidget(
      _app(
        store,
        const QuestionListPage(wrong: false, title: '收藏夹'),
      ),
    );
    await tester.pump();

    expect(find.text('多选'), findsWidgets);
    await tester.tap(find.text('多选').first);
    await tester.pumpAndSettle();

    expect(find.text(multiple.stem), findsWidgets);
    expect(find.text(single.stem), findsNothing);
  });
}
