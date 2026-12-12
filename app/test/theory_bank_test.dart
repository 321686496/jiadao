import 'package:flutter_test/flutter_test.dart';
import 'package:jiadao/core/models.dart';
import 'package:jiadao/core/repo.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('manifest loads both subjects and ordered chapters', () async {
    final repo = await ContentRepo.load();

    expect(
      repo.km1.chapters.map((e) => e.id),
      ['km1-c1', 'km1-c2', 'km1-c3', 'km1-c4', 'km1-c5'],
    );
    expect(
      repo.km4.chapters.map((e) => e.id),
      ['km4-c1', 'km4-c2', 'km4-c3', 'km4-c4'],
    );
  });

  test('question metadata has safe fallbacks', () {
    final q = Question.fromJson({
      'id': 'km1-test',
      'type': 'single',
      'stem': '测试',
      'options': ['A', 'B'],
      'answer': [0],
      'explain': '解析',
      'tags': ['测试'],
    });

    expect(q.knowledgePointId, '');
    expect(q.knowledgePoint, '');
    expect(q.difficulty, 2);
    expect(q.citation, '');
    expect(q.sourceType, 'original');
    expect(q.reviewStatus, 'published');
    expect(q.media, isNull);
  });

  test('legacy law field maps to citation', () {
    final q = Question.fromJson({
      'id': 'km1-test',
      'type': 'judge',
      'stem': '测试',
      'options': ['正确', '错误'],
      'answer': [0],
      'explain': '解析',
      'law': '《道路交通安全法》第一条',
      'tags': ['测试'],
    });

    expect(q.citation, '《道路交通安全法》第一条');
  });
}
