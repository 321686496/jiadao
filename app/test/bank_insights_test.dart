import 'package:flutter_test/flutter_test.dart';
import 'package:jiadao/core/bank_insights.dart';
import 'package:jiadao/core/repo.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('chapter totals equal theory bank total', () async {
    final repo = await ContentRepo.load();
    final stats = BankInsights.chapterStats(repo.km1);

    expect(stats.fold<int>(0, (sum, item) => sum + item.total), repo.km1.all.length);
  });

  test('type totals equal theory bank total', () async {
    final repo = await ContentRepo.load();
    final stats = BankInsights.typeStats(repo.km4);

    expect(stats.fold<int>(0, (sum, item) => sum + item.total), repo.km4.all.length);
    expect(stats.any((item) => item.type == 'multiple'), isTrue);
  });

  test('weakest knowledge points sort by ascending accuracy', () async {
    final repo = await ContentRepo.load();
    final items = BankInsights.weakestKnowledgePoints(repo.km1, limit: 5);

    expect(items.length, lessThanOrEqualTo(5));
    for (var i = 1; i < items.length; i++) {
      expect(items[i - 1].accuracy, lessThanOrEqualTo(items[i].accuracy));
    }
  });
}
