import 'package:flutter_test/flutter_test.dart';
import 'package:jiadao/core/practice_builder.dart';
import 'package:jiadao/core/repo.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('exam selection never duplicates a question', () async {
    final repo = await ContentRepo.load();
    final qs = PracticeSetBuilder.build(
      bank: repo.km1,
      mode: PracticeMode.exam,
      count: 100,
      seed: 7,
    );

    expect(qs.length, 100);
    expect(qs.map((e) => e.id).toSet().length, 100);
  });

  test('chapter mode only selects target chapter', () async {
    final repo = await ContentRepo.load();
    final chapter = repo.km4.chapters[1];
    final qs = PracticeSetBuilder.build(
      bank: repo.km4,
      mode: PracticeMode.chapter,
      chapterId: chapter.id,
    );

    expect(qs.length, chapter.questions.length);
    expect(qs.every((q) => chapter.questions.any((e) => e.id == q.id)), isTrue);
  });

  test('type mode only selects requested type', () async {
    final repo = await ContentRepo.load();
    final qs = PracticeSetBuilder.build(
      bank: repo.km4,
      mode: PracticeMode.type,
      type: 'multiple',
      count: 12,
    );

    expect(qs.length, 12);
    expect(qs.every((q) => q.isMultiple), isTrue);
  });

  test('exam type quota includes multiple choice for subject four', () async {
    final repo = await ContentRepo.load();
    final qs = PracticeSetBuilder.build(
      bank: repo.km4,
      mode: PracticeMode.exam,
      count: 50,
      seed: 11,
    );

    expect(qs.length, 50);
    expect(qs.where((q) => q.isMultiple).length, greaterThanOrEqualTo(8));
    expect(qs.where((q) => q.isMultiple).length, lessThanOrEqualTo(15));
  });

  test('requested count is capped at available unique questions', () async {
    final repo = await ContentRepo.load();
    final chapter = repo.km1.chapters.last;
    final qs = PracticeSetBuilder.build(
      bank: repo.km1,
      mode: PracticeMode.chapter,
      chapterId: chapter.id,
      count: 1000,
    );

    expect(qs.length, chapter.questions.length);
  });
}
