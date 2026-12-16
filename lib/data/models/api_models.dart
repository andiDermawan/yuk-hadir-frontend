import '../../domain/models/attendance_record.dart';
import '../../domain/models/attendance_session.dart';
import '../../domain/models/campus_location.dart';
import '../../domain/models/leave_request.dart';
import '../../domain/models/user.dart';

/// Hasil autentikasi yang mengembalikan token, profil user, serta embedding wajah (jika ada).
class AuthResult {
  const AuthResult({
    required this.accessToken,
    required this.user,
    required this.campusLocations,
    required this.serverTime,
    this.faceEmbedding,
  });

  final String accessToken;
  final User user;
  final List<double>? faceEmbedding;
  final List<CampusLocation> campusLocations;
  final DateTime serverTime;
}

/// Hasil sinkronisasi profil terbaru dari `GET /api/v1/me`.
class UserProfileBundle {
  const UserProfileBundle({
    required this.user,
    required this.campusLocations,
    required this.serverTime,
    this.faceEmbedding,
  });

  final User user;
  final List<double>? faceEmbedding;
  final List<CampusLocation> campusLocations;
  final DateTime serverTime;
}

/// Hasil pengiriman presensi wajah ke server.
class AttendanceSubmissionResult {
  const AttendanceSubmissionResult({
    required this.record,
    required this.serverTime,
  });

  final AttendanceRecord record;
  final DateTime serverTime;
}

/// Payload untuk membuka sesi presensi oleh dosen.
class OpenSessionRequest {
  const OpenSessionRequest({
    required this.classId,
    required this.locationId,
    required this.durationMinutes,
    required this.lateToleranceMinutes,
  });

  final String classId;
  final String locationId;
  final int durationMinutes;
  final int lateToleranceMinutes;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'class_id': classId,
    'location_id': locationId,
    'duration_minutes': durationMinutes,
    'late_tolerance_minutes': lateToleranceMinutes,
  };
}

/// Payload pengiriman presensi wajah mahasiswa.
class AttendSessionRequest {
  const AttendSessionRequest({
    required this.sessionId,
    required this.challengeToken,
    required this.deviceId,
    required this.similarityScore,
    required this.livenessPassed,
    required this.livenessActions,
    required this.latitude,
    required this.longitude,
    required this.accuracyMeters,
    required this.isMockLocation,
  });

  final String sessionId;
  final String challengeToken;
  final String deviceId;
  final double similarityScore;
  final bool livenessPassed;
  final List<String> livenessActions;
  final double latitude;
  final double longitude;
  final double accuracyMeters;
  final bool isMockLocation;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'challenge_token': challengeToken,
    'device_id': deviceId,
    'similarity_score': similarityScore,
    'liveness_passed': livenessPassed,
    'liveness_actions': livenessActions,
    'location': <String, dynamic>{
      'latitude': latitude,
      'longitude': longitude,
      'accuracy': accuracyMeters,
      'is_mock_location': isMockLocation,
    },
  };
}

/// Mapper JSON untuk model domain YUKHADIR!.
abstract final class ApiJsonMapper {
  static User userFromJson(Map<String, dynamic> json) {
    return User(
      id: json['id'] as String,
      role: UserRole.fromApi(json['role'] as String),
      identifier: json['identifier'] as String,
      fullName: json['full_name'] as String,
      email: json['email'] as String,
      studyProgram: json['study_program'] as String,
      activeSemester: json['active_semester'] as int?,
      classGroup: json['class_group'] as String?,
      boundDeviceId: json['bound_device_id'] as String?,
      hasFaceProfile: json['has_face_profile'] as bool? ?? false,
      faceIsLocked: json['face_is_locked'] as bool? ?? false,
      faceEnrolledAt: json['face_enrolled_at'] != null
          ? DateTime.parse(json['face_enrolled_at'] as String)
          : null,
    );
  }

  static CampusLocation locationFromJson(Map<String, dynamic> json) {
    return CampusLocation(
      id: json['id'] as String,
      name: json['name'] as String,
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
      radiusMeters: (json['radius_meters'] as num).toDouble(),
    );
  }

  static AttendanceSession sessionFromJson(Map<String, dynamic> json) {
    return AttendanceSession(
      id: json['id'] as String,
      classId: json['class_id'] as String,
      status: SessionStatus.fromApi(json['status'] as String),
      location: locationFromJson(json['location'] as Map<String, dynamic>),
      openedAt: json['opened_at'] != null
          ? DateTime.parse(json['opened_at'] as String)
          : null,
      lateAfterAt: json['late_after_at'] != null
          ? DateTime.parse(json['late_after_at'] as String)
          : null,
      closesAt: json['closes_at'] != null
          ? DateTime.parse(json['closes_at'] as String)
          : null,
    );
  }

  static TodayClassSchedule todayClassFromJson(Map<String, dynamic> json) {
    return TodayClassSchedule(
      classId: json['class_id'] as String,
      courseCode: json['course_code'] as String,
      courseName: json['course_name'] as String,
      classGroup: json['class_group'] as String,
      semester: json['semester'] as int,
      lecturerName: json['lecturer_name'] as String,
      scheduleTimeLabel: json['schedule_time_label'] as String,
      location: locationFromJson(json['location'] as Map<String, dynamic>),
      enrolledStudentCount: json['enrolled_student_count'] as int? ?? 0,
      session: json['session'] != null
          ? sessionFromJson(json['session'] as Map<String, dynamic>)
          : null,
      myAttendanceStatus: AttendanceStatus.fromApi(
        json['my_attendance_status'] as String? ?? 'BELUM_ABSEN',
      ),
      myRecordedAt: json['my_recorded_at'] != null
          ? DateTime.parse(json['my_recorded_at'] as String)
          : null,
    );
  }

  static AttendanceRecord recordFromJson(Map<String, dynamic> json) {
    return AttendanceRecord(
      id: json['id'] as String,
      sessionId: json['session_id'] as String,
      courseCode: json['course_code'] as String,
      courseName: json['course_name'] as String,
      meetingLabel: json['meeting_label'] as String,
      locationName: json['location_name'] as String,
      status: AttendanceStatus.fromApi(json['status'] as String),
      method: VerificationMethod.fromApi(
        json['method'] as String? ?? 'FACE_BIOMETRIC',
      ),
      recordedAt: DateTime.parse(json['recorded_at'] as String),
      similarityScore: (json['similarity_score'] as num?)?.toDouble(),
      distanceMeters: (json['distance_meters'] as num?)?.toDouble(),
      note: json['note'] as String?,
    );
  }

  static LeaveRequest leaveFromJson(Map<String, dynamic> json) {
    return LeaveRequest(
      id: json['id'] as String,
      sessionId: json['session_id'] as String,
      courseCode: json['course_code'] as String,
      courseName: json['course_name'] as String,
      studentId: json['student_id'] as String,
      studentName: json['student_name'] as String,
      studentNim: json['student_nim'] as String,
      leaveType: LeaveType.fromApi(json['leave_type'] as String),
      reason: json['reason'] as String,
      attachmentFileName: json['attachment_file_name'] as String,
      attachmentMimeType: json['attachment_mime_type'] as String,
      attachmentSizeBytes: json['attachment_size_bytes'] as int? ?? 0,
      status: LeaveReviewStatus.fromApi(json['status'] as String),
      createdAt: DateTime.parse(json['created_at'] as String),
      reviewNote: json['review_note'] as String?,
      reviewedByName: json['reviewed_by_name'] as String?,
      reviewedAt: json['reviewed_at'] != null
          ? DateTime.parse(json['reviewed_at'] as String)
          : null,
    );
  }

  static SessionStudentRosterItem rosterItemFromJson(
    Map<String, dynamic> json,
  ) {
    return SessionStudentRosterItem(
      studentId: json['student_id'] as String,
      nim: json['nim'] as String,
      fullName: json['full_name'] as String,
      classGroup: json['class_group'] as String,
      status: AttendanceStatus.fromApi(json['status'] as String),
      method: json['method'] != null
          ? VerificationMethod.fromApi(json['method'] as String)
          : null,
      similarityScore: (json['similarity_score'] as num?)?.toDouble(),
      distanceMeters: (json['distance_meters'] as num?)?.toDouble(),
      note: json['note'] as String?,
      recordedAt: json['recorded_at'] != null
          ? DateTime.parse(json['recorded_at'] as String)
          : null,
    );
  }
}
