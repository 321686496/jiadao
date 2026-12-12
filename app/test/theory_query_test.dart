import 'package:flutter_test/flutter_test.dart';
import 'package:jiadao/core/repo.dart';
import 'package:jiadao/core/theory_query.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('type filter does not leak other types', () async {
    final repo = await ContentRepo.load();
    final index = QuestionIndex.of(repo.km4);
    final list = index.filter(const QuestionFilter(subject: 4, type: 'multiple'));

    expect(list, isNotEmpty);
    expect(list.every((q) => q.isMultiple), isTrue);
  });

  test('keyword filter searches stem options explanation and knowledge point', () async {
    final repo = await ContentRepo.load();
    final index = QuestionIndex.of(repo.km1);
    final list = index.filter(const QuestionFilter(subject: 1, keyword: '安全带'));

    expect(list, isNotEmpty);
    expect(
      list.every((q) {
        final haystack = [
          q.stem,
          q.explain,
          q.knowledgePoint,
          q.tags.join(' '),
          q.options.join(' '),
        ].join(' ').toLowerCase();
        return haystack.contains('安全带');
      }),
      isTrue,
    );
  });

  test('chapter and knowledge point filters compose', () async {
    final repo = await ContentRepo.load();
    final chapter = repo.km4.chapters.first;
    final index = QuestionIndex.of(repo.km4);
    final list = index.filter(
      QuestionFilter(
        subject: 4,
        chapterId: chapter.id,
        knowledgePointId: chapter.questions.first.knowledgePointId,
      ),
    );

    expect(list, isNotEmpty);
    expect(list.every((q) => chapter.questions.any((e) => e.id == q.id)), isTrue);
  });

  test('status filters use done and favorite sets', () async {
    final repo = await ContentRepo.load();
    final index = QuestionIndex.of(repo.km1);
    final first = repo.km1.all.first;
    final list = index.filter(
      QuestionFilter(
        subject: 1,
        status: QuestionStatus.favorite,
        favorites: {first.id},
      ),
    );

    expect(list.map((e) => e.id), [first.id]);
  });

  test('question index resolves a stable id', () async {
    final repo = await ContentRepo.load();
    final index = QuestionIndex.of(repo.km1);
    final expected = repo.km1.all.last;

    expect(index.byId(expected.id)?.stem, expected.stem);
  });
}
