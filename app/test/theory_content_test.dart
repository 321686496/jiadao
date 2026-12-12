import 'package:flutter_test/flutter_test.dart';
import 'package:jiadao/core/models.dart';
import 'package:jiadao/core/repo.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('theory bank reaches the 900 question content target', () async {
    final repo = await ContentRepo.load();

    expect(repo.km1.all.length, 500);
    expect(repo.km4.all.length, 400);
    expect(repo.km1.all.length + repo.km4.all.length, 900);
  });

  test('every published question is complete and unique', () async {
    final repo = await ContentRepo.load();
    final all = <Question>[...repo.km1.all, ...repo.km4.all];

    expect(all.map((e) => e.id).toSet().length, all.length);
    expect(all.map((e) => e.stem.trim()).toSet().length, all.length);
    for (final q in all) {
      expect(q.stem.trim(), isNotEmpty, reason: q.id);
      expect(q.explain.trim(), isNotEmpty, reason: q.id);
      expect(q.citation.trim(), isNotEmpty, reason: q.id);
      expect(q.knowledgePointId.trim(), isNotEmpty, reason: q.id);
      expect(q.knowledgePoint.trim(), isNotEmpty, reason: q.id);
      expect(q.difficulty, inInclusiveRange(1, 3), reason: q.id);
      expect(q.sourceType, 'original', reason: q.id);
      expect(q.reviewStatus, 'published', reason: q.id);
    }
  });

  test('all question types satisfy their answer shape', () async {
    final repo = await ContentRepo.load();
    final all = <Question>[...repo.km1.all, ...repo.km4.all];

    for (final q in all) {
      expect(q.options.length, greaterThanOrEqualTo(2), reason: q.id);
      expect(q.answer, isNotEmpty, reason: q.id);
      expect(q.answer.toSet().length, q.answer.length, reason: q.id);
      for (final index in q.answer) {
        expect(index, inInclusiveRange(0, q.options.length - 1), reason: q.id);
      }
      if (q.type == 'single') {
        expect(q.answer.length, 1, reason: q.id);
      } else if (q.type == 'judge') {
        expect(q.options.length, 2, reason: q.id);
        expect(q.answer.length, 1, reason: q.id);
      } else if (q.type == 'multiple') {
        expect(q.options.length, greaterThanOrEqualTo(3), reason: q.id);
        expect(q.answer.length, greaterThanOrEqualTo(2), reason: q.id);
      } else {
        fail('未知题型 ${q.type}: ${q.id}');
      }
    }
  });

  test('subject one keeps exam-valid question types', () async {
    final repo = await ContentRepo.load();

    expect(repo.km1.all.every((q) => !q.isMultiple), isTrue);
    expect(repo.km1.all.any((q) => q.isMultiple), isFalse);
  });

  test('subject four contains all three exam-valid question types', () async {
    final repo = await ContentRepo.load();

    expect(repo.km4.all.any((q) => !q.isMultiple && !q.isJudge), isTrue);
    expect(repo.km4.all.any((q) => q.isMultiple), isTrue);
    expect(repo.km4.all.any((q) => q.isJudge), isTrue);
  });
}
