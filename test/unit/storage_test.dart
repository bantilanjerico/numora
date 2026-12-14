import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:numora_flutter/core/storage.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Store resilience', () {
    test('readJsonMap returns null for missing keys', () async {
      expect(await Store.instance.readJsonMap('nope'), isNull);
    });

    test('readJsonMap returns null for corrupted JSON instead of throwing', () async {
      await Store.instance.writeString('broken', '{not json!!');
      expect(await Store.instance.readJsonMap('broken'), isNull);
    });

    test('readJsonList returns null for wrong shapes instead of throwing', () async {
      await Store.instance.writeString('wrong', '"a string, not a list"');
      expect(await Store.instance.readJsonList('wrong'), isNull);
    });

    test('writeJson + readJsonMap round-trips a nested map', () async {
      final map = {'a': 1, 'b': [1, 2, 3], 'c': {'nested': true}};
      await Store.instance.writeJson('roundtrip', map);
      final back = await Store.instance.readJsonMap('roundtrip');
      expect(back?['a'], 1);
      expect(back?['b'], [1, 2, 3]);
      expect((back?['c'] as Map)['nested'], isTrue);
    });

    test('remove deletes the key', () async {
      await Store.instance.writeString('gone', 'x');
      await Store.instance.remove('gone');
      expect(await Store.instance.readString('gone'), isNull);
    });
  });
}
