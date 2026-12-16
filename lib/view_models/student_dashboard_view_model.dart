import 'package:flutter/foundation.dart';

import '../app/app_config.dart';
import '../data/repositories/attendance_repository.dart';
import '../data/repositories/auth_repository.dart';
import '../data/services/location_service.dart';
import '../data/services/server_time_service.dart';
import '../domain/logic/geofence_validator.dart';
import '../domain/models/attendance_session.dart';
import '../domain/models/campus_location.dart';
import '../domain/models/security_status.dart';
import '../domain/models/user.dart';

/// ViewModel Dashboard Mahasiswa: Profil API, Geofence Kampus, & Jadwal Kelas Hari Ini.
class StudentDashboardViewModel extends ChangeNotifier {
  StudentDashboardViewModel({
    required this._authRepository,
    required this._attendanceRepository,
    required this._locationService,
    required this._serverTimeService,
  });

  final AuthRepository _authRepository;
  final AttendanceRepository _attendanceRepository;
  final LocationService _locationService;
  final ServerTimeService _serverTimeService;

  bool _isLoadingClasses = false;
  bool _isCheckingLocation = false;
  String? _classesError;
  String? _locationError;
  List<TodayClassSchedule> _classes = const <TodayClassSchedule>[];
  final Map<int, List<TodayClassSchedule>> _classesByDay =
      <int, List<TodayClassSchedule>>{};
  LocationEvaluation? _locationEvaluation;
  DeviceSecurityStatus? _deviceSecurity;

  User? get user => _authRepository.currentUser;
  bool get isLoadingClasses => _isLoadingClasses;
  bool get isCheckingLocation => _isCheckingLocation;
  String? get classesError => _classesError;
  String? get locationError => _locationError;
  List<TodayClassSchedule> get classes => _classes;
  List<TodayClassSchedule> classesForDay(int dayOfWeek) {
    final todayDow = serverNow.toLocal().weekday;
    if (dayOfWeek == todayDow) return _classes;
    return _classesByDay[dayOfWeek] ?? const <TodayClassSchedule>[];
  }
  LocationEvaluation? get locationEvaluation => _locationEvaluation;
  DeviceSecurityStatus? get deviceSecurity => _deviceSecurity;
  DateTime get serverNow => _serverTimeService.now;

  Future<void> loadAll() async {
    await Future.wait([loadTodayClasses(), refreshLocationStatus()]);
  }

  Future<void> loadTodayClasses() async {
    _isLoadingClasses = true;
    _classesError = null;
    notifyListeners();

    try {
      await _authRepository.refreshProfile();
      _classes = await _attendanceRepository.getStudentTodayClasses();
      _classesByDay[serverNow.toLocal().weekday] = _classes;
    } catch (e) {
      _classesError = 'Gagal memuat jadwal kelas: $e';
    } finally {
      _isLoadingClasses = false;
      notifyListeners();
    }
  }

  Future<void> loadClassesForDay(int dayOfWeek) async {
    if (dayOfWeek == serverNow.toLocal().weekday) {
      await loadTodayClasses();
      return;
    }
    _isLoadingClasses = true;
    _classesError = null;
    notifyListeners();

    try {
      _classesByDay[dayOfWeek] =
          await _attendanceRepository.getStudentTodayClasses(
        dayOfWeek: dayOfWeek,
      );
    } catch (e) {
      _classesError = 'Gagal memuat jadwal kelas: $e';
    } finally {
      _isLoadingClasses = false;
      notifyListeners();
    }
  }

  Future<void> refreshLocationStatus() async {
    _isCheckingLocation = true;
    _locationError = null;
    notifyListeners();

    try {
      _deviceSecurity = await _authRepository.evaluateDeviceSecurity();
      final targetCampus = _resolvePrimaryCampus();
      if (targetCampus == null) {
        _locationError = 'Lokasi kampus belum dikonfigurasi dari server.';
      } else {
        final snapshot = await _locationService.getCurrentLocation(
          referenceCampus: targetCampus,
        );
        _locationEvaluation = GeofenceValidator.evaluateLocation(
          location: snapshot,
          targetLocation: targetCampus,
          deviceSecurity: _deviceSecurity!,
          maxAllowedAccuracyMeters: AppConfig.maxGpsAccuracyMeters,
        );
      }
    } on LocationServiceException catch (e) {
      _locationError = e.message;
    } catch (e) {
      _locationError = 'Gagal memeriksa lokasi: $e';
    } finally {
      _isCheckingLocation = false;
      notifyListeners();
    }
  }

  CampusLocation? _resolvePrimaryCampus() {
    for (final cls in _classes) {
      if (cls.sessionStatus == SessionStatus.open) {
        return cls.effectiveLocation;
      }
    }
    if (_classes.isNotEmpty) {
      return _classes.first.location;
    }
    final list = _authRepository.campusLocations;
    return list.isNotEmpty ? list.first : null;
  }
}
