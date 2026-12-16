import 'dart:typed_data';

import '../../domain/models/app_notification.dart';
import '../../domain/models/attendance_record.dart';
import '../../domain/models/attendance_session.dart';
import '../../domain/models/leave_request.dart';
import '../../domain/models/user.dart';
import '../models/api_models.dart';

/// Kontrak REST API YUKHADIR! yang diimplementasikan oleh [RemoteApiService].
abstract class ApiService {
  // Autentikasi & Profil
  Future<AuthResult> login({
    required String identifier,
    required String password,
    required String deviceId,
    required String deviceName,
  });

  Future<UserProfileBundle> getMyProfile({
    required String accessToken,
    required String deviceId,
  });

  Future<void> logout({
    required String accessToken,
    required String deviceId,
  });

  Future<void> changePassword({
    required String accessToken,
    required String deviceId,
    required String currentPassword,
    required String newPassword,
  });

  Future<bool> updateReminderSetting({
    required String accessToken,
    required String deviceId,
    required bool reminderEnabled,
  });

  Future<String> requestFaceReregister({
    required String accessToken,
    required String deviceId,
    required String reason,
  });

  Future<List<AppNotificationItem>> getNotifications({
    required String accessToken,
    required String deviceId,
  });

  Future<Uint8List> downloadLeaveAttachment({
    required String accessToken,
    required String deviceId,
    required String leaveId,
  });

  Future<User> enrollFace({
    required String accessToken,
    required String deviceId,
    required List<double> embedding,
    required int sampleCount,
  });

  // Mahasiswa
  Future<List<TodayClassSchedule>> getStudentTodayClasses({
    required String accessToken,
    required String deviceId,
    int? dayOfWeek,
  });

  Future<SessionChallenge> requestSessionChallenge({
    required String accessToken,
    required String deviceId,
    required String sessionId,
  });

  Future<AttendanceSubmissionResult> attendSession({
    required String accessToken,
    required String deviceId,
    required AttendSessionRequest request,
  });

  Future<LeaveRequest> submitLeaveRequest({
    required String accessToken,
    required String deviceId,
    required String sessionId,
    required LeaveType leaveType,
    required String reason,
    required String fileName,
    required String mimeType,
    required Uint8List fileBytes,
  });

  Future<List<LeaveRequest>> getStudentLeaves({
    required String accessToken,
    required String deviceId,
  });

  Future<
    ({List<CourseAttendanceSummary> summaries, List<AttendanceRecord> records})
  >
  getAttendanceHistory({required String accessToken, required String deviceId});

  // Dosen
  Future<List<TodayClassSchedule>> getLecturerTodayClasses({
    required String accessToken,
    required String deviceId,
  });

  Future<AttendanceSession> openSession({
    required String accessToken,
    required String deviceId,
    required OpenSessionRequest request,
  });

  Future<AttendanceSession> closeSession({
    required String accessToken,
    required String deviceId,
    required String sessionId,
  });

  Future<List<SessionStudentRosterItem>> getSessionRoster({
    required String accessToken,
    required String deviceId,
    required String sessionId,
  });

  Future<SessionStudentRosterItem> markManualAttendance({
    required String accessToken,
    required String deviceId,
    required String sessionId,
    required String studentId,
    required AttendanceStatus status,
    required String note,
  });

  Future<List<LeaveRequest>> getLecturerLeaves({
    required String accessToken,
    required String deviceId,
    LeaveReviewStatus? filterStatus,
  });

  Future<LeaveRequest> reviewLeaveRequest({
    required String accessToken,
    required String deviceId,
    required String leaveId,
    required LeaveReviewStatus decision,
    String? reviewNote,
  });
}
