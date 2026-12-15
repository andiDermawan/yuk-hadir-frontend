import 'package:flutter/material.dart';

import '../domain/logic/geofence_validator.dart';
import '../domain/models/attendance_record.dart';
import '../domain/models/attendance_session.dart';
import '../domain/models/leave_request.dart';
import '../domain/models/security_status.dart';
import '../view_models/auth_view_model.dart';
import '../view_models/lecturer_dashboard_view_model.dart';
import '../view_models/lecturer_leave_view_model.dart';
import '../view_models/student_dashboard_view_model.dart';
import '../view_models/student_history_view_model.dart';
import '../view_models/student_leave_view_model.dart';
import 'app_config.dart';
import 'service_locator.dart';

/// Koordinator state aplikasi yang menghubungkan seluruh layar YUKHADIR
/// dengan layanan biometrik, geofencing, dan API Hadira.
class AppState extends ChangeNotifier {
  AppState({required this.locator})
    : auth = AuthViewModel(authRepository: locator.authRepository),
      studentDashboard = StudentDashboardViewModel(
        authRepository: locator.authRepository,
        attendanceRepository: locator.attendanceRepository,
        locationService: locator.locationService,
        serverTimeService: locator.serverTimeService,
      ),
      studentHistory = StudentHistoryViewModel(
        attendanceRepository: locator.attendanceRepository,
      ),
      studentLeave = StudentLeaveViewModel(
        leaveRepository: locator.leaveRepository,
        attendanceRepository: locator.attendanceRepository,
      ),
      lecturerDashboard = LecturerDashboardViewModel(
        authRepository: locator.authRepository,
        attendanceRepository: locator.attendanceRepository,
        serverTimeService: locator.serverTimeService,
      ),
      lecturerLeave = LecturerLeaveViewModel(
        leaveRepository: locator.leaveRepository,
      );

  static AppState? _instance;

  /// Fallback singleton untuk render layar standalone (misalnya widget test per-halaman).
  static AppState get instance =>
      _instance ??= AppState(locator: ServiceLocator.create());

  static void setInstance(AppState? state) {
    _instance = state;
  }

  static void clearInstanceIf(AppState state) {
    if (identical(_instance, state)) {
      _instance = null;
    }
  }

  final ServiceLocator locator;
  final AuthViewModel auth;
  final StudentDashboardViewModel studentDashboard;
  final StudentHistoryViewModel studentHistory;
  final StudentLeaveViewModel studentLeave;
  final LecturerDashboardViewModel lecturerDashboard;
  final LecturerLeaveViewModel lecturerLeave;

  TodayClassSchedule? selectedClass;
  AttendanceRecord? selectedRecord;
  AttendanceRecord? lastSubmittedRecord;
  double? lastSimilarityScore;
  LocationEvaluation? lastLocationEvaluation;
  DeviceSecurityStatus? lastDeviceSecurity;
  String? lastFailureMessage;
  int remainingFaceAttempts = 3;
  LeaveRequest? selectedLeave;
  String? deviceRejectedMessage;
  bool locationChecking = false;

  /// Kelas aktif yang sedang dipilih, atau kelas yang sedang membuka sesi, atau kelas pertama hari ini.
  TodayClassSchedule? get activeOrFirstClass {
    final currentSelected = selectedClass;
    if (currentSelected != null) {
      for (final c in studentDashboard.classes) {
        if (c.classId == currentSelected.classId) return c;
      }
      return currentSelected;
    }
    for (final c in studentDashboard.classes) {
      if (c.sessionStatus == SessionStatus.open) return c;
    }
    if (studentDashboard.classes.isNotEmpty) {
      return studentDashboard.classes.first;
    }
    return null;
  }

  Future<void> loadStudentData() async {
    if (!auth.isAuthenticated) return;
    await Future.wait([
      studentDashboard.loadAll(),
      studentHistory.load(),
      studentLeave.load(),
    ]);
    notifyListeners();
  }

  Future<void> loadLecturerData() async {
    if (!auth.isAuthenticated) return;
    await Future.wait([
      lecturerDashboard.loadClasses(),
      lecturerLeave.load(),
    ]);
    notifyListeners();
  }

  /// Mengevaluasi keamanan perangkat & geofence kampus untuk sesi kuliah tertentu.
  Future<LocationEvaluation?> checkAttendancePrerequisites(
    TodayClassSchedule? schedule,
  ) async {
    if (schedule == null) return null;
    locationChecking = true;
    notifyListeners();
    try {
      final security = await locator.authRepository.evaluateDeviceSecurity();
      lastDeviceSecurity = security;
      final snapshot = await locator.locationService.getCurrentLocation(
        referenceCampus: schedule.location,
      );
      final eval = GeofenceValidator.evaluateLocation(
        location: snapshot,
        targetLocation: schedule.location,
        deviceSecurity: security,
        maxAllowedAccuracyMeters: AppConfig.maxGpsAccuracyMeters,
      );
      lastLocationEvaluation = eval;
      lastFailureMessage = eval.isValid ? null : eval.message;
      return eval;
    } catch (e) {
      lastFailureMessage = '$e';
      return null;
    } finally {
      locationChecking = false;
      notifyListeners();
    }
  }

  Future<void> logout() async {
    await auth.logout();
    selectedClass = null;
    selectedRecord = null;
    lastSubmittedRecord = null;
    lastSimilarityScore = null;
    lastLocationEvaluation = null;
    lastDeviceSecurity = null;
    lastFailureMessage = null;
    remainingFaceAttempts = 3;
    selectedLeave = null;
    deviceRejectedMessage = null;
    notifyListeners();
  }

  @override
  void dispose() {
    auth.dispose();
    studentDashboard.dispose();
    studentHistory.dispose();
    studentLeave.dispose();
    lecturerDashboard.dispose();
    lecturerLeave.dispose();
    super.dispose();
  }
}

/// Scope InheritedNotifier untuk mengakses [AppState] di seluruh tree widget.
class AppScope extends InheritedNotifier<AppState> {
  const AppScope({
    super.key,
    required AppState appState,
    required super.child,
  }) : super(notifier: appState);

  static AppState of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    return scope?.notifier ?? AppState.instance;
  }
}
