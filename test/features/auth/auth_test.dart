import 'package:flutter_test/flutter_test.dart';
import 'package:kickoff/core/services/key_value_store.dart';
import 'package:kickoff/features/auth/data/auth_repository.dart';
import 'package:kickoff/features/auth/data/local_auth_repository.dart';
import 'package:kickoff/features/auth/domain/app_user.dart';
import 'package:kickoff/features/auth/presentation/auth_controller.dart';

Future<AppUser> register(
  LocalAuthRepository repo, {
  String name = 'Muhammad Ahmad',
  String email = 'ahmad@example.com',
  String phone = '03001234567',
  String password = 'secret1',
}) {
  return repo.signUp(
    name: name,
    email: email,
    phone: phone,
    password: password,
  );
}

void main() {
  group('AppUser', () {
    final user = AppUser(
      id: '1',
      name: 'Muhammad Ahmad',
      email: 'a@b.com',
      phone: '0300',
      createdAt: DateTime(2026, 1, 2),
    );
    test('derives first name and initials', () {
      expect(user.firstName, equals('Muhammad'));
      expect(user.initials, equals('MA'));
      expect(user.copyWith(name: 'Zed').initials, equals('Z'));
    });
    test('round-trips through JSON', () {
      expect(AppUser.tryFromJson(user.toJson()), equals(user));
    });
    test('damaged JSON returns null instead of throwing', () {
      expect(AppUser.tryFromJson(null), isNull);
      expect(AppUser.tryFromJson('x'), isNull);
      expect(AppUser.tryFromJson(<String, Object?>{'id': 1}), isNull);
    });
  });

  group('LocalAuthRepository.signUp', () {
    test('creates an account and signs the user in', () async {
      final store = InMemoryStore();
      final repo = LocalAuthRepository(store);
      final user = await register(repo, email: '  Ahmad@Example.COM ');
      expect(user.email, equals('ahmad@example.com'));
      expect(user.name, equals('Muhammad Ahmad'));
      expect(
        (await LocalAuthRepository(store).restoreSession())?.id,
        equals(user.id),
      );
    });

    test('rejects a duplicate email regardless of case', () async {
      final repo = LocalAuthRepository(InMemoryStore());
      await register(repo);
      await expectLater(
        () => register(repo, email: 'AHMAD@example.com'),
        throwsA(isA<AuthException>()),
      );
    });

    test('rejects invalid details even if the form was bypassed', () async {
      final repo = LocalAuthRepository(InMemoryStore());
      await expectLater(
        () => register(repo, email: 'nope'),
        throwsA(isA<AuthException>()),
      );
      await expectLater(
        () => register(repo, password: '123'),
        throwsA(isA<AuthException>()),
      );
      await expectLater(
        () => register(repo, name: ' '),
        throwsA(isA<AuthException>()),
      );
      await expectLater(
        () => register(repo, phone: '12'),
        throwsA(isA<AuthException>()),
      );
    });

    test('never stores the password in plain text', () async {
      final store = InMemoryStore();
      await register(LocalAuthRepository(store), password: 'my-secret-pass');
      expect(
        store
            .getString(LocalAuthRepository.usersKey)!
            .contains('my-secret-pass'),
        isFalse,
      );
    });

    test('gives every user a different id', () async {
      final repo = LocalAuthRepository(InMemoryStore());
      final a = await register(repo, email: 'a@x.com');
      final b = await register(repo, email: 'b@x.com');
      expect(a.id, isNot(equals(b.id)));
    });
  });

  group('LocalAuthRepository.signIn', () {
    late InMemoryStore store;
    late LocalAuthRepository repo;
    setUp(() async {
      store = InMemoryStore();
      repo = LocalAuthRepository(store);
      await register(repo);
      await repo.signOut();
    });

    test(
      'accepts the right credentials, ignoring case and spaces in the email',
      () async {
        final user = await repo.signIn(
          email: ' AHMAD@example.com ',
          password: 'secret1',
        );
        expect(user.name, equals('Muhammad Ahmad'));
      },
    );

    test('wrong password and unknown email give the same message', () async {
      Future<String> message(Future<AppUser> Function() f) async {
        try {
          await f();
        } on AuthException catch (e) {
          return e.message;
        }
        return 'no error';
      }

      final wrongPassword = await message(
        () => repo.signIn(email: 'ahmad@example.com', password: 'nope123'),
      );
      final unknown = await message(
        () => repo.signIn(email: 'who@example.com', password: 'secret1'),
      );
      expect(wrongPassword, equals(unknown));
      expect(wrongPassword, isNot(equals('no error')));
    });

    test('a failed sign in does not create a session', () async {
      try {
        await repo.signIn(email: 'ahmad@example.com', password: 'wrong!');
      } on AuthException {
        // expected
      }
      expect(await repo.restoreSession(), isNull);
    });

    test('is case sensitive for the password', () async {
      await expectLater(
        () => repo.signIn(email: 'ahmad@example.com', password: 'SECRET1'),
        throwsA(isA<AuthException>()),
      );
    });
  });

  group('LocalAuthRepository session and profile', () {
    test('signOut clears the session', () async {
      final store = InMemoryStore();
      final repo = LocalAuthRepository(store);
      await register(repo);
      await repo.signOut();
      expect(await repo.restoreSession(), isNull);
    });

    test('a session pointing at a missing account is cleaned up', () async {
      final store = InMemoryStore();
      await store.setString(LocalAuthRepository.sessionKey, 'ghost@x.com');
      final repo = LocalAuthRepository(store);
      expect(await repo.restoreSession(), isNull);
      expect(store.getString(LocalAuthRepository.sessionKey), isNull);
    });

    test('corrupted account data does not crash', () async {
      final store = InMemoryStore();
      await store.setString(LocalAuthRepository.usersKey, '{broken');
      final repo = LocalAuthRepository(store);
      expect(await repo.restoreSession(), isNull);
      await expectLater(
        () => repo.signIn(email: 'a@b.com', password: 'secret1'),
        throwsA(isA<AuthException>()),
      );
      // and a fresh account can still be created on top of it
      expect((await register(repo)).email, equals('ahmad@example.com'));
    });

    test(
      'updateProfile changes name and phone but keeps the password working',
      () async {
        final store = InMemoryStore();
        final repo = LocalAuthRepository(store);
        await register(repo);
        final updated = await repo.updateProfile(
          name: 'Ahmad K',
          phone: '03111234567',
        );
        expect(updated.name, equals('Ahmad K'));
        await repo.signOut();
        final back = await repo.signIn(
          email: 'ahmad@example.com',
          password: 'secret1',
        );
        expect(back.phone, equals('03111234567'));
      },
    );

    test('updateProfile needs a signed-in user and valid input', () async {
      final repo = LocalAuthRepository(InMemoryStore());
      await expectLater(
        () => repo.updateProfile(name: 'Zed', phone: '03001234567'),
        throwsA(isA<AuthException>()),
      );
      await register(repo);
      await expectLater(
        () => repo.updateProfile(name: '', phone: '03001234567'),
        throwsA(isA<AuthException>()),
      );
    });

    test('simulated latency really delays the call', () async {
      final repo = LocalAuthRepository(
        InMemoryStore(),
        latency: const Duration(milliseconds: 60),
      );
      final sw = Stopwatch()..start();
      await register(repo);
      expect(sw.elapsedMilliseconds, greaterThanOrEqualTo(55));
    });
  });

  group('AuthController', () {
    test('starts unknown, then restores a saved session', () async {
      final store = InMemoryStore();
      await register(LocalAuthRepository(store));
      final controller = AuthController(LocalAuthRepository(store));
      expect(controller.status, equals(AuthStatus.unknown));
      await controller.restore();
      expect(controller.status, equals(AuthStatus.signedIn));
      expect(controller.isSignedIn, isTrue);
      expect(controller.user?.firstName, equals('Muhammad'));
    });

    test('restore with no session is signed out', () async {
      final controller = AuthController(LocalAuthRepository(InMemoryStore()));
      await controller.restore();
      expect(controller.status, equals(AuthStatus.signedOut));
      expect(controller.isSignedIn, isFalse);
    });

    test('signUp then signOut then signIn works end to end', () async {
      final controller = AuthController(LocalAuthRepository(InMemoryStore()));
      expect(
        await controller.signUp(
          name: 'Muhammad Ahmad',
          email: 'a@x.com',
          phone: '03001234567',
          password: 'secret1',
        ),
        isTrue,
      );
      expect(controller.isSignedIn, isTrue);
      await controller.signOut();
      expect(controller.isSignedIn, isFalse);
      expect(controller.user, isNull);
      expect(
        await controller.signIn(email: 'a@x.com', password: 'secret1'),
        isTrue,
      );
      expect(controller.isSignedIn, isTrue);
    });

    test(
      'a failed sign in keeps the user signed out and exposes a message',
      () async {
        final controller = AuthController(LocalAuthRepository(InMemoryStore()));
        await controller.restore();
        expect(
          await controller.signIn(email: 'a@x.com', password: 'secret1'),
          isFalse,
        );
        expect(controller.status, equals(AuthStatus.signedOut));
        expect(controller.error, isNotNull);
        controller.clearError();
        expect(controller.error, isNull);
      },
    );

    test('busy is true during a request and listeners are notified', () async {
      final controller = AuthController(
        LocalAuthRepository(
          InMemoryStore(),
          latency: const Duration(milliseconds: 30),
        ),
      );
      final busyStates = <bool>[];
      controller.addListener(() => busyStates.add(controller.busy));
      await controller.signUp(
        name: 'Muhammad Ahmad',
        email: 'a@x.com',
        phone: '03001234567',
        password: 'secret1',
      );
      expect(busyStates.first, isTrue);
      expect(busyStates.last, isFalse);
      expect(controller.busy, isFalse);
    });

    test('a second submit while busy is ignored (no double account)', () async {
      final store = InMemoryStore();
      final controller = AuthController(
        LocalAuthRepository(store, latency: const Duration(milliseconds: 30)),
      );
      final first = controller.signUp(
        name: 'Muhammad Ahmad',
        email: 'a@x.com',
        phone: '03001234567',
        password: 'secret1',
      );
      final second = controller.signUp(
        name: 'Muhammad Ahmad',
        email: 'a@x.com',
        phone: '03001234567',
        password: 'secret1',
      );
      expect(await second, isFalse);
      expect(await first, isTrue);
      expect(controller.error, isNull);
    });

    test('an unexpected error becomes a friendly message', () async {
      final controller = AuthController(_BrokenRepository());
      expect(
        await controller.signIn(email: 'a@x.com', password: 'secret1'),
        isFalse,
      );
      expect(
        controller.error,
        equals('Something went wrong. Please try again.'),
      );
      expect(controller.busy, isFalse);
    });

    test('restore survives a repository failure', () async {
      final controller = AuthController(_BrokenRepository());
      await controller.restore();
      expect(controller.status, equals(AuthStatus.signedOut));
    });

    test('signOut still signs out locally if storage fails', () async {
      final controller = AuthController(_BrokenRepository());
      await controller.signOut();
      expect(controller.status, equals(AuthStatus.signedOut));
    });
  });
}

class _BrokenRepository implements AuthRepository {
  @override
  Future<AppUser?> restoreSession() => throw StateError('boom');
  @override
  Future<AppUser> signIn({required String email, required String password}) =>
      throw StateError('boom');
  @override
  Future<AppUser> signUp({
    required String name,
    required String email,
    required String phone,
    required String password,
  }) => throw StateError('boom');
  @override
  Future<AppUser> updateProfile({
    required String name,
    required String phone,
  }) => throw StateError('boom');
  @override
  Future<void> signOut() => throw StateError('boom');
}
