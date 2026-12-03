import 'package:campus_notify/data/secure_token_store.dart';
import 'package:campus_notify/data/token_store.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/security_fakes.dart';

class _Storage extends Fake implements FlutterSecureStorage {
  final values = <String, String>{};
  final deleted = <String>[];
  String? failWrite;
  String? failDelete;
  bool failRead = false;

  @override
  dynamic noSuchMethod(Invocation invocation) {
    final key = invocation.namedArguments[#key] as String;
    switch (invocation.memberName) {
      case #write:
        if (key == failWrite) {
          return Future<void>.error(StateError('SYNTHETIC_PRIVATE_DETAILS'));
        }
        values[key] = invocation.namedArguments[#value] as String;
        return Future<void>.value();
      case #read:
        if (failRead) {
          return Future<String?>.error(StateError('SYNTHETIC_PRIVATE_DETAILS'));
        }
        return Future<String?>.value(values[key]);
      case #delete:
        deleted.add(key);
        if (key == failDelete) {
          return Future<void>.error(StateError('SYNTHETIC_PRIVATE_DETAILS'));
        }
        values.remove(key);
        return Future<void>.value();
      default:
        return super.noSuchMethod(invocation);
    }
  }
}

void main() {
  group('TokenStore contract and SecureTokenStore', () {
    test('logout menghapus access dan refresh pada fake', () async {
      final TokenStore store = FakeTokenStore();
      await store.save(access: 'fixture-access', refresh: 'fixture-refresh');
      expect(await store.readAccess(), 'fixture-access');
      expect(await store.readRefresh(), 'fixture-refresh');
      await store.clear();
      await store.clear();
      expect(await store.readAccess(), isNull);
      expect(await store.readRefresh(), isNull);
    });

    test(
      'secure implementation saves pair and deletes credentials only',
      () async {
        final storage = _Storage()
          ..values.addAll({
            'ai_api_key': 'fixture-key',
            'ai_daily_usage': '12',
          });
        final TokenStore store = SecureTokenStore(storage: storage);
        await store.save(access: 'fixture-access', refresh: 'fixture-refresh');
        expect(await store.readAccess(), 'fixture-access');
        expect(await store.readRefresh(), 'fixture-refresh');
        await store.clear();
        expect(storage.values, {'ai_daily_usage': '12'});
        expect(storage.deleted, [
          'access_token',
          'refresh_token',
          'ai_api_key',
        ]);
      },
    );

    test('empty token pair is rejected before writing', () async {
      final storage = _Storage();
      final store = SecureTokenStore(storage: storage);
      for (final pair in [('', 'fixture-refresh'), ('fixture-access', '   ')]) {
        await expectLater(
          store.save(access: pair.$1, refresh: pair.$2),
          throwsArgumentError,
        );
      }
      expect(storage.values, isEmpty);
    });

    test('failed second write rolls back a partial token pair', () async {
      final storage = _Storage()..failWrite = 'refresh_token';
      final store = SecureTokenStore(storage: storage);
      await expectLater(
        store.save(access: 'fixture-access', refresh: 'fixture-refresh'),
        throwsA(isA<TokenStorageException>()),
      );
      expect(storage.values, isEmpty);
      expect(storage.deleted, ['access_token', 'refresh_token', 'ai_api_key']);
    });

    test(
      'deletion failure still attempts every credential and reports failure',
      () async {
        final storage = _Storage()
          ..values.addAll({
            'access_token': 'fixture-access',
            'refresh_token': 'fixture-refresh',
            'ai_api_key': 'fixture-key',
          })
          ..failDelete = 'access_token';
        await expectLater(
          SecureTokenStore(storage: storage).clear(),
          throwsA(isA<TokenStorageException>()),
        );
        expect(storage.deleted, [
          'access_token',
          'refresh_token',
          'ai_api_key',
        ]);
        expect(storage.values.keys, ['access_token']);
      },
    );

    test('read errors expose only a fixed storage error', () async {
      final storage = _Storage()..failRead = true;
      final store = SecureTokenStore(storage: storage);
      for (final read in [store.readAccess, store.readRefresh]) {
        await expectLater(
          read(),
          throwsA(
            isA<TokenStorageException>().having(
              (error) => error.toString(),
              'redaction',
              isNot(contains('SYNTHETIC_PRIVATE_DETAILS')),
            ),
          ),
        );
      }
    });
  });
}
