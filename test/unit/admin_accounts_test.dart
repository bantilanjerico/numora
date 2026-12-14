import 'package:flutter_test/flutter_test.dart';
import 'package:numora_flutter/core/accounts.dart';
import 'package:numora_flutter/core/admin_accounts.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('local administrator accounts', () {
    test('creates an admin, stores only a hash and can sign in again', () async {
      final created = await AdminAccounts.create(
        name: 'Ms. Reyes',
        username: 'Mreyes',
        password: 'numora-pass-1',
        email: 'mreyes@example.com',
      );
      expect(created.ok, isTrue);
      expect(created.account!['username'], 'mreyes');
      expect(created.account!.containsKey('passwordHash'), isFalse);

      final raw = await AdminAccounts.getAdmins();
      expect(raw['mreyes']['passwordHash'], isNot('numora-pass-1'));
      expect('${raw['mreyes']['passwordHash']}'.length, greaterThan(32));

      final login = await AdminAccounts.login('mreyes', 'numora-pass-1');
      expect(login.ok, isTrue);
      expect(login.account!['role'], 'teacher_admin');
    });

    test('login accepts an email address', () async {
      await AdminAccounts.create(name: 'Teacher', username: 'teacher1', password: 'password1', email: 'teacher@example.com');
      final login = await AdminAccounts.login('teacher@example.com', 'password1');
      expect(login.ok, isTrue);
      expect(login.account!['username'], 'teacher1');
    });

    test('rejects duplicate usernames, duplicate emails and short passwords', () async {
      await AdminAccounts.create(name: 'A', username: 'admin1', password: 'password1', email: 'a@example.com');
      final duplicate = await AdminAccounts.create(name: 'B', username: 'admin1', password: 'password2');
      expect(duplicate.ok, isFalse);
      final duplicateEmail = await AdminAccounts.create(name: 'C', username: 'admin2', password: 'password2', email: 'a@example.com');
      expect(duplicateEmail.ok, isFalse);
      final short = await AdminAccounts.create(name: 'D', username: 'admin3', password: 'short');
      expect(short.ok, isFalse);
    });

    test('an administrator username cannot impersonate a learner account', () async {
      final learner = await Accounts.createAccount(name: 'Learner', username: 'learner1', avatar: '🦊', secretCode: '1234');
      expect(learner.ok, isTrue);
      final admin = await AdminAccounts.create(name: 'Fake', username: 'learner1', password: 'password1');
      expect(admin.ok, isFalse);
      expect(admin.error, contains('learner'));
    });

    test('session survives until logout', () async {
      await AdminAccounts.create(name: 'Admin', username: 'session1', password: 'password1');
      expect(await AdminAccounts.getSession(), isNotNull);
      await AdminAccounts.logout();
      expect(await AdminAccounts.getSession(), isNull);
    });

    test('server-only mirrors never restore an offline session', () async {
      await AdminAccounts.upsertServerAdmin({'username': 'online1', 'name': 'Online', 'role': 'teacher_admin'});
      expect(await AdminAccounts.getSession(), isNull);
      final login = await AdminAccounts.login('online1', 'anything');
      expect(login.ok, isFalse);
    });

    test('wrong password is rejected', () async {
      await AdminAccounts.create(name: 'Admin', username: 'wrong1', password: 'password1');
      final login = await AdminAccounts.login('wrong1', 'password2');
      expect(login.ok, isFalse);
      expect(login.error, contains('Incorrect'));
    });
  });
}
