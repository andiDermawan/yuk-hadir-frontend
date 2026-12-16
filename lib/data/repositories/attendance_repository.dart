import '../../domain/models/attendance_record.dart';
import '../../domain/models/attendance_session.dart';
import '../models/api_models.dart';
import '../services/api_service.dart';
import 'auth_repository.dart';

/// Repository jadwal kelas, sesi presensi dosen/mahasiswa, & riwayat kehadiran.
class AttendanceRepository {
  AttendanceRepository({
    required this._apiService,
    required this._authRepository,
  });

  final ApiService _apiService;
  final AuthRepository _authRepository;

  Future<List<TodayClassSchedule>> getStudentTodayClasses({
    int? dayOfWeek,
  }) async {
    return _apiService.getStudentTodayClasses(
      accessToken: _authRepository.requireToken(),
      deviceId: await _authRepository.requireDeviceId(),
      dayOfWeek: dayOfWeek,
    );
  }

  Future<SessionChallenge> requestSessionChallenge(String sessionId) async {
    return _apiService.requestSessionChallenge(
      accessToken: _authRepository.requireToken(),
      deviceId: await _authRepository.requireDeviceId(),
      sessionId: sessionId,
    );
  }

  Future<AttendanceSubmissionResult> attendSession({
    required String sessionId,
    required String challengeToken,
    required double similarityScore,
    required bool livenessPassed,
    required List<String> livenessActions,
    required double latitude,
    required double longitude,
    required double accuracyMeters,
    required bool isMockLocation,
  }) async {
    final deviceId = await _authRepository.requireDeviceId();
    return _apiService.attendSession(
      accessToken: _authRepository.requireToken(),
      deviceId: deviceId,
      request: AttendSessionRequest(
        sessionId: sessionId,
        challengeToken: challengeToken,
        deviceId: deviceId,
        similarityScore: similarityScore,
        livenessPassed: livenessPassed,
        livenessActions: livenessActions,
        latitude: latitude,
        longitude: longitude,
        accuracyMeters: accuracyMeters,
        isMockLocation: isMockLocation,
      ),
    );
  }

  Future<
    ({List<CourseAttendanceSummary> summaries, List<AttendanceRecord> records})
  >
  getAttendanceHistory() async {
    return _apiService.getAttendanceHistory(
      accessToken: _authRepository.requireToken(),
      deviceId: await _authRepository.requireDeviceId(),
    );
  }

  Future<List<TodayClassSchedule>> getLecturerTodayClasses() async {
    return _apiService.getLecturerTodayClasses(
      accessToken: _authRepository.requireToken(),
      deviceId: await _authRepository.requireDeviceId(),
    );
  }

  Future<AttendanceSession> openSession({
    required String classId,
    required String locationId,
    required int durationMinutes,
    required int lateToleranceMinutes,
  }) async {
    return _apiService.openSession(
      accessToken: _authRepository.requireToken(),
      deviceId: await _authRepository.requireDeviceId(),
      request: OpenSessionRequest(
        classId: classId,
        locationId: locationId,
        durationMinutes: durationMinutes,
        lateToleranceMinutes: lateToleranceMinutes,
      ),
    );
  }

  Future<AttendanceSession> closeSession(String sessionId) async {
    return _apiService.closeSession(
      accessToken: _authRepository.requireToken(),
      deviceId: await _authRepository.requireDeviceId(),
      sessionId: sessionId,
    );
  }

  Future<List<SessionStudentRosterItem>> getSessionRoster(
    String sessionId,
  ) async {
    return _apiService.getSessionRoster(
      accessToken: _authRepository.requireToken(),
      deviceId: await _authRepository.requireDeviceId(),
      sessionId: sessionId,
    );
  }

  Future<SessionStudentRosterItem> markManualAttendance({
    required String sessionId,
    required String studentId,
    required AttendanceStatus status,
    required String note,
  }) async {
    return _apiService.markManualAttendance(
      accessToken: _authRepository.requireToken(),
      deviceId: await _authRepository.requireDeviceId(),
      sessionId: sessionId,
      studentId: studentId,
      status: status,
      note: note,
    );
  }
}
