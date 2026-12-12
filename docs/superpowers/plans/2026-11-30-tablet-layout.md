# Tablet Layout Adaptation Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Adapt the Flutter app to tablet landscape and portrait layouts, verify it, and rebuild the Android release APK.

**Architecture:** Add one shared width breakpoint and responsive shell navigation. Keep focused task screens on narrow reading columns while expanding dashboard/list screens to a bounded tablet content width.

**Tech Stack:** Flutter 3.7, Dart 2.19, Android Gradle, flutter_test

## Global Constraints

- Tablet breakpoint is `720` logical pixels.
- Tablet content max width is `1120` logical pixels with `32` logical pixels horizontal padding.
- Phone behavior remains the existing bottom-navigation experience.
- Focused forms and quiz content stay at a readable maximum width.
- Android supports large/xlarge screens, resizeable windows, portrait, and landscape.

---

### Task 1: Add Tablet Layout Regression Tests

**Files:**
- Create: `app/test/tablet_layout_test.dart`

**Interfaces:**
- Consumes: `RootShell`, `AppStore`, `StoreScope`, `MaterialApp`
- Produces: Widget tests for `1280x800` landscape and `800x1280` portrait

- [x] **Step 1: Write failing tablet shell tests**

```dart
testWidgets('tablet landscape uses side navigation', (tester) async {
  tester.binding.window.physicalSizeTestValue = const Size(1280, 800);
  tester.binding.window.devicePixelRatioTestValue = 1;
  final store = await _store(tester);
  await tester.pumpWidget(_app(store));
  await tester.pumpAndSettle();
  expect(find.byKey(const Key('tablet-navigation')), findsOneWidget);
  expect(find.byKey(const Key('phone-navigation')), findsNothing);
  expect(tester.takeException(), isNull);
});
```

- [x] **Step 2: Run the tablet tests and verify they fail**

Run: `flutter test test/tablet_layout_test.dart`

Expected: FAIL because `tablet-navigation` does not exist.

- [x] **Step 3: Retain the tests in the workspace (no Git metadata exists)**

Run: `git add app/test/tablet_layout_test.dart && git commit -m "test: cover tablet navigation"`

### Task 2: Add Shared Responsive Shell

**Files:**
- Modify: `app/lib/widgets/shell.dart`

**Interfaces:**
- Consumes: screen width from `MediaQuery.sizeOf(context).width`
- Produces: `AppBreakpoints.tablet` equal to `720.0`; `tablet-navigation` and `phone-navigation` widget keys

- [x] **Step 1: Add the shared breakpoint and side navigation**
- [x] **Step 2: Keep the existing bottom bar below the breakpoint**
- [x] **Step 3: Run tablet tests and verify navigation passes**

Run: `flutter test test/tablet_layout_test.dart`

Expected: PASS with no overflow exceptions.

### Task 3: Expand Responsive Content Primitives

**Files:**
- Modify: `app/lib/widgets/primitives.dart`

**Interfaces:**
- Consumes: `AppBreakpoints.tablet`
- Produces: responsive `PageScroll` max width and padding

- [x] **Step 1: Add a failing assertion for tablet content width**
- [x] **Step 2: Expand `PageScroll` only above the tablet breakpoint**
- [x] **Step 3: Run the focused test and the existing page tests**

Run: `flutter test test/tablet_layout_test.dart test/bank_page_test.dart`

Expected: PASS.

### Task 4: Adapt Responsive Card Grids and Sheets

**Files:**
- Modify: `app/lib/features/home/home_page.dart`
- Modify: `app/lib/features/theory/bank_page.dart`
- Modify: `app/lib/features/theory/chapter_overview_sheet.dart`
- Modify: `app/lib/features/theory/question_browser_page.dart`
- Modify: `app/lib/features/theory/question_list_page.dart`
- Modify: `app/lib/features/theory/quiz_page.dart`
- Modify: `app/lib/features/profile/profile_page.dart`

**Interfaces:**
- Consumes: `AppBreakpoints.tablet`
- Produces: tablet column counts and a bounded centered sheet container

- [x] **Step 1: Add failing grid-count tests**
- [x] **Step 2: Make responsive home subject and bank practice grids**
- [x] **Step 3: Bound modal sheets to `720` logical pixels and center them**
- [x] **Step 4: Run widget and golden screenshots**

Run: `flutter test`

Expected: PASS.

### Task 5: Enable Android Large-Screen Support

**Files:**
- Modify: `app/android/app/src/main/AndroidManifest.xml`

**Interfaces:**
- Consumes: Android manifest attributes
- Produces: large/xlarge screen support and resizeable activity

- [x] **Step 1: Add screen support declarations**
- [x] **Step 2: Build and inspect the release manifest**

Run: `flutter build apk --release`

Expected: BUILD SUCCESSFUL and `build/app/outputs/flutter-apk/app-release.apk` exists.

### Task 6: Final Verification and Artifact Checksum

**Files:**
- Verify: `app/build/app/outputs/flutter-apk/app-release.apk`

**Interfaces:**
- Consumes: release APK
- Produces: final artifact path, size, SHA-256

- [x] **Step 1: Run the full Flutter test suite**
- [x] **Step 2: Run `flutter analyze`**
- [x] **Step 3: Build the release APK**
- [x] **Step 4: Compute the SHA-256 checksum**

Run: `Get-FileHash -Algorithm SHA256 build/app/outputs/flutter-apk/app-release.apk`

Expected: one SHA-256 hash for the APK.
