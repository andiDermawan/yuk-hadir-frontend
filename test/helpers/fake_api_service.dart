import 'dart:math' as math;
import 'dart:typed_data';

import 'package:uuid/uuid.dart';

import 'package:yuk_hadir/app/app_config.dart';
import 'package:yuk_hadir/domain/logic/biometric_math.dart';
import 'package:yuk_hadir/domain/logic/geofence_validator.dart';
import 'package:yuk_hadir/domain/models/app_notification.dart';
import 'package:yuk_hadir/domain/models/attendance_record.dart';
import 'package:yuk_hadir/domain/models/attendance_session.dart';
import 'package:yuk_hadir/domain/models/campus_location.dart';
import 'package:yuk_hadir/domain/models/leave_request.dart';
import 'package:yuk_hadir/domain/models/user.dart';
import 'package:yuk_hadir/data/models/api_exception.dart';
import 'package:yuk_hadir/data/models/api_models.dart';
import 'package:yuk_hadir/data/services/api_service.dart';
import 'package:yuk_hadir/data/services/server_time_service.dart';

/// Simulasi backend Hadira secara in-memory dengan penegakan aturan keamanan server-side
/// dan state bersama antara role Mahasiswa & Dosen.
class MockApiService implements ApiService {
  MockApiService({required this._serverTimeService, DateTime Function()? clock})
    : _clock = clock ?? DateTime.now {
    _seedInitialData();
  }

  final ServerTimeService _serverTimeService;
  final DateTime Function() _clock;
  final Uuid _uuid = const Uuid();

  final Map<String, _MockUserRecord> _usersById = <String, _MockUserRecord>{};
  final Map<String, String> _userIdByIdentifier = <String, String>{};
  final Map<String, String> _userIdByToken = <String, String>{};
  final Map<String, CampusLocation> _locations = <String, CampusLocation>{};
  final Map<String, _MockClassRecord> _classes = <String, _MockClassRecord>{};
  final Map<String, _MockSessionRecord> _sessions =
      <String, _MockSessionRecord>{};
  final Map<String, _MockChallenge> _challenges = <String, _MockChallenge>{};
  final List<_MockAttendanceEntry> _attendanceEntries =
      <_MockAttendanceEntry>[];
  final List<LeaveRequest> _leaveRequests = <LeaveRequest>[];

  DateTime _serverNowUtc() {
    final now = _clock().toUtc();
    _serverTimeService.syncFromServerTime(now);
    return now;
  }

  /// Melepaskan ikatan perangkat demo agar penguji dapat berganti akun di 1 perangkat.
  void resetDemoDeviceBindings() {
    for (final entry in _usersById.values) {
      entry.user = User(
        id: entry.user.id,
        role: entry.user.role,
        identifier: entry.user.identifier,
        fullName: entry.user.fullName,
        email: entry.user.email,
        studyProgram: entry.user.studyProgram,
        activeSemester: entry.user.activeSemester,
        classGroup: entry.user.classGroup,
        boundDeviceId: null,
        hasFaceProfile: entry.user.hasFaceProfile,
        faceIsLocked: entry.user.faceIsLocked,
        faceEnrolledAt: entry.user.faceEnrolledAt,
      );
    }
  }

  List<CampusLocation> get allLocations =>
      _locations.values.toList(growable: false);

  void _seedInitialData() {
    final now = _clock().toUtc();

    const gedungTi = CampusLocation(
      id: 'loc_ti',
      name: 'Gedung Teknik Informatika',
      latitude: -6.973007,
      longitude: 107.630392,
      radiusMeters: 100,
    );
    const gedungUmum = CampusLocation(
      id: 'loc_gku',
      name: 'Gedung Kuliah Umum',
      latitude: -6.974120,
      longitude: 107.631100,
      radiusMeters: 120,
    );
    _locations[gedungTi.id] = gedungTi;
    _locations[gedungUmum.id] = gedungUmum;

    // Mahasiswa 1: belum mendaftarkan wajah (ideal untuk alur Face Enrollment).
    const budi = User(
      id: 'stu_budi',
      role: UserRole.mahasiswa,
      identifier: '220101001',
      fullName: 'Budi Santoso',
      email: 'budi.santoso@hadira.ac.id',
      studyProgram: 'Teknik Informatika',
      activeSemester: 4,
      classGroup: 'TI-4A',
      hasFaceProfile: false,
      faceIsLocked: false,
    );

    // Mahasiswa 2: sudah memiliki profil wajah terkunci (ideal untuk langsung presensi).
    final siti = User(
      id: 'stu_siti',
      role: UserRole.mahasiswa,
      identifier: '220101002',
      fullName: 'Siti Rahma',
      email: 'siti.rahma@hadira.ac.id',
      studyProgram: 'Teknik Informatika',
      activeSemester: 4,
      classGroup: 'TI-4A',
      hasFaceProfile: true,
      faceIsLocked: true,
      faceEnrolledAt: now.subtract(const Duration(days: 14)),
    );

    // Mahasiswa 3: teman sekelas untuk daftar monitoring dosen.
    final dimas = User(
      id: 'stu_dimas',
      role: UserRole.mahasiswa,
      identifier: '220101003',
      fullName: 'Dimas Pratama',
      email: 'dimas.pratama@hadira.ac.id',
      studyProgram: 'Teknik Informatika',
      activeSemester: 4,
      classGroup: 'TI-4A',
      hasFaceProfile: true,
      faceIsLocked: true,
      faceEnrolledAt: now.subtract(const Duration(days: 12)),
    );

    const dosen = User(
      id: 'lec_hendra',
      role: UserRole.dosen,
      identifier: '0412088901',
      fullName: 'Dr. Hendra Wijaya, M.Kom.',
      email: 'hendra.wijaya@hadira.ac.id',
      studyProgram: 'Teknik Informatika',
      hasFaceProfile: false,
      faceIsLocked: false,
    );

    _registerUser(budi, 'mahasiswa123');
    _registerUser(
      siti,
      'mahasiswa123',
      faceEmbedding: _deterministicEmbedding(seed: 42),
    );
    _registerUser(
      dimas,
      'mahasiswa123',
      faceEmbedding: _deterministicEmbedding(seed: 99),
    );
    _registerUser(dosen, 'dosen123');

    final enrolledIds = <String>[budi.id, siti.id, dimas.id];

    _classes['cls_if401'] = _MockClassRecord(
      classId: 'cls_if401',
      courseCode: 'IF401',
      courseName: 'Pemrograman Mobile',
      classGroup: 'TI-4A',
      semester: 4,
      lecturerId: dosen.id,
      lecturerName: dosen.fullName,
      scheduleTimeLabel: '08:00 - 10:30 WIB',
      defaultLocation: gedungTi,
      enrolledStudentIds: enrolledIds,
    );

    _classes['cls_if402'] = _MockClassRecord(
      classId: 'cls_if402',
      courseCode: 'IF402',
      courseName: 'Kecerdasan Buatan',
      classGroup: 'TI-4A',
      semester: 4,
      lecturerId: dosen.id,
      lecturerName: dosen.fullName,
      scheduleTimeLabel: '13:00 - 15:30 WIB',
      defaultLocation: gedungUmum,
      enrolledStudentIds: enrolledIds,
    );

    // Sesi 1 (IF401) sudah dibuka oleh dosen agar langsung bisa dicoba mahasiswa.
    final activeSession = _MockSessionRecord(
      id: 'ses_if401_today',
      classId: 'cls_if401',
      meetingLabel: 'Pertemuan 7',
      status: SessionStatus.open,
      location: gedungTi,
      openedAt: now.subtract(const Duration(minutes: 4)),
      lateAfterAt: now.add(const Duration(minutes: 15)),
      closesAt: now.add(const Duration(minutes: 45)),
    );
    _sessions[activeSession.id] = activeSession;

    // Sesi lampau untuk riwayat kehadiran & contoh surat sakit.
    final pastSession1 = _MockSessionRecord(
      id: 'ses_if401_p6',
      classId: 'cls_if401',
      meetingLabel: 'Pertemuan 6',
      status: SessionStatus.closed,
      location: gedungTi,
      openedAt: now.subtract(const Duration(days: 7, hours: 2)),
      lateAfterAt: now.subtract(const Duration(days: 7, hours: 1, minutes: 45)),
      closesAt: now.subtract(const Duration(days: 7, hours: 1)),
    );
    final pastSession2 = _MockSessionRecord(
      id: 'ses_if402_p6',
      classId: 'cls_if402',
      meetingLabel: 'Pertemuan 6',
      status: SessionStatus.closed,
      location: gedungUmum,
      openedAt: now.subtract(const Duration(days: 5, hours: 2)),
      lateAfterAt: now.subtract(const Duration(days: 5, hours: 1, minutes: 45)),
      closesAt: now.subtract(const Duration(days: 5, hours: 1)),
    );
    _sessions[pastSession1.id] = pastSession1;
    _sessions[pastSession2.id] = pastSession2;

    for (final studentId in <String>[budi.id, siti.id]) {
      _attendanceEntries.add(
        _MockAttendanceEntry(
          id: 'att_${studentId}_1',
          sessionId: pastSession1.id,
          studentId: studentId,
          status: AttendanceStatus.hadir,
          method: VerificationMethod.faceBiometric,
          similarityScore: 0.89,
          distanceMeters: 14.2,
          recordedAt: pastSession1.openedAt!.add(const Duration(minutes: 4)),
        ),
      );
      _attendanceEntries.add(
        _MockAttendanceEntry(
          id: 'att_${studentId}_2',
          sessionId: pastSession2.id,
          studentId: studentId,
          status: studentId == siti.id
              ? AttendanceStatus.hadir
              : AttendanceStatus.terlambat,
          method: VerificationMethod.faceBiometric,
          similarityScore: 0.84,
          distanceMeters: 21.0,
          recordedAt: pastSession2.openedAt!.add(
            Duration(minutes: studentId == siti.id ? 6 : 19),
          ),
        ),
      );
    }

    // Dimas sudah absen di sesi hari ini.
    _attendanceEntries.add(
      _MockAttendanceEntry(
        id: 'att_dimas_today',
        sessionId: activeSession.id,
        studentId: dimas.id,
        status: AttendanceStatus.hadir,
        method: VerificationMethod.faceBiometric,
        similarityScore: 0.91,
        distanceMeters: 11.5,
        recordedAt: now.subtract(const Duration(minutes: 2)),
      ),
    );

    // 1 pengajuan surat sakit PENDING agar dosen bisa langsung mencobanya.
    _leaveRequests.add(
      LeaveRequest(
        id: 'leave_seed_1',
        sessionId: activeSession.id,
        courseCode: 'IF401',
        courseName: 'Pemrograman Mobile',
        studentId: dimas.id,
        studentName: dimas.fullName,
        studentNim: dimas.identifier,
        leaveType: LeaveType.sakit,
        reason: 'Demam tinggi sejak tadi malam, melampirkan surat dokter klinik kampus.',
        attachmentFileName: 'surat_dokter_dimas.pdf',
        attachmentMimeType: 'application/pdf',
        attachmentSizeBytes: 245120,
        status: LeaveReviewStatus.pending,
        createdAt: now.subtract(const Duration(minutes: 25)),
      ),
    );
  }

  void _registerUser(
    User user,
    String password, {
    List<double>? faceEmbedding,
  }) {
    _usersById[user.id] = _MockUserRecord(
      user: user,
      password: password,
      faceEmbedding: faceEmbedding,
    );
    _userIdByIdentifier[user.identifier] = user.id;
  }

  List<double> _deterministicEmbedding({required int seed}) {
    final rng = math.Random(seed);
    final raw = List<double>.generate(192, (i) {
      return math.sin((i + 1) * 0.37 + seed * 0.11) +
          (rng.nextDouble() - 0.5) * 0.01;
    }, growable: false);
    return BiometricMath.l2Normalize(raw);
  }

  _MockUserRecord _requireAuth(String accessToken, String deviceId) {
    final userId = _userIdByToken[accessToken];
    if (userId == null) {
      throw const ApiException(
        statusCode: 401,
        code: 'UNAUTHORIZED',
        message: 'Sesi login tidak valid atau telah berakhir.',
      );
    }
    final record = _usersById[userId]!;
    if (record.user.role == UserRole.mahasiswa &&
        record.user.boundDeviceId != null &&
        record.user.boundDeviceId != deviceId) {
      throw const ApiException(
        statusCode: 403,
        code: 'DEVICE_MISMATCH',
        message: 'Perangkat tidak sesuai dengan ikatan akun ini.',
      );
    }
    return record;
  }

  @override
  Future<AuthResult> login({
    required String identifier,
    required String password,
    required String deviceId,
    required String deviceName,
  }) async {
    final serverNow = _serverNowUtc();
    final userId = _userIdByIdentifier[identifier.trim()];
    if (userId == null) {
      throw const ApiException(
        statusCode: 401,
        code: 'INVALID_CREDENTIALS',
        message: 'NIM/NIDN atau kata sandi tidak ditemukan.',
      );
    }

    final record = _usersById[userId]!;
    if (record.password != password) {
      throw const ApiException(
        statusCode: 401,
        code: 'INVALID_CREDENTIALS',
        message: 'NIM/NIDN atau kata sandi salah.',
      );
    }

    // Lapis 3: Device Binding (1 akun mahasiswa = 1 HP aktif, dan 1 HP tidak boleh dipakai akun mahasiswa lain).
    if (record.user.role == UserRole.mahasiswa) {
      if (record.user.boundDeviceId != null &&
          record.user.boundDeviceId != deviceId) {
        throw const ApiException(
          statusCode: 403,
          code: 'DEVICE_MISMATCH',
          message: 'Akun mahasiswa ini sudah terikat pada perangkat lain. Hubungi admin/dosen untuk reset perangkat.',
        );
      }

      for (final other in _usersById.values) {
        if (other.user.id != record.user.id &&
            other.user.role == UserRole.mahasiswa &&
            other.user.boundDeviceId == deviceId) {
          throw ApiException(
            statusCode: 403,
            code: 'DEVICE_MISMATCH',
            message:
                'Perangkat ini sudah terikat dengan akun ${other.user.fullName} (${other.user.identifier}). Tidak bisa dipakai bergantian untuk mencegah titip absen.',
          );
        }
      }

      record.user = record.user.copyWith(boundDeviceId: deviceId);
    }

    final token = 'tok_${_uuid.v4()}';
    _userIdByToken[token] = record.user.id;

    return AuthResult(
      accessToken: token,
      user: record.user,
      faceEmbedding: record.faceEmbedding,
      campusLocations: allLocations,
      serverTime: serverNow,
    );
  }

  @override
  Future<UserProfileBundle> getMyProfile({
    required String accessToken,
    required String deviceId,
  }) async {
    final serverNow = _serverNowUtc();
    final record = _requireAuth(accessToken, deviceId);
    return UserProfileBundle(
      user: record.user,
      faceEmbedding: record.faceEmbedding,
      campusLocations: allLocations,
      serverTime: serverNow,
    );
  }

  @override
  Future<void> logout({
    required String accessToken,
    required String deviceId,
  }) async {
    _serverNowUtc();
    _userIdByToken.remove(accessToken);
  }

  @override
  Future<User> enrollFace({
    required String accessToken,
    required String deviceId,
    required List<double> embedding,
    required int sampleCount,
  }) async {
    final serverNow = _serverNowUtc();
    final record = _requireAuth(accessToken, deviceId);

    // Lapis 2: Face Lock — mahasiswa tidak dapat daftar ulang wajah sendiri.
    if (record.user.faceIsLocked || record.user.hasFaceProfile) {
      throw const ApiException(
        statusCode: 403,
        code: 'FACE_LOCKED',
        message: 'Profil wajah sudah terkunci. Hubungi admin/dosen jika ingin mendaftar ulang wajah.',
      );
    }

    if (embedding.isEmpty || sampleCount < 3) {
      throw const ApiException(
        statusCode: 400,
        code: 'INVALID_EMBEDDING',
        message: 'Sampel embedding wajah tidak lengkap (minimal 3 sudut).',
      );
    }

    record.faceEmbedding = BiometricMath.l2Normalize(embedding);
    record.user = record.user.copyWith(
      hasFaceProfile: true,
      faceIsLocked: true,
      faceEnrolledAt: serverNow,
    );
    return record.user;
  }

  @override
  Future<List<TodayClassSchedule>> getStudentTodayClasses({
    required String accessToken,
    required String deviceId,
    int? dayOfWeek,
  }) async {
    _serverNowUtc();
    final record = _requireAuth(accessToken, deviceId);
    final studentId = record.user.id;

    final result = <TodayClassSchedule>[];
    for (final cls in _classes.values) {
      if (!cls.enrolledStudentIds.contains(studentId)) continue;
      final session = _latestTodaySessionForClass(cls.classId);
      AttendanceStatus myStatus = AttendanceStatus.belumAbsen;
      DateTime? recordedAt;
      if (session != null) {
        final att = _findAttendanceEntry(session.id, studentId);
        if (att != null) {
          myStatus = att.status;
          recordedAt = att.recordedAt;
        }
      }

      result.add(
        TodayClassSchedule(
          classId: cls.classId,
          courseCode: cls.courseCode,
          courseName: cls.courseName,
          classGroup: cls.classGroup,
          semester: cls.semester,
          lecturerName: cls.lecturerName,
          scheduleTimeLabel: cls.scheduleTimeLabel,
          location: session?.location ?? cls.defaultLocation,
          enrolledStudentCount: cls.enrolledStudentIds.length,
          session: session?.toDomain(),
          myAttendanceStatus: myStatus,
          myRecordedAt: recordedAt,
        ),
      );
    }
    return result;
  }

  @override
  Future<SessionChallenge> requestSessionChallenge({
    required String accessToken,
    required String deviceId,
    required String sessionId,
  }) async {
    final serverNow = _serverNowUtc();
    final record = _requireAuth(accessToken, deviceId);
    final session = _sessions[sessionId];
    if (session == null ||
        session.status != SessionStatus.open ||
        session.closesAt == null ||
        serverNow.isAfter(session.closesAt!)) {
      throw const ApiException(
        statusCode: 400,
        code: 'SESSION_CLOSED',
        message: 'Sesi presensi belum dibuka atau sudah ditutup oleh dosen.',
      );
    }

    final token = 'ch_${_uuid.v4().replaceAll('-', '').substring(0, 16)}';
    final expiresAt = serverNow.add(const Duration(seconds: 60));
    _challenges[token] = _MockChallenge(
      token: token,
      sessionId: sessionId,
      userId: record.user.id,
      deviceId: deviceId,
      expiresAt: expiresAt,
    );

    return SessionChallenge(
      challengeToken: token,
      sessionId: sessionId,
      expiresAt: expiresAt,
    );
  }

  @override
  Future<AttendanceSubmissionResult> attendSession({
    required String accessToken,
    required String deviceId,
    required AttendSessionRequest request,
  }) async {
    final serverNow = _serverNowUtc();
    final record = _requireAuth(accessToken, deviceId);

    // Lapis 6: Validasi Short-Lived One-Time Challenge Token (Anti-Replay).
    final challenge = _challenges.remove(request.challengeToken);
    if (challenge == null ||
        challenge.sessionId != request.sessionId ||
        challenge.userId != record.user.id ||
        challenge.deviceId != deviceId ||
        serverNow.isAfter(challenge.expiresAt)) {
      throw const ApiException(
        statusCode: 403,
        code: 'CHALLENGE_EXPIRED',
        message: 'Token verifikasi presensi tidak valid atau sudah kedaluwarsa. Ulangi pemindaian.',
      );
    }

    final session = _sessions[request.sessionId];
    if (session == null ||
        session.status != SessionStatus.open ||
        session.closesAt == null ||
        serverNow.isAfter(session.closesAt!)) {
      throw const ApiException(
        statusCode: 400,
        code: 'SESSION_CLOSED',
        message: 'Sesi presensi telah ditutup.',
      );
    }

    if (!request.livenessPassed || request.livenessActions.length < 2) {
      throw const ApiException(
        statusCode: 400,
        code: 'LIVENESS_REQUIRED',
        message: 'Verifikasi liveness belum lengkap.',
      );
    }

    if (request.similarityScore < AppConfig.faceSimilarityThreshold) {
      throw const ApiException(
        statusCode: 403,
        code: 'FACE_MISMATCH',
        message: 'Wajah tidak cocok dengan data wajah terdaftar.',
      );
    }

    // Lapis 4: Server-side Anti-Mock & Haversine Geofence Validation.
    if (request.isMockLocation) {
      throw const ApiException(
        statusCode: 403,
        code: 'MOCK_LOCATION_DETECTED',
        message: 'Server menolak presensi karena terdeteksi Fake GPS.',
      );
    }

    if (request.accuracyMeters > AppConfig.maxGpsAccuracyMeters) {
      throw const ApiException(
        statusCode: 400,
        code: 'POOR_GPS_ACCURACY',
        message: 'Akurasi GPS di luar batas toleransi server.',
      );
    }

    final distanceMeters = GeofenceValidator.haversineDistanceMeters(
      lat1: request.latitude,
      lon1: request.longitude,
      lat2: session.location.latitude,
      lon2: session.location.longitude,
    );

    if (distanceMeters > session.location.radiusMeters) {
      throw ApiException(
        statusCode: 403,
        code: 'OUTSIDE_CAMPUS_RADIUS',
        message:
            'Jarak kamu (${distanceMeters.toStringAsFixed(0)} m) melebihi radius kampus (${session.location.radiusMeters.toStringAsFixed(0)} m).',
      );
    }

    // Cek duplikasi presensi di sesi yang sama.
    final existing = _findAttendanceEntry(session.id, record.user.id);
    if (existing != null) {
      throw const ApiException(
        statusCode: 409,
        code: 'ALREADY_ATTENDED',
        message: 'Kamu sudah tercatat presensi pada sesi ini.',
      );
    }

    // Lapis 5: Penetapan status berdasarkan server time vs lateAfterAt.
    final isLate =
        session.lateAfterAt != null && serverNow.isAfter(session.lateAfterAt!);
    final status = isLate ? AttendanceStatus.terlambat : AttendanceStatus.hadir;

    final entry = _MockAttendanceEntry(
      id: 'att_${_uuid.v4().substring(0, 8)}',
      sessionId: session.id,
      studentId: record.user.id,
      status: status,
      method: VerificationMethod.faceBiometric,
      similarityScore: request.similarityScore,
      distanceMeters: distanceMeters,
      recordedAt: serverNow,
    );
    _attendanceEntries.add(entry);

    final cls = _classes[session.classId]!;
    return AttendanceSubmissionResult(
      record: AttendanceRecord(
        id: entry.id,
        sessionId: session.id,
        courseCode: cls.courseCode,
        courseName: cls.courseName,
        meetingLabel: session.meetingLabel,
        locationName: session.location.name,
        status: status,
        method: VerificationMethod.faceBiometric,
        recordedAt: serverNow,
        similarityScore: request.similarityScore,
        distanceMeters: distanceMeters,
      ),
      serverTime: serverNow,
    );
  }

  @override
  Future<LeaveRequest> submitLeaveRequest({
    required String accessToken,
    required String deviceId,
    required String sessionId,
    required LeaveType leaveType,
    required String reason,
    required String fileName,
    required String mimeType,
    required Uint8List fileBytes,
  }) async {
    final serverNow = _serverNowUtc();
    final record = _requireAuth(accessToken, deviceId);
    final session = _sessions[sessionId];
    if (session == null) {
      throw const ApiException(
        statusCode: 404,
        code: 'SESSION_NOT_FOUND',
        message: 'Sesi perkuliahan tidak ditemukan.',
      );
    }
    if (fileBytes.isEmpty || fileBytes.length > AppConfig.maxAttachmentBytes) {
      throw const ApiException(
        statusCode: 400,
        code: 'INVALID_ATTACHMENT',
        message: 'Ukuran surat harus lebih dari 0 byte dan maksimal 5 MB.',
      );
    }

    final cls = _classes[session.classId]!;
    final leave = LeaveRequest(
      id: 'leave_${_uuid.v4().substring(0, 8)}',
      sessionId: session.id,
      courseCode: cls.courseCode,
      courseName: cls.courseName,
      studentId: record.user.id,
      studentName: record.user.fullName,
      studentNim: record.user.identifier,
      leaveType: leaveType,
      reason: reason.trim(),
      attachmentFileName: fileName,
      attachmentMimeType: mimeType,
      attachmentSizeBytes: fileBytes.length,
      status: LeaveReviewStatus.pending,
      createdAt: serverNow,
    );
    _leaveRequests.insert(0, leave);
    return leave;
  }

  @override
  Future<List<LeaveRequest>> getStudentLeaves({
    required String accessToken,
    required String deviceId,
  }) async {
    _serverNowUtc();
    final record = _requireAuth(accessToken, deviceId);
    return _leaveRequests
        .where((item) => item.studentId == record.user.id)
        .toList(growable: false);
  }

  @override
  Future<
    ({List<CourseAttendanceSummary> summaries, List<AttendanceRecord> records})
  >
  getAttendanceHistory({
    required String accessToken,
    required String deviceId,
  }) async {
    _serverNowUtc();
    final record = _requireAuth(accessToken, deviceId);
    final studentId = record.user.id;

    final entries =
        _attendanceEntries
            .where((entry) => entry.studentId == studentId)
            .toList()
          ..sort((a, b) => b.recordedAt.compareTo(a.recordedAt));

    final records = entries
        .map((entry) {
          final session = _sessions[entry.sessionId]!;
          final cls = _classes[session.classId]!;
          return AttendanceRecord(
            id: entry.id,
            sessionId: entry.sessionId,
            courseCode: cls.courseCode,
            courseName: cls.courseName,
            meetingLabel: session.meetingLabel,
            locationName: session.location.name,
            status: entry.status,
            method: entry.method,
            recordedAt: entry.recordedAt,
            similarityScore: entry.similarityScore,
            distanceMeters: entry.distanceMeters,
            note: entry.note,
          );
        })
        .toList(growable: false);

    final summaries = <CourseAttendanceSummary>[];
    for (final cls in _classes.values) {
      if (!cls.enrolledStudentIds.contains(studentId)) continue;
      final courseRecords = records
          .where((r) => r.courseCode == cls.courseCode)
          .toList();
      summaries.add(
        CourseAttendanceSummary(
          courseCode: cls.courseCode,
          courseName: cls.courseName,
          totalMeetings: courseRecords.length,
          hadirCount: courseRecords
              .where((r) => r.status == AttendanceStatus.hadir)
              .length,
          terlambatCount: courseRecords
              .where((r) => r.status == AttendanceStatus.terlambat)
              .length,
          sakitCount: courseRecords
              .where((r) => r.status == AttendanceStatus.sakit)
              .length,
          izinCount: courseRecords
              .where((r) => r.status == AttendanceStatus.izin)
              .length,
          alpaCount: courseRecords
              .where((r) => r.status == AttendanceStatus.alpa)
              .length,
        ),
      );
    }

    return (summaries: summaries, records: records);
  }

  @override
  Future<List<TodayClassSchedule>> getLecturerTodayClasses({
    required String accessToken,
    required String deviceId,
  }) async {
    _serverNowUtc();
    final record = _requireAuth(accessToken, deviceId);
    if (record.user.role != UserRole.dosen) {
      throw const ApiException(
        statusCode: 403,
        code: 'FORBIDDEN',
        message: 'Hanya akun dosen yang dapat mengakses jadwal mengajar.',
      );
    }

    final result = <TodayClassSchedule>[];
    for (final cls in _classes.values) {
      if (cls.lecturerId != record.user.id) continue;
      final session = _latestTodaySessionForClass(cls.classId);
      result.add(
        TodayClassSchedule(
          classId: cls.classId,
          courseCode: cls.courseCode,
          courseName: cls.courseName,
          classGroup: cls.classGroup,
          semester: cls.semester,
          lecturerName: cls.lecturerName,
          scheduleTimeLabel: cls.scheduleTimeLabel,
          location: session?.location ?? cls.defaultLocation,
          enrolledStudentCount: cls.enrolledStudentIds.length,
          session: session?.toDomain(),
        ),
      );
    }
    return result;
  }

  @override
  Future<AttendanceSession> openSession({
    required String accessToken,
    required String deviceId,
    required OpenSessionRequest request,
  }) async {
    final serverNow = _serverNowUtc();
    final record = _requireAuth(accessToken, deviceId);
    if (record.user.role != UserRole.dosen) {
      throw const ApiException(
        statusCode: 403,
        code: 'FORBIDDEN',
        message: 'Hanya dosen yang berhak membuka sesi presensi.',
      );
    }

    final cls = _classes[request.classId];
    final location = _locations[request.locationId];
    if (cls == null || location == null) {
      throw const ApiException(
        statusCode: 404,
        code: 'NOT_FOUND',
        message: 'Kelas atau lokasi gedung tidak ditemukan.',
      );
    }

    final session = _MockSessionRecord(
      id: 'ses_${cls.classId}_${_uuid.v4().substring(0, 6)}',
      classId: cls.classId,
      meetingLabel: 'Pertemuan Hari Ini',
      status: SessionStatus.open,
      location: location,
      openedAt: serverNow,
      lateAfterAt: serverNow.add(
        Duration(minutes: request.lateToleranceMinutes),
      ),
      closesAt: serverNow.add(Duration(minutes: request.durationMinutes)),
    );
    _sessions[session.id] = session;
    return session.toDomain();
  }

  @override
  Future<AttendanceSession> closeSession({
    required String accessToken,
    required String deviceId,
    required String sessionId,
  }) async {
    final serverNow = _serverNowUtc();
    final record = _requireAuth(accessToken, deviceId);
    if (record.user.role != UserRole.dosen) {
      throw const ApiException(
        statusCode: 403,
        code: 'FORBIDDEN',
        message: 'Hanya dosen yang dapat menutup sesi presensi.',
      );
    }

    final session = _sessions[sessionId];
    if (session == null) {
      throw const ApiException(
        statusCode: 404,
        code: 'NOT_FOUND',
        message: 'Sesi presensi tidak ditemukan.',
      );
    }

    session.status = SessionStatus.closed;
    session.closesAt = serverNow;
    return session.toDomain();
  }

  @override
  Future<List<SessionStudentRosterItem>> getSessionRoster({
    required String accessToken,
    required String deviceId,
    required String sessionId,
  }) async {
    _serverNowUtc();
    _requireAuth(accessToken, deviceId);
    final session = _sessions[sessionId];
    if (session == null) {
      throw const ApiException(
        statusCode: 404,
        code: 'NOT_FOUND',
        message: 'Sesi tidak ditemukan.',
      );
    }

    final cls = _classes[session.classId]!;
    return cls.enrolledStudentIds
        .map((studentId) {
          final student = _usersById[studentId]!.user;
          final entry = _findAttendanceEntry(sessionId, studentId);
          return SessionStudentRosterItem(
            studentId: student.id,
            nim: student.identifier,
            fullName: student.fullName,
            classGroup: student.classGroup ?? '-',
            status: entry?.status ?? AttendanceStatus.belumAbsen,
            method: entry?.method,
            similarityScore: entry?.similarityScore,
            distanceMeters: entry?.distanceMeters,
            note: entry?.note,
            recordedAt: entry?.recordedAt,
          );
        })
        .toList(growable: false);
  }

  @override
  Future<SessionStudentRosterItem> markManualAttendance({
    required String accessToken,
    required String deviceId,
    required String sessionId,
    required String studentId,
    required AttendanceStatus status,
    required String note,
  }) async {
    final serverNow = _serverNowUtc();
    final record = _requireAuth(accessToken, deviceId);
    if (record.user.role != UserRole.dosen) {
      throw const ApiException(
        statusCode: 403,
        code: 'FORBIDDEN',
        message: 'Hanya dosen yang dapat mencatat presensi manual.',
      );
    }

    if (note.trim().isEmpty) {
      throw const ApiException(
        statusCode: 400,
        code: 'NOTE_REQUIRED',
        message: 'Alasan presensi manual wajib diisi untuk log audit.',
      );
    }

    final session = _sessions[sessionId];
    final student = _usersById[studentId]?.user;
    if (session == null || student == null) {
      throw const ApiException(
        statusCode: 404,
        code: 'NOT_FOUND',
        message: 'Sesi atau mahasiswa tidak ditemukan.',
      );
    }

    _attendanceEntries.removeWhere(
      (e) => e.sessionId == sessionId && e.studentId == studentId,
    );
    final entry = _MockAttendanceEntry(
      id: 'att_man_${_uuid.v4().substring(0, 8)}',
      sessionId: sessionId,
      studentId: studentId,
      status: status,
      method: VerificationMethod.manualLecturer,
      note: note.trim(),
      recordedAt: serverNow,
    );
    _attendanceEntries.add(entry);

    return SessionStudentRosterItem(
      studentId: student.id,
      nim: student.identifier,
      fullName: student.fullName,
      classGroup: student.classGroup ?? '-',
      status: entry.status,
      method: entry.method,
      note: entry.note,
      recordedAt: entry.recordedAt,
    );
  }

  @override
  Future<List<LeaveRequest>> getLecturerLeaves({
    required String accessToken,
    required String deviceId,
    LeaveReviewStatus? filterStatus,
  }) async {
    _serverNowUtc();
    final record = _requireAuth(accessToken, deviceId);
    if (record.user.role != UserRole.dosen) {
      throw const ApiException(
        statusCode: 403,
        code: 'FORBIDDEN',
        message: 'Hanya dosen yang dapat meninjau surat sakit/izin.',
      );
    }
    if (filterStatus == null) {
      return List<LeaveRequest>.unmodifiable(_leaveRequests);
    }
    return _leaveRequests
        .where((item) => item.status == filterStatus)
        .toList(growable: false);
  }

  @override
  Future<LeaveRequest> reviewLeaveRequest({
    required String accessToken,
    required String deviceId,
    required String leaveId,
    required LeaveReviewStatus decision,
    String? reviewNote,
  }) async {
    final serverNow = _serverNowUtc();
    final record = _requireAuth(accessToken, deviceId);
    if (record.user.role != UserRole.dosen) {
      throw const ApiException(
        statusCode: 403,
        code: 'FORBIDDEN',
        message: 'Hanya dosen yang dapat menyetujui/menolak surat sakit.',
      );
    }

    final index = _leaveRequests.indexWhere((item) => item.id == leaveId);
    if (index < 0) {
      throw const ApiException(
        statusCode: 404,
        code: 'NOT_FOUND',
        message: 'Pengajuan surat tidak ditemukan.',
      );
    }

    final old = _leaveRequests[index];
    final updated = LeaveRequest(
      id: old.id,
      sessionId: old.sessionId,
      courseCode: old.courseCode,
      courseName: old.courseName,
      studentId: old.studentId,
      studentName: old.studentName,
      studentNim: old.studentNim,
      leaveType: old.leaveType,
      reason: old.reason,
      attachmentFileName: old.attachmentFileName,
      attachmentMimeType: old.attachmentMimeType,
      attachmentSizeBytes: old.attachmentSizeBytes,
      status: decision,
      createdAt: old.createdAt,
      reviewNote: reviewNote?.trim().isEmpty == true
          ? null
          : reviewNote?.trim(),
      reviewedByName: record.user.fullName,
      reviewedAt: serverNow,
    );
    _leaveRequests[index] = updated;

    // Jika disetujui, otomatis perbarui record kehadiran pada sesi tersebut menjadi SAKIT atau IZIN.
    if (decision == LeaveReviewStatus.approved) {
      _attendanceEntries.removeWhere(
        (e) => e.sessionId == old.sessionId && e.studentId == old.studentId,
      );
      _attendanceEntries.add(
        _MockAttendanceEntry(
          id: 'att_leave_${_uuid.v4().substring(0, 8)}',
          sessionId: old.sessionId,
          studentId: old.studentId,
          status: old.leaveType == LeaveType.sakit
              ? AttendanceStatus.sakit
              : AttendanceStatus.izin,
          method: VerificationMethod.leaveApproved,
          note: 'Surat disetujui: ${old.attachmentFileName}',
          recordedAt: serverNow,
        ),
      );
    }

    return updated;
  }

  @override
  Future<void> changePassword({
    required String accessToken,
    required String deviceId,
    required String currentPassword,
    required String newPassword,
  }) async {
    _serverNowUtc();
    final record = _requireAuth(accessToken, deviceId);
    if (record.password != currentPassword) {
      throw const ApiException(
        statusCode: 401,
        code: 'INVALID_CREDENTIALS',
        message: 'Kata sandi saat ini tidak cocok.',
      );
    }
    if (newPassword.length < 8) {
      throw const ApiException(
        statusCode: 422,
        code: 'VALIDATION_ERROR',
        message: 'Kata sandi baru minimal 8 karakter.',
      );
    }
    record.password = newPassword;
  }

  @override
  Future<bool> updateReminderSetting({
    required String accessToken,
    required String deviceId,
    required bool reminderEnabled,
  }) async {
    _serverNowUtc();
    _requireAuth(accessToken, deviceId);
    return reminderEnabled;
  }

  @override
  Future<String> requestFaceReregister({
    required String accessToken,
    required String deviceId,
    required String reason,
  }) async {
    _serverNowUtc();
    _requireAuth(accessToken, deviceId);
    if (reason.trim().length < 5) {
      throw const ApiException(
        statusCode: 422,
        code: 'VALIDATION_ERROR',
        message: 'Alasan daftar ulang minimal 5 karakter.',
      );
    }
    return 'Permintaan daftar ulang wajah berhasil dikirim ke bagian akademik.';
  }

  /// Helper khusus test untuk mensimulasikan persetujuan reset wajah oleh admin.
  void adminResetFaceForTesting(String identifier) {
    for (final record in _usersById.values) {
      if (record.user.identifier != identifier) continue;
      record.faceEmbedding = null;
      record.user = User(
        id: record.user.id,
        role: record.user.role,
        identifier: record.user.identifier,
        fullName: record.user.fullName,
        email: record.user.email,
        studyProgram: record.user.studyProgram,
        activeSemester: record.user.activeSemester,
        classGroup: record.user.classGroup,
        boundDeviceId: record.user.boundDeviceId,
        hasFaceProfile: false,
        faceIsLocked: false,
        faceEnrolledAt: null,
      );
      break;
    }
  }

  @override
  Future<List<AppNotificationItem>> getNotifications({
    required String accessToken,
    required String deviceId,
  }) async {
    final now = _serverNowUtc();
    _requireAuth(accessToken, deviceId);
    return <AppNotificationItem>[
      AppNotificationItem(
        id: 'notif_1',
        type: 'class_started',
        title: 'Sesi presensi dibuka',
        body: 'Pemrograman Mobile sedang berlangsung.',
        isRead: false,
        createdAt: now.subtract(const Duration(minutes: 10)),
      ),
    ];
  }

  @override
  Future<Uint8List> downloadLeaveAttachment({
    required String accessToken,
    required String deviceId,
    required String leaveId,
  }) async {
    _serverNowUtc();
    _requireAuth(accessToken, deviceId);
    return Uint8List.fromList(List<int>.filled(64, 37));
  }

  _MockSessionRecord? _latestTodaySessionForClass(String classId) {
    final matching = _sessions.values
        .where((s) => s.classId == classId && !s.id.endsWith('_p6'))
        .toList();
    if (matching.isEmpty) return null;
    matching.sort((a, b) {
      final at = a.openedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      final bt = b.openedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      return bt.compareTo(at);
    });
    return matching.first;
  }

  _MockAttendanceEntry? _findAttendanceEntry(
    String sessionId,
    String studentId,
  ) {
    for (final entry in _attendanceEntries) {
      if (entry.sessionId == sessionId && entry.studentId == studentId) {
        return entry;
      }
    }
    return null;
  }
}

class _MockUserRecord {
  _MockUserRecord({
    required this.user,
    required this.password,
    this.faceEmbedding,
  });

  User user;
  String password;
  List<double>? faceEmbedding;
}

class _MockClassRecord {
  _MockClassRecord({
    required this.classId,
    required this.courseCode,
    required this.courseName,
    required this.classGroup,
    required this.semester,
    required this.lecturerId,
    required this.lecturerName,
    required this.scheduleTimeLabel,
    required this.defaultLocation,
    required this.enrolledStudentIds,
  });

  final String classId;
  final String courseCode;
  final String courseName;
  final String classGroup;
  final int semester;
  final String lecturerId;
  final String lecturerName;
  final String scheduleTimeLabel;
  final CampusLocation defaultLocation;
  final List<String> enrolledStudentIds;
}

class _MockSessionRecord {
  _MockSessionRecord({
    required this.id,
    required this.classId,
    required this.meetingLabel,
    required this.status,
    required this.location,
    this.openedAt,
    this.lateAfterAt,
    this.closesAt,
  });

  final String id;
  final String classId;
  final String meetingLabel;
  SessionStatus status;
  final CampusLocation location;
  final DateTime? openedAt;
  final DateTime? lateAfterAt;
  DateTime? closesAt;

  AttendanceSession toDomain() => AttendanceSession(
    id: id,
    classId: classId,
    status: status,
    location: location,
    openedAt: openedAt,
    lateAfterAt: lateAfterAt,
    closesAt: closesAt,
  );
}

class _MockChallenge {
  _MockChallenge({
    required this.token,
    required this.sessionId,
    required this.userId,
    required this.deviceId,
    required this.expiresAt,
  });

  final String token;
  final String sessionId;
  final String userId;
  final String deviceId;
  final DateTime expiresAt;
}

class _MockAttendanceEntry {
  _MockAttendanceEntry({
    required this.id,
    required this.sessionId,
    required this.studentId,
    required this.status,
    required this.method,
    required this.recordedAt,
    this.similarityScore,
    this.distanceMeters,
    this.note,
  });

  final String id;
  final String sessionId;
  final String studentId;
  final AttendanceStatus status;
  final VerificationMethod method;
  final DateTime recordedAt;
  final double? similarityScore;
  final double? distanceMeters;
  final String? note;
}
