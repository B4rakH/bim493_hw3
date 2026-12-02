import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import 'package:bim493_hw3/data/profile_store.dart';

void main() {
  setUp(() {
    // Fresh in-memory storage instead of the device's real preferences.
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  test('nickname is null until saved, then reads back', () async {
    final store = SharedPrefsProfileStore();
    expect(await store.getNickname(), isNull);

    await store.setNickname('Burak');
    expect(await store.getNickname(), 'Burak');

    await store.setNickname('Melih'); // renaming overwrites
    expect(await store.getNickname(), 'Melih');
  });

  test('tag is 4 lowercase hex chars', () async {
    final tag = await SharedPrefsProfileStore().getTag();
    expect(tag, matches(RegExp(r'^[0-9a-f]{4}$')));
  });

  test('tag is generated once and kept across app restarts', () async {
    final first = await SharedPrefsProfileStore().getTag();
    // A new store instance on the same storage = the app started again.
    final afterRestart = await SharedPrefsProfileStore().getTag();
    expect(afterRestart, first);
  });

  test('renaming does not change the tag', () async {
    final store = SharedPrefsProfileStore();
    final tag = await store.getTag();
    await store.setNickname('Burak');
    await store.setNickname('Melih');
    expect(await store.getTag(), tag);
  });
}
