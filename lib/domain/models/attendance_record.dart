import 'attendance_session.dart';

/// Catatan presensi individual mahasiswa.
class AttendanceRecord {
  const AttendanceRecord({
    required this.id,
    required this.sessionId,
    required this.courseCode,
    required this.courseName,
    required this.meetingLabel,
    required this.locationName,
    required this.status,
    required this.method,
    required this.recordedAt,
    this.similarityScore,
    this.distanceMeters,
    this.note,
  });

  final String id;
  final String sessionId;
  final String courseCode;
  final String courseName;
  final String meetingLabel;
  final String locationName;
  final AttendanceStatus status;
  final VerificationMethod method;
  final DateTime recordedAt;
  final double? similarityScore;
  final double? distanceMeters;
  final String? note;
}

/// Ringkasan persentase kehadiran mahasiswa per mata kuliah.
class CourseAttendanceSummary {
  const CourseAttendanceSummary({
    required this.courseCode,
    required this.courseName,
    required this.totalMeetings,
    required this.hadirCount,
    required this.terlambatCount,
    required this.sakitCount,
    required this.izinCount,
    required this.alpaCount,
  });

  final String courseCode;
  final String courseName;
  final int totalMeetings;
  final int hadirCount;
  final int terlambatCount;
  final int sakitCount;
  final int izinCount;
  final int alpaCount;

  /// Persentase kehadiran (Hadir + Terlambat) terhadap total pertemuan.
  double get attendancePercentage {
    if (totalMeetings <= 0) return 0;
    return ((hadirCount + terlambatCount) / totalMeetings) * 100.0;
  }
}
