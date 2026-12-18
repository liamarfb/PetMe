import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:petme_uas/features/auth/data/auth_repository.dart';
import 'package:petme_uas/features/auth/presentation/providers/auth_provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _FakeUserRecord {
  _FakeUserRecord({
    required this.user,
    required this.password,
  });

  final User user;
  final String password;
}

class FakeAuthRepository implements BaseAuthRepository {
  final Map<String, _FakeUserRecord> _usersByEmail = {};
  final StreamController<AuthState> _controller =
      StreamController<AuthState>.broadcast();

  User? _currentUser;
  bool simulateOffline = false;
  int signUpCalls = 0;
  int signInCalls = 0;
  int signOutCalls = 0;

  @override
  User? get currentUser => _currentUser;

  @override
  Stream<AuthState> get authStateChanges => _controller.stream;

  @override
  Future<AuthResponse> signUp({
    required String email,
    required String password,
    required String fullName,
  }) async {
    signUpCalls++;
    if (simulateOffline) {
      throw const SocketException('Failed host lookup');
    }

    final normalizedEmail = email.trim().toLowerCase();
    if (_usersByEmail.containsKey(normalizedEmail)) {
      throw const AuthException('User already registered');
    }

    final user = User(
      id: 'user-${_usersByEmail.length + 1}',
      appMetadata: const {},
      userMetadata: {'full_name': fullName.trim()},
      aud: 'authenticated',
      createdAt: DateTime.now().toIso8601String(),
      email: normalizedEmail,
    );
    final session = Session(
      accessToken: 'fake-access-token',
      tokenType: 'bearer',
      user: user,
    );

    _usersByEmail[normalizedEmail] = _FakeUserRecord(
      user: user,
      password: password,
    );
    _currentUser = user;
    _controller.add(AuthState(AuthChangeEvent.signedIn, session));

    return AuthResponse(session: session, user: user);
  }

  @override
  Future<AuthResponse> signIn({
    required String email,
    required String password,
  }) async {
    signInCalls++;
    if (simulateOffline) {
      throw const SocketException('Failed host lookup');
    }

    final normalizedEmail = email.trim().toLowerCase();
    final record = _usersByEmail[normalizedEmail];
    if (record == null || record.password != password) {
      throw const AuthException('Invalid login credentials');
    }

    final session = Session(
      accessToken: 'fake-access-token',
      tokenType: 'bearer',
      user: record.user,
    );
    _currentUser = record.user;
    _controller.add(AuthState(AuthChangeEvent.signedIn, session));

    return AuthResponse(session: session, user: record.user);
  }

  @override
  Future<void> signOut() async {
    signOutCalls++;
    if (simulateOffline) {
      throw const SocketException('Failed host lookup');
    }

    _currentUser = null;
    _controller.add(const AuthState(AuthChangeEvent.signedOut, null));
  }

  Future<void> dispose() async {
    await _controller.close();
  }
}

void main() {
  late FakeAuthRepository fakeRepository;
  late AuthProvider authProvider;

  setUp(() {
    fakeRepository = FakeAuthRepository();
    authProvider = AuthProvider(fakeRepository);
  });

  tearDown(() async {
    authProvider.dispose();
    await fakeRepository.dispose();
  });

  group('Validasi input Register', () {
    test('gagal jika nama lengkap kosong', () async {
      final result = await authProvider.register(
        fullName: '   ',
        email: 'liam@petme.id',
        password: 'password123',
      );

      expect(result, isFalse);
      expect(authProvider.isLoggedIn, isFalse);
      expect(authProvider.errorMessage, isNotNull);
      expect(fakeRepository.signUpCalls, 0);
    });

    test('gagal jika email kosong atau format tidak valid', () async {
      final emptyEmail = await authProvider.register(
        fullName: 'Liam Arta',
        email: '',
        password: 'password123',
      );
      expect(emptyEmail, isFalse);
      expect(authProvider.errorMessage, isNotNull);

      final invalidEmail = await authProvider.register(
        fullName: 'Liam Arta',
        email: 'bukan-email',
        password: 'password123',
      );
      expect(invalidEmail, isFalse);
      expect(authProvider.errorMessage, isNotNull);
      expect(fakeRepository.signUpCalls, 0);
    });

    test('gagal jika password kurang dari 6 karakter', () async {
      final result = await authProvider.register(
        fullName: 'Liam Arta',
        email: 'liam@petme.id',
        password: '12345',
      );

      expect(result, isFalse);
      expect(authProvider.isLoggedIn, isFalse);
      expect(authProvider.errorMessage, contains('6 karakter'));
      expect(fakeRepository.signUpCalls, 0);
    });
  });

  group('Validasi input Login', () {
    test('gagal jika email kosong atau password kurang dari 6 karakter',
        () async {
      final emptyEmail = await authProvider.login(
        email: '',
        password: 'password123',
      );
      expect(emptyEmail, isFalse);
      expect(authProvider.errorMessage, isNotNull);

      final shortPassword = await authProvider.login(
        email: 'liam@petme.id',
        password: '123',
      );
      expect(shortPassword, isFalse);
      expect(authProvider.errorMessage, contains('6 karakter'));
      expect(fakeRepository.signInCalls, 0);
    });
  });

  group('Alur Register, Login, Offline, dan Logout', () {
    test('register berhasil mengautentikasi user dan menyimpan full_name',
        () async {
      final result = await authProvider.register(
        fullName: 'Liam Arta Febrio',
        email: 'liam@petme.id',
        password: 'password123',
      );

      expect(result, isTrue);
      expect(authProvider.isLoading, isFalse);
      expect(authProvider.isLoggedIn, isTrue);
      expect(authProvider.errorMessage, isNull);
      expect(authProvider.userDisplayName, 'Liam Arta Febrio');
      expect(authProvider.currentUser?.email, 'liam@petme.id');
      expect(fakeRepository.signUpCalls, 1);
    });

    test('login gagal saat kredensial salah dan berhasil saat kredensial benar',
        () async {
      await authProvider.register(
        fullName: 'Liam Arta Febrio',
        email: 'liam@petme.id',
        password: 'password123',
      );
      await authProvider.logout();

      final wrongPassword = await authProvider.login(
        email: 'liam@petme.id',
        password: 'salahpassword',
      );
      expect(wrongPassword, isFalse);
      expect(authProvider.isLoggedIn, isFalse);
      expect(authProvider.errorMessage, contains('Email atau password salah'));

      final validLogin = await authProvider.login(
        email: 'liam@petme.id',
        password: 'password123',
      );
      expect(validLogin, isTrue);
      expect(authProvider.isLoggedIn, isTrue);
      expect(authProvider.errorMessage, isNull);
    });

    test('penanganan error jaringan (offline) tidak menyebabkan crash',
        () async {
      fakeRepository.simulateOffline = true;

      final registerResult = await authProvider.register(
        fullName: 'Liam Arta Febrio',
        email: 'offline@petme.id',
        password: 'password123',
      );
      expect(registerResult, isFalse);
      expect(authProvider.isLoggedIn, isFalse);
      expect(authProvider.errorMessage, contains('koneksi internet'));

      final loginResult = await authProvider.login(
        email: 'offline@petme.id',
        password: 'password123',
      );
      expect(loginResult, isFalse);
      expect(authProvider.isLoggedIn, isFalse);
      expect(authProvider.errorMessage, contains('koneksi internet'));
    });

    test('logout berhasil menghapus sesi dan mengembalikan isLoggedIn ke false',
        () async {
      await authProvider.register(
        fullName: 'Liam Arta Febrio',
        email: 'liam@petme.id',
        password: 'password123',
      );
      expect(authProvider.isLoggedIn, isTrue);

      final logoutResult = await authProvider.logout();

      expect(logoutResult, isTrue);
      expect(authProvider.isLoading, isFalse);
      expect(authProvider.isLoggedIn, isFalse);
      expect(authProvider.currentUser, isNull);
      expect(authProvider.errorMessage, isNull);
      expect(fakeRepository.signOutCalls, 1);
    });
  });
}
