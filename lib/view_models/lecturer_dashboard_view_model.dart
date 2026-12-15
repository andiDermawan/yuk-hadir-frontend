import 'package:flutter/foundation.dart';

import '../data/models/api_exception.dart';
import '../data/repositories/attendance_repository.dart';
import '../data/repositories/auth_repository.dart';
import '../data/services/server_time_service.dart';
import '../domain/models/attendance_session.dart';
import '../domain/models/campus_location.dart';
import '../domain/models/user.dart';

/// ViewModel Dashboard & Kontrol Sesi Dosen (Buka/Tutup Sesi, Monitor, & Manual Fallback).
class LecturerDashboardViewModel extends ChangeNotifier {
  LecturerDashboardViewModel({
    required this._authRepository,
    required this._attendanceRepository,
    required this._serverTimeService,
  });

  final AuthRepository _authRepository;
  final AttendanceRepository _attendanceRepository;
  final ServerTimeService _serverTimeService;

  bool _isLoading = false;
  bool _isActionBusy = false;
  String? _errorMessage;
  List<TodayClassSchedule> _classes = const <TodayClassSchedule>[];
  List<SessionStudentRosterItem> _roster = const <SessionStudentRosterItem>[];

  User? get user => _authRepository.currentUser;
  List<CampusLocation> get campusLocations => _authRepository.campusLocations;
  bool get isLoading => _isLoading;
  bool get isActionBusy => _isActionBusy;
  String? get errorMessage => _errorMessage;
  List<TodayClassSchedule> get classes => _classes;
  List<SessionStudentRosterItem> get roster => _roster;
  DateTime get serverNow => _serverTimeService.now;

  Future<void> loadClasses() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _classes = await _attendanceRepository.getLecturerTodayClasses();
    } catch (e) {
      _errorMessage = 'Gagal memuat jadwal mengajar: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> openSession({
    required String classId,
    required String locationId,
    required int durationMinutes,
    required int lateToleranceMinutes,
  }) async {
    _isActionBusy = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _attendanceRepository.openSession(
        classId: classId,
        locationId: locationId,
        durationMinutes: durationMinutes,
        lateToleranceMinutes: lateToleranceMinutes,
      );
      _classes = await _attendanceRepository.getLecturerTodayClasses();
      return true;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      return false;
    } catch (e) {
      _errorMessage = 'Gagal membuka sesi: $e';
      return false;
    } finally {
      _isActionBusy = false;
      notifyListeners();
    }
  }

  Future<bool> closeSession(String sessionId) async {
    _isActionBusy = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _attendanceRepository.closeSession(sessionId);
      _classes = await _attendanceRepository.getLecturerTodayClasses();
      return true;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      return false;
    } catch (e) {
      _errorMessage = 'Gagal menutup sesi: $e';
      return false;
    } finally {
      _isActionBusy = false;
      notifyListeners();
    }
  }

  Future<void> loadSessionRoster(String sessionId) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _roster = await _attendanceRepository.getSessionRoster(sessionId);
    } catch (e) {
      _errorMessage = 'Gagal memuat daftar mahasiswa: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> markManualAttendance({
    required String sessionId,
    required String studentId,
    required AttendanceStatus status,
    required String note,
  }) async {
    _isActionBusy = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _attendanceRepository.markManualAttendance(
        sessionId: sessionId,
        studentId: studentId,
        status: status,
        note: note,
      );
      _roster = await _attendanceRepository.getSessionRoster(sessionId);
      return true;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      return false;
    } catch (e) {
      _errorMessage = 'Gagal mencatat presensi manual: $e';
      return false;
    } finally {
      _isActionBusy = false;
      notifyListeners();
    }
  }
}
