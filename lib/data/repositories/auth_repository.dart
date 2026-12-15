import '../../domain/models/campus_location.dart';
import '../../domain/models/security_status.dart';
import '../../domain/models/user.dart';
import '../models/api_models.dart';
import '../services/api_service.dart';
import '../services/device_security_service.dart';
import '../services/mock_api_service.dart';
import '../services/secure_storage_service.dart';

/// Repository autentikasi, sinkronisasi profil API, Device Binding, & penyimpanan wajah terenkripsi.
class AuthRepository {
  AuthRepository({
    required this._apiService,
    required this._secureStorage,
    required this._deviceSecurityService,
  });

  final ApiService _apiService;
  final SecureStorageService _secureStorage;
  final DeviceSecurityService _deviceSecurityService;

  User? _currentUser;
  String? _accessToken;
  String? _deviceId;
  List<CampusLocation> _campusLocations = const <CampusLocation>[];
  List<double>? _cachedFaceEmbedding;

  User? get currentUser => _currentUser;
  List<CampusLocation> get campusLocations => _campusLocations;
  List<double>? get cachedFaceEmbedding => _cachedFaceEmbedding;
  bool get isAuthenticated => _currentUser != null && _accessToken != null;

  /// Mengembalikan `true` jika berjalan dengan MockApiService (mode demo).
  bool get isMockMode => _apiService is MockApiService;

  String requireToken() {
    final token = _accessToken;
    if (token == null) {
      throw StateError('Pengguna belum login.');
    }
    return token;
  }

  Future<String> requireDeviceId() async {
    if (_deviceId != null) return _deviceId!;
    final sec = await _deviceSecurityService.evaluateSecurity();
    _deviceId = sec.deviceId;
    return sec.deviceId;
  }

  Future<DeviceSecurityStatus> evaluateDeviceSecurity() {
    return _deviceSecurityService.evaluateSecurity();
  }

  /// Mencoba memulihkan sesi tersimpan saat aplikasi dibuka.
  Future<User?> restoreSession() async {
    final token = await _secureStorage.readAccessToken();
    if (token == null || token.isEmpty) return null;

    final deviceId = await requireDeviceId();
    try {
      final profile = await _apiService.getMyProfile(
        accessToken: token,
        deviceId: deviceId,
      );
      _accessToken = token;
      _currentUser = profile.user;
      _campusLocations = profile.campusLocations;
      if (profile.faceEmbedding != null) {
        _cachedFaceEmbedding = profile.faceEmbedding;
        await _secureStorage.saveFaceEmbedding(
          profile.user.id,
          profile.faceEmbedding!,
        );
      } else {
        _cachedFaceEmbedding = await _secureStorage.readFaceEmbedding(
          profile.user.id,
        );
      }
      return _currentUser;
    } catch (_) {
      await _secureStorage.deleteAccessToken();
      return null;
    }
  }

  /// Login sekaligus mengikat akun mahasiswa ke `device_id` perangkat.
  Future<User> login({
    required String identifier,
    required String password,
  }) async {
    final security = await _deviceSecurityService.evaluateSecurity();
    _deviceId = security.deviceId;

    final result = await _apiService.login(
      identifier: identifier,
      password: password,
      deviceId: security.deviceId,
      deviceName: security.deviceName,
    );

    _accessToken = result.accessToken;
    _currentUser = result.user;
    _campusLocations = result.campusLocations;
    await _secureStorage.saveAccessToken(result.accessToken);

    if (result.faceEmbedding != null) {
      _cachedFaceEmbedding = result.faceEmbedding;
      await _secureStorage.saveFaceEmbedding(
        result.user.id,
        result.faceEmbedding!,
      );
    } else {
      _cachedFaceEmbedding = await _secureStorage.readFaceEmbedding(
        result.user.id,
      );
    }

    return result.user;
  }

  /// Menyimpan centroid embedding 3-sudut ke server dan mengunci profil wajah.
  Future<User> enrollFace({
    required List<double> centroidEmbedding,
    required int sampleCount,
  }) async {
    final token = requireToken();
    final deviceId = await requireDeviceId();
    final updatedUser = await _apiService.enrollFace(
      accessToken: token,
      deviceId: deviceId,
      embedding: centroidEmbedding,
      sampleCount: sampleCount,
    );
    _currentUser = updatedUser;
    _cachedFaceEmbedding = centroidEmbedding;
    await _secureStorage.saveFaceEmbedding(updatedUser.id, centroidEmbedding);
    return updatedUser;
  }

  Future<UserProfileBundle> refreshProfile() async {
    final token = requireToken();
    final deviceId = await requireDeviceId();
    final profile = await _apiService.getMyProfile(
      accessToken: token,
      deviceId: deviceId,
    );
    _currentUser = profile.user;
    _campusLocations = profile.campusLocations;
    if (profile.faceEmbedding != null) {
      _cachedFaceEmbedding = profile.faceEmbedding;
      await _secureStorage.saveFaceEmbedding(
        profile.user.id,
        profile.faceEmbedding!,
      );
    }
    return profile;
  }

  /// Reset ikatan perangkat khusus mode demo agar penguji dapat mencoba ganti akun di 1 HP.
  void resetDemoBindings() {
    final api = _apiService;
    if (api is MockApiService) {
      api.resetDemoDeviceBindings();
    }
  }

  Future<void> logout() async {
    final token = _accessToken;
    if (token != null) {
      try {
        final deviceId = await requireDeviceId();
        await _apiService.logout(accessToken: token, deviceId: deviceId);
      } catch (_) {
        // Tetap bersihkan sesi lokal walau jaringan offline atau token sudah expired.
      }
    }
    _accessToken = null;
    _currentUser = null;
    _cachedFaceEmbedding = null;
    await _secureStorage.deleteAccessToken();
  }
}
