/// Jenis pengajuan ketidakhadiran mahasiswa.
enum LeaveType {
  sakit,
  izin;

  String get displayName => switch (this) {
    LeaveType.sakit => 'Sakit',
    LeaveType.izin => 'Izin',
  };

  String get apiValue => name.toUpperCase();

  static LeaveType fromApi(String value) {
    return value.toUpperCase() == 'IZIN' ? LeaveType.izin : LeaveType.sakit;
  }
}

/// Status peninjauan surat sakit/izin oleh dosen.
enum LeaveReviewStatus {
  pending,
  approved,
  rejected;

  String get displayName => switch (this) {
    LeaveReviewStatus.pending => 'Menunggu Review',
    LeaveReviewStatus.approved => 'Disetujui',
    LeaveReviewStatus.rejected => 'Ditolak',
  };

  String get apiValue => name.toUpperCase();

  static LeaveReviewStatus fromApi(String value) {
    return switch (value.toUpperCase()) {
      'APPROVED' => LeaveReviewStatus.approved,
      'REJECTED' => LeaveReviewStatus.rejected,
      _ => LeaveReviewStatus.pending,
    };
  }
}

/// Pengajuan surat sakit atau izin mahasiswa beserta lampiran berkas.
class LeaveRequest {
  const LeaveRequest({
    required this.id,
    required this.sessionId,
    required this.courseCode,
    required this.courseName,
    required this.studentId,
    required this.studentName,
    required this.studentNim,
    required this.leaveType,
    required this.reason,
    required this.attachmentFileName,
    required this.attachmentMimeType,
    required this.attachmentSizeBytes,
    required this.status,
    required this.createdAt,
    this.reviewNote,
    this.reviewedByName,
    this.reviewedAt,
  });

  final String id;
  final String sessionId;
  final String courseCode;
  final String courseName;
  final String studentId;
  final String studentName;
  final String studentNim;
  final LeaveType leaveType;
  final String reason;
  final String attachmentFileName;
  final String attachmentMimeType;
  final int attachmentSizeBytes;
  final LeaveReviewStatus status;
  final DateTime createdAt;
  final String? reviewNote;
  final String? reviewedByName;
  final DateTime? reviewedAt;
}
