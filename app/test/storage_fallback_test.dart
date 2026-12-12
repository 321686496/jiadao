import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jiadao/core/repo.dart';
import 'package:jiadao/core/store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('本机存储插件不可用时仍能正常启动（鸿蒙兜底）', () async {
    const channel = MethodChannel('plugins.flutter.io/shared_preferences');
    final messenger = TestDefaultBinaryMessengerBinding.instance!.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (call) async {
      throw MissingPluginException('shared_preferences unavailable');
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

    final repo = await ContentRepo.load();
    final store = await AppStore.load(repo);

    expect(store.storageOk, isFalse);
    expect(store.storageError, isNotNull);
    // 内存兜底仍可读写学习数据
    store.data.streak.days = 3;
    await store.saveNow();
    expect(store.data.streak.days, 3);
    expect(store.storageOk, isFalse);
  });
}
