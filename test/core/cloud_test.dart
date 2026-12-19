import 'package:flutter_test/flutter_test.dart';
import 'package:kickoff/core/cloud/memory_remote_auth.dart';
import 'package:kickoff/core/cloud/memory_remote_store.dart';
import 'package:kickoff/core/cloud/remote_auth.dart';
import 'package:kickoff/core/cloud/remote_store.dart';

void main() {
  group('MemoryRemoteStore documents', () {
    test('set, get, merge and delete', () async {
      final s = MemoryRemoteStore();
      expect(await s.get('a/1'), isNull);
      await s.set('a/1', <String, Object?>{'x': 1, 'y': 'two'});
      expect(await s.get('a/1'), equals(<String, Object?>{'x': 1, 'y': 'two'}));
      await s.set('a/1', <String, Object?>{'x': 5}, merge: true);
      expect(await s.get('a/1'), equals(<String, Object?>{'x': 5, 'y': 'two'}));
      await s.set('a/1', <String, Object?>{'z': true});
      expect(await s.get('a/1'), equals(<String, Object?>{'z': true}));
      await s.delete('a/1');
      expect(await s.get('a/1'), isNull);
      await s.delete('a/1'); // deleting nothing is fine
    });

    test('stored data is copied, not shared', () async {
      final s = MemoryRemoteStore();
      final data = <String, Object?>{
        'list': <Object?>[1, 2],
      };
      await s.set('a/1', data);
      (data['list']! as List<Object?>).add(3);
      final read = (await s.get('a/1'))!;
      expect(read['list'], equals(<Object?>[1, 2]));
      (read['list']! as List<Object?>).add(9);
      expect((await s.get('a/1'))!['list'], equals(<Object?>[1, 2]));
    });

    test('only plain JSON values can be stored', () async {
      final s = MemoryRemoteStore();
      Object? error;
      try {
        await s.set('a/1', <String, Object?>{'when': DateTime(2026)});
      } on Object catch (e) {
        error = e;
      }
      expect(error, isNotNull);
      expect(await s.get('a/1'), isNull);
    });
  });

  group('MemoryRemoteStore queries', () {
    late MemoryRemoteStore s;
    setUp(() async {
      s = MemoryRemoteStore();
      await s.set('fans/a', <String, Object?>{
        'name': 'A',
        'points': 10,
        'team': 'x',
      });
      await s.set('fans/b', <String, Object?>{
        'name': 'B',
        'points': 30,
        'team': 'y',
      });
      await s.set('fans/c', <String, Object?>{
        'name': 'C',
        'points': 20,
        'team': 'x',
      });
      await s.set('fans/c/deep/1', <String, Object?>{'n': 1});
      await s.set('other/z', <String, Object?>{'points': 99});
    });

    test('lists one collection only, not sub-collections or others', () async {
      final docs = await s.list('fans');
      expect(docs.map((d) => d.id).toSet(), equals(<String>{'a', 'b', 'c'}));
    });

    test('filters by equality', () async {
      final docs = await s.list(
        'fans',
        query: const RemoteQuery(whereField: 'team', equals: 'x'),
      );
      expect(docs.map((d) => d.id).toSet(), equals(<String>{'a', 'c'}));
    });

    test('sorts descending and limits', () async {
      final docs = await s.list(
        'fans',
        query: const RemoteQuery(orderByDescending: 'points', limit: 2),
      );
      expect(docs.map((d) => d.id), equals(<String>['b', 'c']));
    });
  });

  group('MemoryRemoteStore live updates', () {
    test(
      'a watcher gets the current data, then every change from anyone',
      () async {
        final server = MemoryRemoteStore();
        await server.set('seats/s1', <String, Object?>{'uid': 'u1'});
        final seen = <List<String>>[];
        final sub = server
            .watch('seats')
            .listen((docs) => seen.add(docs.map((d) => d.id).toList()..sort()));
        await Future<void>.delayed(Duration.zero);
        await server.set('seats/s2', <String, Object?>{'uid': 'u2'});
        await Future<void>.delayed(Duration.zero);
        await server.delete('seats/s1');
        await Future<void>.delayed(Duration.zero);
        await sub.cancel();
        await server.set('seats/s3', <String, Object?>{'uid': 'u3'});
        await Future<void>.delayed(Duration.zero);

        expect(
          seen,
          equals(<List<String>>[
            <String>['s1'],
            <String>['s1', 's2'],
            <String>['s2'],
          ]),
        );
      },
    );

    test('watching while offline reports an error', () async {
      final s = MemoryRemoteStore()..offline = true;
      Object? error;
      final sub = s.watch('x').listen((_) {}, onError: (Object e) => error = e);
      await Future<void>.delayed(Duration.zero);
      await sub.cancel();
      expect(error, isA<RemoteStoreException>());
    });
  });

  group('MemoryRemoteStore transactions', () {
    test('all writes happen together', () async {
      final s = MemoryRemoteStore();
      await s.transaction<void>((tx) async {
        expect(await tx.get('a/1'), isNull);
        tx.set('a/1', <String, Object?>{'v': 1});
        tx.set('a/2', <String, Object?>{'v': 2});
      });
      expect(await s.get('a/1'), isNotNull);
      expect(await s.get('a/2'), isNotNull);
    });

    test('an error inside discards every write', () async {
      final s = MemoryRemoteStore();
      await expectLater(
        s.transaction<void>((tx) async {
          tx.set('a/1', <String, Object?>{'v': 1});
          throw StateError('boom');
        }),
        throwsStateError,
      );
      expect(await s.get('a/1'), isNull);
    });

    test('reading after writing is refused, like Firestore', () async {
      final s = MemoryRemoteStore();
      await expectLater(
        s.transaction<void>((tx) async {
          tx.set('a/1', <String, Object?>{'v': 1});
          await tx.get('a/1');
        }),
        throwsStateError,
      );
    });

    test(
      'two devices racing for the same document: exactly one wins',
      () async {
        final s = MemoryRemoteStore(latency: const Duration(milliseconds: 1));
        Future<bool> claim(String uid) {
          return s.transaction<bool>((tx) async {
            if (await tx.get('seats/s1') != null) return false;
            tx.set('seats/s1', <String, Object?>{'uid': uid});
            return true;
          });
        }

        final results = await Future.wait(<Future<bool>>[
          for (var i = 0; i < 8; i++) claim('u$i'),
        ]);
        expect(results.where((r) => r).length, equals(1));
        final owner = (await s.get('seats/s1'))!['uid'];
        expect(owner, equals('u${results.indexOf(true)}'));
      },
    );

    test('a failed transaction does not block the next one', () async {
      final s = MemoryRemoteStore();
      await s
          .transaction<void>((tx) async => throw StateError('x'))
          .then<void>((_) {}, onError: (Object _) {});
      await s.transaction<void>((tx) async {
        tx.set('a/1', <String, Object?>{'v': 1});
      });
      expect(await s.get('a/1'), isNotNull);
    });
  });

  group('MemoryRemoteStore failures', () {
    test('offline: every call fails with RemoteStoreException', () async {
      final s = MemoryRemoteStore()..offline = true;
      await expectLater(s.get('a/1'), throwsA(isA<RemoteStoreException>()));
      await expectLater(
        s.set('a/1', <String, Object?>{}),
        throwsA(isA<RemoteStoreException>()),
      );
      await expectLater(s.list('a'), throwsA(isA<RemoteStoreException>()));
      await expectLater(
        s.transaction<void>((tx) async {}),
        throwsA(isA<RemoteStoreException>()),
      );
    });

    test('failWrites: reads work, writes fail and change nothing', () async {
      final s = MemoryRemoteStore();
      await s.set('a/1', <String, Object?>{'v': 1});
      s.failWrites = true;
      expect(await s.get('a/1'), isNotNull);
      await expectLater(
        s.set('a/1', <String, Object?>{'v': 2}),
        throwsA(isA<RemoteStoreException>()),
      );
      await expectLater(
        s.transaction<void>((tx) async => tx.set('a/2', <String, Object?>{})),
        throwsA(isA<RemoteStoreException>()),
      );
      s.failWrites = false;
      expect((await s.get('a/1'))!['v'], equals(1));
      expect(await s.get('a/2'), isNull);
    });
  });

  group('MemoryRemoteAuth', () {
    test('create, sign out, sign in', () async {
      final auth = MemoryRemoteAuth();
      final account = await auth.createUser('Fan@Example.com', 'Secret123');
      expect(account.email, equals('fan@example.com'));
      expect(auth.current?.uid, equals(account.uid));
      await auth.signOut();
      expect(auth.current, isNull);
      final again = await auth.signIn('fan@example.com', 'Secret123');
      expect(again.uid, equals(account.uid));
    });

    test('reports Firebase style error codes', () async {
      final auth = MemoryRemoteAuth();
      await auth.createUser('a@b.co', 'Secret123');
      Future<String> codeOf(Future<Object?> f) async {
        try {
          await f;
        } on RemoteAuthException catch (e) {
          return e.code;
        }
        return 'none';
      }

      expect(
        await codeOf(auth.createUser('a@b.co', 'Secret123')),
        'email-already-in-use',
      );
      expect(
        await codeOf(auth.createUser('nope', 'Secret123')),
        'invalid-email',
      );
      expect(await codeOf(auth.createUser('c@d.co', '123')), 'weak-password');
      expect(
        await codeOf(auth.signIn('x@y.co', 'Secret123')),
        'user-not-found',
      );
      expect(
        await codeOf(auth.signIn('a@b.co', 'wrongpass')),
        'wrong-password',
      );
      auth.offline = true;
      expect(
        await codeOf(auth.signIn('a@b.co', 'Secret123')),
        'network-request-failed',
      );
    });

    test('two phones share accounts but not sessions', () async {
      final server = MemoryAuthServer();
      final phoneA = MemoryRemoteAuth(server);
      final phoneB = MemoryRemoteAuth(server);
      await phoneA.createUser('a@b.co', 'Secret123');
      expect(phoneB.current, isNull);
      final b = await phoneB.signIn('a@b.co', 'Secret123');
      expect(b.uid, equals(phoneA.current!.uid));
      await phoneA.signOut();
      expect(phoneB.current, isNotNull);
    });
  });
}
