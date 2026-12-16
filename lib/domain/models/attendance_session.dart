import 'campus_location.dart';

/// Status sesi presensi yang dikontrol oleh dosen.
enum SessionStatus {
  notOpened,
  open,
  closed;

  String get displayName => switch (this) {
    SessionStatus.notOpened => 'Belum Dibuka',
    SessionStatus.open => 'Live - Dibuka',
    SessionStatus.closed => 'Ditutup',
  };

  static SessionStatus fromApi(String value) {
    return switch (value.toUpperCase()) {
      'OPEN' => SessionStatus.open,
      'CLOSED' => SessionStatus.closed,
      _ => SessionStatus.notOpened,
    };
  }
}

/// Status kehadiran mahasiswa pada suatu sesi kuliah.
enum AttendanceStatus {
  hadir,
  terlambat,
  sakit,
  izin,
  alpa,
  belumAbsen;

  String get displayName => switch (this) {
    AttendanceStatus.hadir => 'Hadir',
    AttendanceStatus.terlambat => 'Terlambat',
    AttendanceStatus.sakit => 'Sakit',
    AttendanceStatus.izin => 'Izin',
    AttendanceStatus.alpa => 'Alpa',
    AttendanceStatus.belumAbsen => 'Belum Absen',
  };

  String get apiValue => switch (this) {
    AttendanceStatus.hadir => 'HADIR',
    AttendanceStatus.terlambat => 'TERLAMBAT',
    AttendanceStatus.sakit => 'SAKIT',
    AttendanceStatus.izin => 'IZIN',
    AttendanceStatus.alpa => 'ALPA',
    AttendanceStatus.belumAbsen => 'BELUM_ABSEN',
  };

  static AttendanceStatus fromApi(String value) {
    return switch (value.toUpperCase()) {
      'HADIR' => AttendanceStatus.hadir,
      'TERLAMBAT' => AttendanceStatus.terlambat,
      'SAKIT' => AttendanceStatus.sakit,
      'IZIN' => AttendanceStatus.izin,
      'ALPA' => AttendanceStatus.alpa,
      _ => AttendanceStatus.belumAbsen,
    };
  }
}

/// Metode pencatatan presensi untuk jejak audit.
enum VerificationMethod {
  faceBiometric,
  manualLecturer,
  leaveApproved;

  String get displayName => switch (this) {
    VerificationMethod.faceBiometric => 'Biometrik Wajah',
    VerificationMethod.manualLecturer => 'Manual oleh Dosen',
    VerificationMethod.leaveApproved => 'Surat Izin/Sakit',
  };

  String get apiValue => switch (this) {
    VerificationMethod.faceBiometric => 'FACE_BIOMETRIC',
    VerificationMethod.manualLecturer => 'MANUAL_LECTURER',
    VerificationMethod.leaveApproved => 'LEAVE_APPROVED',
  };

  static VerificationMethod fromApi(String value) {
    return switch (value.toUpperCase()) {
      'MANUAL_LECTURER' => VerificationMethod.manualLecturer,
      'LEAVE_APPROVED' => VerificationMethod.leaveApproved,
      _ => VerificationMethod.faceBiometric,
    };
  }
}

/// Informasi sesi presensi aktif atau yang pernah dibuka dosen.
class AttendanceSession {
  const AttendanceSession({
    required this.id,
    required this.classId,
    required this.status,
    required this.location,
    this.openedAt,
    this.lateAfterAt,
    this.closesAt,
  });

  final String id;
  final String classId;
  final SessionStatus status;
  final CampusLocation location;
  final DateTime? openedAt;
  final DateTime? lateAfterAt;
  final DateTime? closesAt;

  /// Menentukan apakah sesi masih menerima presensi pada [serverNow].
  bool isAcceptingAttendanceAt(DateTime serverNow) {
    if (status != SessionStatus.open || closesAt == null) {
      return false;
    }
    return !serverNow.isAfter(closesAt!);
  }
}

/// Token tantangan sekali pakai (60 detik) untuk mencegah replay attack.
class SessionChallenge {
  const SessionChallenge({
    required this.challengeToken,
    required this.sessionId,
    required this.expiresAt,
  });

  final String challengeToken;
  final String sessionId;
  final DateTime expiresAt;
}

/// Jadwal kelas hari ini beserta status sesi dan kehadiran mahasiswa.
class TodayClassSchedule {
  const TodayClassSchedule({
    required this.classId,
    required this.courseCode,
    required this.courseName,
    required this.classGroup,
    required this.semester,
    required this.lecturerName,
    required this.scheduleTimeLabel,
    required this.location,
    required this.enrolledStudentCount,
    this.session,
    this.myAttendanceStatus = AttendanceStatus.belumAbsen,
    this.myRecordedAt,
  });

  final String classId;
  final String courseCode;
  final String courseName;
  final String classGroup;
  final int semester;
  final String lecturerName;
  final String scheduleTimeLabel;
  final CampusLocation location;
  final int enrolledStudentCount;
  final AttendanceSession? session;
  final AttendanceStatus myAttendanceStatus;
  final DateTime? myRecordedAt;

  SessionStatus get sessionStatus => session?.status ?? SessionStatus.notOpened;

  /// Lokasi yang berlaku saat ini: lokasi sesi (bisa diganti dosen) bila sesi
  /// sudah dibuka, jika belum maka lokasi default jadwal/mata kuliah.
  CampusLocation get effectiveLocation => session?.location ?? location;

  bool get hasSubmittedAttendance =>
      myAttendanceStatus != AttendanceStatus.belumAbsen &&
      myAttendanceStatus != AttendanceStatus.alpa;
}

/// Item daftar hadir mahasiswa pada layar monitoring dosen.
class SessionStudentRosterItem {
  const SessionStudentRosterItem({
    required this.studentId,
    required this.nim,
    required this.fullName,
    required this.classGroup,
    required this.status,
    this.method,
    this.similarityScore,
    this.distanceMeters,
    this.note,
    this.recordedAt,
  });

  final String studentId;
  final String nim;
  final String fullName;
  final String classGroup;
  final AttendanceStatus status;
  final VerificationMethod? method;
  final double? similarityScore;
  final double? distanceMeters;
  final String? note;
  final DateTime? recordedAt;
}
