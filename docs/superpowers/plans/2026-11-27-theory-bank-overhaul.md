# Theory Bank Overhaul Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Rebuild the theory question bank as a 900-question, queryable, diagnosable content system and upgrade the bank, browser, quiz, wrong-book, favorite, and exam-result experiences.

**Architecture:** A manifest-driven loader feeds a validated in-memory theory bank. Focused query, practice-set, and insight services separate selection/statistics from UI. The existing stable question IDs remain the persistence key, while new per-question progress data enables type, knowledge-point, and weak-point diagnostics.

**Tech Stack:** Flutter 3.7 / Dart 2.19, built-in JSON assets, `shared_preferences`, Flutter widget/unit tests, PowerShell validation commands.

## Global Constraints

- Do not add Flutter packages; retain the existing SDK-only UI approach.
- Do not use Dart 3 syntax: no records, patterns, class modifiers, or sealed classes.
- Keep all content offline and embedded under `app/assets/data/`.
- Keep existing question IDs stable.
- Preserve true exam rules: subject 1 is 100 questions / 45 minutes / 1 point / 90 pass; subject 4 is 50 questions / 30 minutes / 2 points / 90 pass.
- Subject 1 contains only `single` and `judge` questions. Subject 4 contains `single`, `multiple`, and `judge`.
- Every published question must have a non-empty explanation, citation, knowledge point, difficulty, source type, and review status.
- New legal content is original and cites public laws, regulations, or national standards; do not copy commercial question-bank text.
- The repository has no `.git`; do not initialize Git or create commits. Each task ends with a passing test/analyzer checkpoint instead.

---

### Task 1: Manifest-Driven Theory Bank

**Files:**
- Create: `app/assets/data/theory_manifest.json`
- Modify: `app/lib/core/models.dart`
- Modify: `app/lib/core/repo.dart`
- Modify: `app/pubspec.yaml`
- Test: `app/test/theory_bank_test.dart`

**Interfaces:**
- Produces: `Question.knowledgePointId`, `Question.knowledgePoint`, `Question.difficulty`, `Question.citation`, `Question.sourceType`, `Question.reviewStatus`, `Question.media`.
- Produces: `KnowledgePoint(id, title)`, `TheoryManifest.load()`, `ContentRepo.bank(int)`.
- Consumes: existing chapter JSON files.

- [ ] **Step 1: Write failing manifest/model tests**

```dart
test('manifest loads both subjects and ordered chapters', () async {
  final repo = await ContentRepo.load();
  expect(repo.km1.chapters.map((e) => e.id), ['km1-c1', 'km1-c2', 'km1-c3', 'km1-c4', 'km1-c5']);
  expect(repo.km4.chapters.map((e) => e.id), ['km4-c1', 'km4-c2', 'km4-c3', 'km4-c4']);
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
  expect(q.difficulty, 2);
  expect(q.sourceType, 'original');
  expect(q.reviewStatus, 'published');
});
```

- [ ] **Step 2: Run the failing tests**

Run: `flutter test test/theory_bank_test.dart`
Expected: FAIL because metadata getters and manifest loading do not exist.

- [ ] **Step 3: Add manifest asset and models**

Create `theory_manifest.json` with schema version 2, content version `2026.11`, both exam configurations, and the nine existing chapter filenames in curriculum order. Add `KnowledgePoint`; add the fields above to `Question`; parse `citation` with fallback to legacy `law`; parse `media` into a typed optional object.

- [ ] **Step 4: Replace hard-coded chapter loading**

Load `theory_manifest.json`, iterate subjects and chapter filenames, build `TheoryBank` from manifest metadata, and retain per-chapter failure isolation. Remove the hard-coded `loadChapters(1, 5)` and `loadChapters(4, 4)` calls.

- [ ] **Step 5: Run tests**

Run: `flutter test test/theory_bank_test.dart`
Expected: PASS.

---

### Task 2: Query, Practice Builder, and Insights

**Files:**
- Create: `app/lib/core/theory_query.dart`
- Create: `app/lib/core/practice_builder.dart`
- Create: `app/lib/core/bank_insights.dart`
- Modify: `app/lib/features/theory/quiz_page.dart`
- Test: `app/test/theory_query_test.dart`
- Test: `app/test/practice_builder_test.dart`

**Interfaces:**
- Produces: `QuestionFilter(subject, chapterId, knowledgePointId, type, status, keyword, difficulty)`.
- Produces: `QuestionIndex.of(TheoryBank)` with `filter(QuestionFilter)` and `byId(String)`.
- Produces: `PracticeMode`, `PracticeRequest`, `PracticeSetBuilder.build(...)`.
- Produces: `BankInsights.typeStats(subject)`, `chapterStats(subject)`, `weakestKnowledgePoints(subject, limit)`.
- Consumes: `TheoryBank`, `AppStore`.

- [ ] **Step 1: Write failing selection tests**

```dart
test('type filter does not leak other types', () async {
  final repo = await ContentRepo.load();
  final index = QuestionIndex.of(repo.km4);
  final list = index.filter(const QuestionFilter(subject: 4, type: 'multiple'));
  expect(list, isNotEmpty);
  expect(list.every((q) => q.isMultiple), isTrue);
});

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
```

- [ ] **Step 2: Run the failing tests**

Run: `flutter test test/theory_query_test.dart test/practice_builder_test.dart`
Expected: FAIL because the services are undefined.

- [ ] **Step 3: Implement the focused services**

Implement case-insensitive keyword matching across stem, options, explanation, tags, and knowledge point. Implement deterministic shuffling with the existing seed convention. Build exam sets by type quota while never duplicating IDs. Keep all set-building out of widgets.

- [ ] **Step 4: Add insight tests and implementation**

Test that chapter totals equal the sum of their questions, type totals equal the bank total, and the weakest knowledge point sorts by ascending accuracy with a deterministic tie-break.

- [ ] **Step 5: Rewire quiz selection**

Replace `_build()` selection branches with one `PracticeSetBuilder.build(...)` call while preserving the existing constructor parameters and sequence cursor behavior.

- [ ] **Step 6: Run tests**

Run: `flutter test test/theory_query_test.dart test/practice_builder_test.dart test/exam_flow_test.dart`
Expected: PASS.

---

### Task 3: Per-Question Progress and Weakness Data

**Files:**
- Modify: `app/lib/core/models.dart`
- Modify: `app/lib/core/store.dart`
- Test: `app/test/core_test.dart`

**Interfaces:**
- Produces: `QuestionProgress(attempts, correct, lastAnsweredAt)`.
- Produces: `UserData.questionProgress`.
- Produces: `AppStore.questionProgressOf(String)`, `AppStore.questionAccuracy(String)`.
- Consumes: existing `SubjectProgress`, `WrongRec`, and `recordPracticeAnswer`.

- [ ] **Step 1: Add failing persistence tests**

```dart
test('per-question progress survives encode/decode', () {
  final data = UserData();
  data.questionProgress['km1-0001'] = QuestionProgress(attempts: 3, correct: 2, lastAnsweredAt: 123);
  final decoded = UserData.decode(data.encode());
  expect(decoded.questionProgress['km1-0001']!.attempts, 3);
  expect(decoded.questionProgress['km1-0001']!.correct, 2);
});

test('recording an answer updates subject and question progress', () async {
  final repo = await ContentRepo.load();
  final store = await AppStore.load(repo);
  final q = repo.km1.all.first;
  store.recordPracticeAnswer(q, 1, true);
  expect(store.questionProgressOf(q.id).attempts, 1);
  expect(store.questionProgressOf(q.id).correct, 1);
});
```

- [ ] **Step 2: Run failing tests**

Run: `flutter test test/core_test.dart`
Expected: FAIL because `QuestionProgress` does not exist.

- [ ] **Step 3: Implement the backward-compatible model and store update**

Add the progress map and parse missing data as an empty map. Update `recordPracticeAnswer` to increment per-question attempts/correct and write `lastAnsweredAt`.

- [ ] **Step 4: Run tests**

Run: `flutter test test/core_test.dart`
Expected: PASS.

---

### Task 4: Metadata Migration and Content Validation

**Files:**
- Create: `docs/theory-content-sources.md`
- Modify: all nine `app/assets/data/chapters_km*_c*.json`
- Create: `app/test/theory_content_test.dart`
- Modify: `app/test/core_test.dart`

**Interfaces:**
- Consumes: manifest and expanded `Question` schema.
- Produces: every existing question migrated to `citation`, `knowledgePointId`, `knowledgePoint`, `difficulty`, `sourceType`, `reviewStatus`, `media`.

- [ ] **Step 1: Write the failing content audit test**

```dart
test('every published question is complete and unique', () async {
  final repo = await ContentRepo.load();
  final all = [...repo.km1.all, ...repo.km4.all];
  expect(repo.km1.all.length, 500);
  expect(repo.km4.all.length, 400);
  expect(all.map((e) => e.id).toSet().length, all.length);
  expect(all.map((e) => e.stem.trim()).toSet().length, all.length);
  for (final q in all) {
    expect(q.explain.trim(), isNotEmpty, reason: q.id);
    expect(q.citation.trim(), isNotEmpty, reason: q.id);
    expect(q.knowledgePointId.trim(), isNotEmpty, reason: q.id);
    expect(q.knowledgePoint.trim(), isNotEmpty, reason: q.id);
    expect(q.difficulty, inInclusiveRange(1, 3), reason: q.id);
    expect(q.reviewStatus, 'published', reason: q.id);
  }
});
```

- [ ] **Step 2: Run the failing audit**

Run: `flutter test test/theory_content_test.dart`
Expected: FAIL with current counts and missing citations.

- [ ] **Step 3: Migrate the 540 existing questions**

Use a one-off Node transform under `tools/theory_pipeline/` to rename `law` to `citation`, add stable knowledge-point IDs derived from chapter ID plus normalized tag groups, add difficulty heuristics, and set `sourceType: "original"`, `reviewStatus: "published"`, and `media: null`. For chapter 5 and subject 4, fill missing citations from the public source catalog with the closest applicable law, standard, or safety-operation basis.

- [ ] **Step 4: Add the public source catalog**

Document exact source titles and URLs for the Road Traffic Safety Law, implementation regulations, driver-license provisions, demerit rules, traffic-sign national standards, and relevant public safety guidance. State that question wording is original.

- [ ] **Step 5: Run migration and tests**

Run: `node tools/theory_pipeline/migrate_existing.mjs`
Expected: prints nine files updated and no duplicate IDs.

Run: `flutter test test/theory_content_test.dart`
Expected: still FAIL only on the 500/400 counts until Tasks 5 and 6.

---

### Task 5: Subject 1 Content Expansion to 500 Questions

**Files:**
- Modify: `app/assets/data/chapters_km1_c1.json` through `chapters_km1_c5.json`
- Test: `app/test/theory_content_test.dart`

**Interfaces:**
- Consumes: migrated schema.
- Produces: 36 new original questions per chapter, with IDs after each existing range.

Exact count target:

```text
km1-c1: 70 existing + 36 = 106
km1-c2: 70 existing + 36 = 106
km1-c3: 60 existing + 36 = 96
km1-c4: 60 existing + 36 = 96
km1-c5: 60 existing + 36 = 96
total: 500
```

- [ ] **Step 1: Add one known-answer test per new knowledge point**

Add assertions for representative new questions covering registration, signals, following distance, demerit periods, and vehicle instrumentation. Include exact expected answer indexes.

- [ ] **Step 2: Run the failing assertions**

Run: `flutter test test/theory_content_test.dart --plain-name "subject 1 expansion"`
Expected: FAIL because the referenced IDs do not exist.

- [ ] **Step 3: Author 180 original subject-1 questions**

Add 36 questions to each chapter using stable sequential IDs after the existing range. Use a mix of single and judge questions, include scenario stems and distractor analysis, and cite the exact public source. Do not create multiple-choice questions for subject 1.

- [ ] **Step 4: Validate subject 1**

Run: `flutter test test/theory_content_test.dart --plain-name "subject 1 expansion"`
Expected: PASS; subject 1 count is 500, type constraints hold, IDs and stems are unique.

---

### Task 6: Subject 4 Content Expansion to 400 Questions

**Files:**
- Modify: `app/assets/data/chapters_km4_c1.json` through `chapters_km4_c4.json`
- Test: `app/test/theory_content_test.dart`

**Interfaces:**
- Consumes: migrated schema.
- Produces: 45 new original questions per chapter, with IDs after each existing range.

Exact count target:

```text
km4-c1: 60 existing + 45 = 105
km4-c2: 60 existing + 45 = 105
km4-c3: 50 existing + 45 = 95
km4-c4: 50 existing + 45 = 95
total: 400
```

- [ ] **Step 1: Add exact expansion assertions**

Add tests for at least one new multiple-choice question in each chapter and exact final counts.

- [ ] **Step 2: Run the failing expansion tests**

Run: `flutter test test/theory_content_test.dart --plain-name "subject 4 expansion"`
Expected: FAIL because final counts are below 400.

- [ ] **Step 3: Author 180 original subject-4 questions**

Add 45 per chapter with mixed single, multiple, and judge questions. Emphasize safe-operation judgments, adverse weather, emergencies, and crash handling. Every multiple-choice question must have at least two correct indexes.

- [ ] **Step 4: Validate subject 4 and full bank**

Run: `flutter test test/theory_content_test.dart`
Expected: PASS with counts 500 and 400, no duplicate IDs or stems, and complete metadata.

---

### Task 5/6 completion checkpoint

- [ ] Run `flutter test test/theory_content_test.dart test/core_test.dart`
- [ ] Run `flutter analyze`
- [ ] Confirm `900` total questions with `rg -o '"id": "km[14]-' app/assets/data/chapters_km* | wc -l` equivalent in PowerShell.

---

### Task 7: Theory Bank Home Redesign

**Files:**
- Modify: `app/lib/features/theory/bank_page.dart`
- Create: `app/lib/features/theory/chapter_overview_sheet.dart`
- Create: `app/lib/features/theory/question_browser_page.dart`
- Modify: `app/lib/core/logic.dart`
- Test: `app/test/bank_page_test.dart`
- Test: `app/test/question_browser_test.dart`

**Interfaces:**
- Consumes: `QuestionIndex`, `PracticeSetBuilder`, `BankInsights`, `PracticeRequest`.
- Produces: subject segmented control, progress hero, search entry, type specialty cards, practice modes, chapter map, chapter overview sheet, browser page.

- [ ] **Step 1: Write failing bank widget tests**

```dart
testWidgets('bank shows subject totals and type specialties', (tester) async {
  await tester.pumpWidget(_app(await _store()));
  expect(find.text('科目一'), findsWidgets);
  expect(find.text('单选题'), findsOneWidget);
  expect(find.text('判断题'), findsOneWidget);
  expect(find.text('500'), findsWidgets);
});

testWidgets('chapter card opens overview sheet', (tester) async {
  await tester.pumpWidget(_app(await _store()));
  await tester.tap(find.text('交通法规与规章'));
  await tester.pumpAndSettle();
  expect(find.textContaining('本章'), findsWidgets);
});
```

- [ ] **Step 2: Run failing tests**

Run: `flutter test test/bank_page_test.dart`
Expected: FAIL because the new labels and sheet do not exist.

- [ ] **Step 3: Implement the bank home**

Replace the compact four-stat layout and duplicated mode grid with:

1. subject switch;
2. dark hero card showing completion, accuracy, recommended count, and weak point;
3. four statistics;
4. search bar and filter chips;
5. exam card;
6. type specialty cards;
7. six practice modes with real counts;
8. chapter cards with progress, accuracy, and knowledge-point count.

Keep the existing visual tokens and `PageScroll` max-width behavior.

- [ ] **Step 4: Implement the chapter overview sheet**

Show chapter title, total/done/accuracy, type breakdown, knowledge points, `开始本章`, `错题重做`, and `随机 10 题` actions.

- [ ] **Step 5: Run widget tests**

Run: `flutter test test/bank_page_test.dart`
Expected: PASS.

---

### Task 8: Searchable Question Browser and Filters

**Files:**
- Modify: `app/lib/features/theory/question_browser_page.dart`
- Modify: `app/lib/features/theory/question_list_page.dart`
- Test: `app/test/question_browser_test.dart`

**Interfaces:**
- Consumes: `QuestionFilter`, `QuestionIndex`, `AppStore`.
- Produces: keyword search, type/chapter/difficulty/status filter sheet, question result list, detail sheet.

- [ ] **Step 1: Write failing browser tests**

```dart
testWidgets('keyword search narrows the question list', (tester) async {
  await tester.pumpWidget(_app(await _store(), const QuestionBrowserPage(subject: 1)));
  await tester.enterText(find.byType(TextField), '安全带');
  await tester.pump();
  expect(find.textContaining('安全带'), findsWidgets);
});

testWidgets('type filter can show only multiple-choice questions', (tester) async {
  await tester.pumpWidget(_app(await _store(), const QuestionBrowserPage(subject: 4)));
  await tester.tap(find.text('多选题'));
  await tester.pumpAndSettle();
  expect(find.text('单选题'), findsNothing);
});
```

- [ ] **Step 2: Run failing tests**

Run: `flutter test test/question_browser_test.dart`
Expected: FAIL because the page has no search/filter UI.

- [ ] **Step 3: Implement browser and detail**

Use a debounced text controller or synchronous in-memory filter. Show result count, filter chips, and rows with type, knowledge point, completion, accuracy, and favorite state. Tap opens a detail sheet with answer, explanation, citation, and start-from-here action.

- [ ] **Step 4: Extend wrong/favorite list filters**

Reuse the browser filter model for wrong and favorite lists; keep the current detail sheet interactions.

- [ ] **Step 5: Run tests**

Run: `flutter test test/question_browser_test.dart`
Expected: PASS.

---

### Task 9: Quiz, Answer Card, and Result Diagnostics

**Files:**
- Modify: `app/lib/features/theory/quiz_page.dart`
- Modify: `app/lib/features/theory/exam_result_page.dart`
- Test: `app/test/quiz_page_test.dart`
- Test: `app/test/exam_flow_test.dart`

**Interfaces:**
- Consumes: `Question.knowledgePoint`, `Question.citation`, `Question.difficulty`, per-question progress, `PracticeRequest`.
- Produces: enriched question header, citation card, knowledge point, historical accuracy, exam-flag state, answer-card legend, type-aware result stats.

- [ ] **Step 1: Write failing quiz tests**

```dart
testWidgets('quiz shows knowledge point and citation after judging', (tester) async {
  await tester.pumpWidget(_app(await _store(), const QuizPage(subject: 1, mode: 'sequence')));
  await tester.tap(find.textContaining('取得什么').first);
  await tester.pump();
  expect(find.textContaining('知识点'), findsOneWidget);
  expect(find.textContaining('法规依据'), findsOneWidget);
});

testWidgets('exam answer card supports flagged questions', (tester) async {
  await tester.pumpWidget(_app(await _store(), const QuizPage(subject: 1, mode: 'exam', seed: 7)));
  await tester.tap(find.byTooltip('标记疑题'));
  await tester.tap(find.byIcon(Icons.grid_view_rounded).first);
  expect(find.text('疑题'), findsOneWidget);
});
```

- [ ] **Step 2: Run failing tests**

Run: `flutter test test/quiz_page_test.dart`
Expected: FAIL on missing metadata and flag controls.

- [ ] **Step 3: Upgrade quiz page**

Add metadata to the question header, a citation block, knowledge-point label, historical accuracy in practice, and `Set<String> _flagged` in exam mode. Add answer-card legend and flag filtering.

- [ ] **Step 4: Add result diagnostics**

Add type accuracy and weakest knowledge-point rows to `ExamResultPage`; retain chapter diagnostics and wrong-review cards.

- [ ] **Step 5: Run tests**

Run: `flutter test test/quiz_page_test.dart test/exam_flow_test.dart`
Expected: PASS.

---

### Task 10: Full Verification and Visual QA

**Files:**
- Modify: `app/test/core_test.dart`
- Modify: `docs/superpowers/specs/2026-11-27-theory-bank-overhaul-design.md` only if implementation reveals a mismatch.

**Interfaces:**
- Consumes: all prior tasks.
- Produces: verified implementation and updated counts.

- [ ] **Step 1: Run the full test suite**

Run: `flutter test`
Expected: all tests PASS.

- [ ] **Step 2: Run static analysis**

Run: `flutter analyze`
Expected: `No issues found` or only pre-existing non-theory warnings documented in the final response.

- [ ] **Step 3: Run content audit**

Run a PowerShell count and duplicate audit against `app/assets/data/chapters_km*_c*.json`.
Expected: subject 1 `500`, subject 4 `400`, total `900`, duplicate IDs `0`, duplicate stems `0`, missing metadata `0`.

- [ ] **Step 4: Render key screens at mobile width**

Run the Flutter test renderer or app screenshot flow already used by the project at 390×844 and verify:

- bank home scrolls without horizontal overflow;
- type cards and filter chips remain tappable at large text scale;
- long stems wrap;
- multi-select confirmation remains visible;
- feedback/citation cards do not clip;
- dark mode contrast remains readable.

- [ ] **Step 5: Report outcome**

Report exact test counts, analyzer result, final subject counts, changed files, and any remaining content-review caveats.
