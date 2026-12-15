import 'package:flutter/foundation.dart';

import '../data/models/api_exception.dart';
import '../data/repositories/auth_repository.dart';
import '../domain/models/user.dart';

/// ViewModel autentikasi global (Login, Device Binding, & State Sesi Aktif).
class AuthViewModel extends ChangeNotifier {
  AuthViewModel({required this._authRepository});

  final AuthRepository _authRepository;

  bool _isInitializing = true;
  bool _isLoading = false;
  String? _errorMessage;
  String? _errorCode;
  String? _infoMessage;

  bool get isInitializing => _isInitializing;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  String? get errorCode => _errorCode;
  String? get infoMessage => _infoMessage;
  User? get currentUser => _authRepository.currentUser;
  bool get isAuthenticated => _authRepository.isAuthenticated;
  bool get isMockMode => _authRepository.isMockMode;

  Future<void> initialize() async {
    _isInitializing = true;
    notifyListeners();
    try {
      await _authRepository.restoreSession();
    } finally {
      _isInitializing = false;
      notifyListeners();
    }
  }

  Future<bool> login({
    required String identifier,
    required String password,
  }) async {
    final trimmedId = identifier.trim();
    if (trimmedId.isEmpty || password.isEmpty) {
      _errorMessage = 'NIM/NIDN dan kata sandi wajib diisi.';
      _errorCode = 'VALIDATION_ERROR';
      _infoMessage = null;
      notifyListeners();
      return false;
    }

    _isLoading = true;
    _errorMessage = null;
    _errorCode = null;
    _infoMessage = null;
    notifyListeners();

    try {
      await _authRepository.login(identifier: trimmedId, password: password);
      return true;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      _errorCode = e.code;
      return false;
    } catch (e) {
      _errorMessage = 'Gagal masuk: $e';
      _errorCode = 'UNKNOWN_ERROR';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Dipanggil setelah pendaftaran wajah selesai agar router masuk ke Dashboard Mahasiswa.
  void notifyUserUpdated() {
    notifyListeners();
  }

  void resetDemoBindings() {
    _authRepository.resetDemoBindings();
    _errorMessage = null;
    _errorCode = null;
    _infoMessage = 'Ikatan perangkat demo direset. Sekarang kamu bisa mencoba login akun mahasiswa lain.';
    notifyListeners();
  }

  Future<void> logout() async {
    await _authRepository.logout();
    _errorMessage = null;
    _errorCode = null;
    _infoMessage = null;
    notifyListeners();
  }
}
