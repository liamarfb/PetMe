import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../data/auth_repository.dart';

/// State management autentikasi (Register, Login, Logout) mengikuti pola
/// Screen -> Provider -> Repository -> Supabase.
class AuthProvider extends ChangeNotifier {
  AuthProvider(this._repository) {
    _currentUser = _repository.currentUser;
    _authSubscription = _repository.authStateChanges.listen((authState) {
      _currentUser = authState.session?.user ?? _repository.currentUser;
      notifyListeners();
    });
  }

  final BaseAuthRepository _repository;
  StreamSubscription<AuthState>? _authSubscription;

  bool _isLoading = false;
  String? _errorMessage;
  User? _currentUser;

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  User? get currentUser => _currentUser;
  bool get isLoggedIn => _currentUser != null;

  String get userDisplayName {
    final fullName = _currentUser?.userMetadata?['full_name'] as String?;
    if (fullName != null && fullName.trim().isNotEmpty) {
      return fullName.trim();
    }
    return _currentUser?.email ?? 'Pengguna PetMe';
  }

  void clearError() {
    if (_errorMessage != null) {
      _errorMessage = null;
      notifyListeners();
    }
  }

  String? _validateEmail(String email) {
    final trimmed = email.trim();
    if (trimmed.isEmpty) {
      return 'Email tidak boleh kosong.';
    }
    final emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
    if (!emailRegex.hasMatch(trimmed)) {
      return 'Format email tidak valid.';
    }
    return null;
  }

  String? _validatePassword(String password) {
    if (password.isEmpty) {
      return 'Password tidak boleh kosong.';
    }
    if (password.length < 6) {
      return 'Password minimal 6 karakter.';
    }
    return null;
  }

  Future<bool> register({
    required String fullName,
    required String email,
    required String password,
  }) async {
    final trimmedName = fullName.trim();
    if (trimmedName.isEmpty) {
      _setError('Nama lengkap tidak boleh kosong.');
      return false;
    }

    final emailError = _validateEmail(email);
    if (emailError != null) {
      _setError(emailError);
      return false;
    }

    final passwordError = _validatePassword(password);
    if (passwordError != null) {
      _setError(passwordError);
      return false;
    }

    _setLoading(true);
    try {
      final response = await _repository.signUp(
        email: email.trim(),
        password: password,
        fullName: trimmedName,
      );
      _currentUser = response.session?.user ?? _repository.currentUser;
      _errorMessage = null;
      return true;
    } on AuthException catch (e) {
      _errorMessage = _mapAuthException(e);
      return false;
    } on SocketException {
      _errorMessage =
          'Tidak ada koneksi internet. Periksa jaringan Anda lalu coba lagi.';
      return false;
    } on TimeoutException {
      _errorMessage = 'Koneksi ke server habis waktu. Silakan coba lagi.';
      return false;
    } catch (e) {
      _errorMessage = _mapUnexpectedError(e);
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> login({
    required String email,
    required String password,
  }) async {
    final emailError = _validateEmail(email);
    if (emailError != null) {
      _setError(emailError);
      return false;
    }

    final passwordError = _validatePassword(password);
    if (passwordError != null) {
      _setError(passwordError);
      return false;
    }

    _setLoading(true);
    try {
      final response = await _repository.signIn(
        email: email.trim(),
        password: password,
      );
      _currentUser =
          response.session?.user ?? response.user ?? _repository.currentUser;
      _errorMessage = null;
      return true;
    } on AuthException catch (e) {
      _errorMessage = _mapAuthException(e);
      return false;
    } on SocketException {
      _errorMessage =
          'Tidak ada koneksi internet. Periksa jaringan Anda lalu coba lagi.';
      return false;
    } on TimeoutException {
      _errorMessage = 'Koneksi ke server habis waktu. Silakan coba lagi.';
      return false;
    } catch (e) {
      _errorMessage = _mapUnexpectedError(e);
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> logout() async {
    _setLoading(true);
    try {
      await _repository.signOut();
      _currentUser = null;
      _errorMessage = null;
      return true;
    } on AuthException catch (e) {
      _errorMessage = _mapAuthException(e);
      return false;
    } on SocketException {
      _errorMessage =
          'Gagal keluar karena tidak ada koneksi internet. Coba lagi nanti.';
      return false;
    } on TimeoutException {
      _errorMessage = 'Koneksi ke server habis waktu. Silakan coba lagi.';
      return false;
    } catch (e) {
      _errorMessage = _mapUnexpectedError(e);
      return false;
    } finally {
      _setLoading(false);
    }
  }

  void _setError(String message) {
    _errorMessage = message;
    notifyListeners();
  }

  void _setLoading(bool value) {
    _isLoading = value;
    if (value) {
      _errorMessage = null;
    }
    notifyListeners();
  }

  String _mapAuthException(AuthException e) {
    final msg = e.message.toLowerCase();
    if (msg.contains('invalid login credentials')) {
      return 'Email atau password salah.';
    }
    if (msg.contains('user already registered') ||
        msg.contains('already exists')) {
      return 'Email sudah terdaftar. Silakan masuk menggunakan akun tersebut.';
    }
    if (msg.contains('email not confirmed')) {
      return 'Email belum diverifikasi. Silakan periksa kotak masuk Anda.';
    }
    if (msg.contains('network') ||
        msg.contains('socket') ||
        msg.contains('failed to fetch') ||
        msg.contains('clientexception')) {
      return 'Tidak dapat terhubung ke server Supabase. Periksa koneksi internet Anda lalu coba lagi.';
    }
    return e.message.isNotEmpty
        ? e.message
        : 'Autentikasi gagal. Silakan coba lagi.';
  }

  String _mapUnexpectedError(Object error) {
    final text = error.toString().toLowerCase();
    if (text.contains('socketexception') ||
        text.contains('failed host lookup') ||
        text.contains('failed to fetch') ||
        text.contains('clientexception') ||
        text.contains('network') ||
        text.contains('connection refused') ||
        text.contains('connection reset')) {
      return 'Tidak dapat terhubung ke server. Pastikan koneksi internet aktif.';
    }
    return 'Terjadi kesalahan yang tidak terduga. Silakan coba lagi.';
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    super.dispose();
  }
}
