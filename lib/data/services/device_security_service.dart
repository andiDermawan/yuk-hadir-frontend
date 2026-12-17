import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/services.dart';
import 'package:safe_device/safe_device.dart';
import 'package:uuid/uuid.dart';

import '../../domain/models/security_status.dart';
import 'secure_storage_service.dart';

/// Layanan pengidentifikasi perangkat unik (Device Binding) & cek integritas perangkat.
class DeviceSecurityService {
  DeviceSecurityService({
    required this._secureStorage,
    DeviceInfoPlugin? deviceInfo,
    this._skipPlatformChecks = false,
  }) : _deviceInfo = deviceInfo ?? DeviceInfoPlugin();

  final SecureStorageService _secureStorage;
  final DeviceInfoPlugin _deviceInfo;
  final bool _skipPlatformChecks;

  /// Mengambil atau membuat pengenal perangkat persisten serta mengecek root/jailbreak/mock.
  Future<DeviceSecurityStatus> evaluateSecurity({
    bool skipPlatformChecks = false,
  }) async {
    final bypassChecks =
        _skipPlatformChecks ||
        skipPlatformChecks ||
        !(Platform.isAndroid || Platform.isIOS);
    final identity = await _resolveDeviceIdentity(bypassChecks: bypassChecks);
    if (bypassChecks) {
      return DeviceSecurityStatus(
        deviceId: identity.deviceId,
        deviceName: identity.deviceName,
        isJailbrokenOrRooted: false,
        isMockLocationEnabled: false,
        isRealDevice: true,
        isDeveloperModeEnabled: false,
      );
    }

    var isJailbroken = false;
    var isMockLocation = false;
    var isRealDevice = true;
    var isDevMode = false;

    try {
      isJailbroken = await SafeDevice.isJailBroken;
      isMockLocation = await SafeDevice.isMockLocation;
      isRealDevice = await SafeDevice.isRealDevice;
      isDevMode = await SafeDevice.isDevelopmentModeEnable;
    } on MissingPluginException {
      // Fallback aman saat berjalan di lingkungan unit test / desktop non-mobile.
    } on PlatformException {
      // Abaikan error platform spesifik dan andalkan pengecekan geolocator + server.
    }

    return DeviceSecurityStatus(
      deviceId: identity.deviceId,
      deviceName: identity.deviceName,
      isJailbrokenOrRooted: isJailbroken,
      isMockLocationEnabled: isMockLocation,
      isRealDevice: isRealDevice,
      isDeveloperModeEnabled: isDevMode,
    );
  }

  Future<({String deviceId, String deviceName})> _resolveDeviceIdentity({
    required bool bypassChecks,
  }) async {
    var storedId = await _secureStorage.readDeviceId();
    var deviceName = 'Perangkat YUKHADIR!';

    if (!bypassChecks) {
      try {
        if (Platform.isAndroid) {
          if (storedId != null && storedId.startsWith('android_')) {
            // Migrasi ID lama berbasis Build.ID (yang kembar antarperangkat) ke UUID unik.
            storedId = null;
          }
          final info = await _deviceInfo.androidInfo;
          deviceName = '${info.brand} ${info.model}'.trim();
        } else if (Platform.isIOS) {
          final info = await _deviceInfo.iosInfo;
          deviceName = '${info.name} (${info.utsname.machine})'.trim();
          storedId ??= info.identifierForVendor != null
              ? 'ios_${info.identifierForVendor}'
              : null;
        }
      } on MissingPluginException {
        // Lingkungan test / non-mobile.
      } on PlatformException {
        // Fallback ke UUID persisten jika platform channel gagal.
      }
    }

    if (storedId == null || storedId.isEmpty) {
      storedId = 'dev_${const Uuid().v4()}';
    }
    await _secureStorage.saveDeviceId(storedId);
    return (deviceId: storedId, deviceName: deviceName);
  }
}
