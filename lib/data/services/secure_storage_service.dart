import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Abstraksi penyimpanan aman terenkripsi untuk token, device_id, dan face embedding.
abstract class SecureStorageService {
  Future<void> saveAccessToken(String token);
  Future<String?> readAccessToken();
  Future<void> deleteAccessToken();

  Future<void> saveDeviceId(String deviceId);
  Future<String?> readDeviceId();

  Future<void> saveFaceEmbedding(String userId, List<double> embedding);
  Future<List<double>?> readFaceEmbedding(String userId);
  Future<void> deleteFaceEmbedding(String userId);

  Future<void> saveReminderEnabled(bool enabled);
  Future<bool?> readReminderEnabled();
}

/// Implementasi produksi menggunakan Keystore (Android) dan Keychain (iOS).
class FlutterSecureStorageService implements SecureStorageService {
  FlutterSecureStorageService({FlutterSecureStorage? storage})
    : _storage =
          storage ??
          const FlutterSecureStorage(
            aOptions: AndroidOptions(),
            iOptions: IOSOptions(
              accessibility: KeychainAccessibility.first_unlock,
            ),
          );

  final FlutterSecureStorage _storage;
  final Map<String, String> _fallback = <String, String>{};

  static const String _tokenKey = 'yukhadir_access_token';
  static const String _deviceIdKey = 'yukhadir_bound_device_id';
  static const String _reminderKey = 'yukhadir_reminder_enabled';
  static String _faceKey(String userId) => 'yukhadir_face_embedding_$userId';

  Future<void> _safeWrite(String key, String value) async {
    _fallback[key] = value;
    try {
      await _storage.write(key: key, value: value);
    } on MissingPluginException {
      // Fallback in-memory saat berjalan di widget test atau desktop non-plugin.
    }
  }

  Future<String?> _safeRead(String key) async {
    try {
      return await _storage.read(key: key);
    } on MissingPluginException {
      return _fallback[key];
    }
  }

  Future<void> _safeDelete(String key) async {
    _fallback.remove(key);
    try {
      await _storage.delete(key: key);
    } on MissingPluginException {
      // Abaikan pada lingkungan tanpa plugin native.
    }
  }

  @override
  Future<void> saveAccessToken(String token) => _safeWrite(_tokenKey, token);

  @override
  Future<String?> readAccessToken() => _safeRead(_tokenKey);

  @override
  Future<void> deleteAccessToken() => _safeDelete(_tokenKey);

  @override
  Future<void> saveDeviceId(String deviceId) =>
      _safeWrite(_deviceIdKey, deviceId);

  @override
  Future<String?> readDeviceId() => _safeRead(_deviceIdKey);

  @override
  Future<void> saveFaceEmbedding(String userId, List<double> embedding) =>
      _safeWrite(_faceKey(userId), jsonEncode(embedding));

  @override
  Future<List<double>?> readFaceEmbedding(String userId) async {
    final raw = await _safeRead(_faceKey(userId));
    if (raw == null || raw.isEmpty) return null;
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded.map((e) => (e as num).toDouble()).toList(growable: false);
  }

  @override
  Future<void> deleteFaceEmbedding(String userId) =>
      _safeDelete(_faceKey(userId));

  @override
  Future<void> saveReminderEnabled(bool enabled) =>
      _safeWrite(_reminderKey, enabled ? '1' : '0');

  @override
  Future<bool?> readReminderEnabled() async {
    final raw = await _safeRead(_reminderKey);
    if (raw == null) return null;
    return raw == '1';
  }
}

/// Implementasi memori sementara untuk keperluan unit test & widget test.
class InMemorySecureStorageService implements SecureStorageService {
  final Map<String, String> _store = <String, String>{};

  @override
  Future<void> saveAccessToken(String token) async {
    _store['token'] = token;
  }

  @override
  Future<String?> readAccessToken() async => _store['token'];

  @override
  Future<void> deleteAccessToken() async {
    _store.remove('token');
  }

  @override
  Future<void> saveDeviceId(String deviceId) async {
    _store['device_id'] = deviceId;
  }

  @override
  Future<String?> readDeviceId() async => _store['device_id'];

  @override
  Future<void> saveFaceEmbedding(String userId, List<double> embedding) async {
    _store['face_$userId'] = jsonEncode(embedding);
  }

  @override
  Future<List<double>?> readFaceEmbedding(String userId) async {
    final raw = _store['face_$userId'];
    if (raw == null) return null;
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded.map((e) => (e as num).toDouble()).toList(growable: false);
  }

  @override
  Future<void> deleteFaceEmbedding(String userId) async {
    _store.remove('face_$userId');
  }

  @override
  Future<void> saveReminderEnabled(bool enabled) async {
    _store['reminder_enabled'] = enabled ? '1' : '0';
  }

  @override
  Future<bool?> readReminderEnabled() async {
    final raw = _store['reminder_enabled'];
    if (raw == null) return null;
    return raw == '1';
  }
}
