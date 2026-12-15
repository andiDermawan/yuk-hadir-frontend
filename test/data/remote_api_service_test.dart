import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yuk_hadir/data/models/api_exception.dart';
import 'package:yuk_hadir/data/models/api_models.dart';
import 'package:yuk_hadir/data/services/remote_api_service.dart';
import 'package:yuk_hadir/data/services/server_time_service.dart';
import 'package:yuk_hadir/domain/models/attendance_session.dart';
import 'package:yuk_hadir/domain/models/leave_request.dart';
import 'package:yuk_hadir/domain/models/user.dart';

typedef _AdapterHandler =
    ResponseBody Function(
      RequestOptions options,
      String bodyText,
    );

class _FakeHttpClientAdapter implements HttpClientAdapter {
  _FakeHttpClientAdapter(this.handler);

  final _AdapterHandler handler;
  final List<RequestOptions> capturedRequests = <RequestOptions>[];
  final List<String> capturedBodies = <String>[];

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final chunks = <int>[];
    if (requestStream != null) {
      await for (final chunk in requestStream) {
        chunks.addAll(chunk);
      }
    }
    final bodyText = utf8.decode(chunks, allowMalformed: true);
    capturedRequests.add(options);
    capturedBodies.add(bodyText);
    return handler(options, bodyText);
  }
}

ResponseBody _jsonResponse(Map<String, dynamic> body, {int status = 200}) {
  return ResponseBody.fromString(
    jsonEncode(body),
    status,
    headers: <String, List<String>>{
      Headers.contentTypeHeader: <String>[Headers.jsonContentType],
    },
  );
}

void main() {
  const serverTimeIso = '2026-12-15T12:00:00+08:00';
  final sampleLocation = <String, dynamic>{
    'id': '1',
    'name': 'Gedung Teknik · Lab 1',
    'latitude': -3.29861,
    'longitude': 114.58911,
    'radius_meters': 100.0,
  };
  final sampleUser = <String, dynamic>{
    'id': '3',
    'role': 'mahasiswa',
    'identifier': '220101001',
    'full_name': 'Budi Santoso (Demo)',
    'email': 'budi.demo@hadira.ac.id',
    'study_program': 'Teknik Informatika',
    'active_semester': 4,
    'class_group': 'TI-4A',
    'bound_device_id': 'android_dev_1',
    'has_face_profile': true,
    'face_is_locked': true,
    'face_enrolled_at': '2026-12-15T10:00:00+08:00',
  };

  test('RemoteApiService sesuai kontrak V1 backend (mahasiswa, dosen, error)', () async {
    late _FakeHttpClientAdapter adapter;
    final dio = Dio(
      BaseOptions(
        baseUrl: 'http://10.0.2.2:8080/api/v1',
        contentType: Headers.jsonContentType,
        headers: const <String, dynamic>{'Accept': 'application/json'},
      ),
    );
    adapter = _FakeHttpClientAdapter((options, bodyText) {
      final key = '${options.method} ${options.path}';
      switch (key) {
        case 'POST /auth/login':
          final payload = jsonDecode(bodyText) as Map<String, dynamic>;
          if (payload['identifier'] == '220101002') {
            return _jsonResponse({
              'code': 'DEVICE_MISMATCH',
              'message': 'Perangkat ini sudah terikat dengan akun mahasiswa lain.',
              'server_time': serverTimeIso,
            }, status: 403);
          }
          return _jsonResponse({
            'access_token': 'jwt_token_123',
            'user': sampleUser,
            'face_embedding': List<double>.filled(192, 0.05),
            'campus_locations': [sampleLocation],
            'server_time': serverTimeIso,
          });
        case 'GET /me':
          return _jsonResponse({
            'user': sampleUser,
            'face_embedding': List<double>.filled(192, 0.05),
            'campus_locations': [sampleLocation],
            'server_time': serverTimeIso,
          });
        case 'POST /face/enroll':
          return _jsonResponse({
            'code': 'FACE_LOCKED',
            'message': 'Wajah sudah terdaftar dan terkunci.',
            'server_time': serverTimeIso,
          }, status: 403);
        case 'POST /auth/logout':
          return _jsonResponse({
            'message': 'Berhasil keluar',
            'server_time': serverTimeIso,
          });
        case 'GET /classes/today':
          return _jsonResponse({
            'classes': [
              {
                'class_id': '1',
                'course_code': 'TI-501',
                'course_name': 'Pemrograman Mobile',
                'class_group': 'A',
                'semester': 5,
                'lecturer_name': 'Dr. Ahmad Fauzi, M.Kom.',
                'schedule_time_label': '08:00 - 09:40',
                'location': sampleLocation,
                'enrolled_student_count': 8,
                'session': {
                  'id': '10',
                  'class_id': '1',
                  'status': 'OPEN',
                  'location': sampleLocation,
                  'opened_at': '2026-12-15T08:00:00+08:00',
                  'late_after_at': '2026-12-15T08:15:00+08:00',
                  'closes_at': '2026-12-15T08:45:00+08:00',
                },
                'my_attendance_status': 'BELUM_ABSEN',
                'my_recorded_at': null,
              },
            ],
            'server_time': serverTimeIso,
          });
        case 'POST /sessions/10/challenge':
          return _jsonResponse({
            'challenge_token': 'chal_abc',
            'expires_at': '2026-12-15T12:01:00+08:00',
            'server_time': serverTimeIso,
          });
        case 'POST /sessions/10/attend':
          return _jsonResponse({
            'record': {
              'id': '99',
              'session_id': '10',
              'course_code': 'TI-501',
              'course_name': 'Pemrograman Mobile',
              'meeting_label': 'Pertemuan 13',
              'location_name': 'Gedung Teknik · Lab 1',
              'status': 'TERLAMBAT',
              'method': 'FACE_BIOMETRIC',
              'recorded_at': '2026-12-15T08:22:00+08:00',
              'similarity_score': 0.91,
              'distance_meters': 15.2,
              'note': null,
            },
            'server_time': serverTimeIso,
          }, status: 201);
        case 'POST /leaves':
          return _jsonResponse({
            'leave_request': {
              'id': '5',
              'session_id': '10',
              'course_code': 'TI-501',
              'course_name': 'Pemrograman Mobile',
              'student_id': '3',
              'student_name': 'Budi Santoso (Demo)',
              'student_nim': '220101001',
              'leave_type': 'SAKIT',
              'reason': 'Demam tinggi',
              'attachment_file_name': 'surat.pdf',
              'attachment_mime_type': 'application/pdf',
              'attachment_size_bytes': 128,
              'status': 'PENDING',
              'created_at': '2026-12-15T09:00:00+08:00',
              'review_note': null,
              'reviewed_by_name': null,
              'reviewed_at': null,
            },
            'server_time': serverTimeIso,
          }, status: 201);
        case 'GET /attendance/history':
          return _jsonResponse({
            'summaries': [
              {
                'course_code': 'TI-501',
                'course_name': 'Pemrograman Mobile',
                'total_meetings': 2,
                'hadir_count': 1,
                'terlambat_count': 1,
                'sakit_count': 0,
                'izin_count': 0,
                'alpa_count': 0,
              },
            ],
            'records': [
              {
                'id': '99',
                'session_id': '10',
                'course_code': 'TI-501',
                'course_name': 'Pemrograman Mobile',
                'meeting_label': 'Pertemuan 13',
                'location_name': 'Gedung Teknik · Lab 1',
                'status': 'TERLAMBAT',
                'method': 'FACE_BIOMETRIC',
                'recorded_at': '2026-12-15T08:22:00+08:00',
                'similarity_score': 0.91,
                'distance_meters': 15.2,
                'note': null,
              },
            ],
            'server_time': serverTimeIso,
          });
        case 'GET /lecturer/classes/today':
          return _jsonResponse({'classes': [], 'server_time': serverTimeIso});
        case 'POST /lecturer/sessions/open':
          return _jsonResponse({
            'session': {
              'id': '10',
              'class_id': '1',
              'status': 'OPEN',
              'location': sampleLocation,
              'opened_at': '2026-12-15T08:00:00+08:00',
              'late_after_at': '2026-12-15T08:15:00+08:00',
              'closes_at': '2026-12-15T08:45:00+08:00',
            },
            'server_time': serverTimeIso,
          }, status: 201);
        case 'GET /lecturer/sessions/10/records':
          return _jsonResponse({
            'roster': [
              {
                'student_id': '3',
                'nim': '220101001',
                'full_name': 'Budi Santoso',
                'class_group': 'TI-4A',
                'status': 'TERLAMBAT',
                'method': 'FACE_BIOMETRIC',
                'similarity_score': 0.91,
                'distance_meters': 15.2,
                'note': null,
                'recorded_at': '2026-12-15T08:22:00+08:00',
              },
            ],
            'server_time': serverTimeIso,
          });
        case 'POST /lecturer/sessions/10/manual-attend':
          return _jsonResponse({
            'item': {
              'student_id': '3',
              'nim': '220101001',
              'full_name': 'Budi Santoso',
              'class_group': 'TI-4A',
              'status': 'TERLAMBAT',
              'method': 'MANUAL_LECTURER',
              'similarity_score': null,
              'distance_meters': null,
              'note': 'Kamera rusak',
              'recorded_at': '2026-12-15T08:25:00+08:00',
            },
            'server_time': serverTimeIso,
          });
        case 'POST /lecturer/sessions/10/close':
          return _jsonResponse({
            'session': {
              'id': '10',
              'class_id': '1',
              'status': 'CLOSED',
              'location': sampleLocation,
              'opened_at': '2026-12-15T08:00:00+08:00',
              'late_after_at': '2026-12-15T08:15:00+08:00',
              'closes_at': '2026-12-15T08:45:00+08:00',
            },
            'server_time': serverTimeIso,
          });
        case 'GET /lecturer/leaves':
          return _jsonResponse({'leaves': [], 'server_time': serverTimeIso});
        case 'PATCH /lecturer/leaves/5/review':
          return _jsonResponse({
            'leave_request': {
              'id': '5',
              'session_id': '10',
              'course_code': 'TI-501',
              'course_name': 'Pemrograman Mobile',
              'student_id': '3',
              'student_name': 'Budi Santoso (Demo)',
              'student_nim': '220101001',
              'leave_type': 'SAKIT',
              'reason': 'Demam tinggi',
              'attachment_file_name': 'surat.pdf',
              'attachment_mime_type': 'application/pdf',
              'attachment_size_bytes': 128,
              'status': 'APPROVED',
              'created_at': '2026-12-15T09:00:00+08:00',
              'review_note': 'Cepat sembuh',
              'reviewed_by_name': 'Dr. Ahmad Fauzi, M.Kom.',
              'reviewed_at': '2026-12-15T09:30:00+08:00',
            },
            'server_time': serverTimeIso,
          });
      }
      return _jsonResponse({'code': 'NOT_FOUND', 'message': 'Unknown $key'}, status: 404);
    });
    dio.httpClientAdapter = adapter;

    final serverTime = ServerTimeService();
    final api = RemoteApiService(serverTimeService: serverTime, dio: dio);

    // 1. Login + ServerTime sync + Device Mismatch mapping
    final auth = await api.login(
      identifier: '220101001',
      password: 'password123',
      deviceId: 'android_dev_1',
      deviceName: 'Pixel',
    );
    expect(auth.accessToken, 'jwt_token_123');
    expect(auth.user.role, UserRole.mahasiswa);
    expect(auth.faceEmbedding?.length, 192);
    expect(serverTime.lastSyncedAt, DateTime.parse(serverTimeIso).toUtc());

    await expectLater(
      () => api.login(
        identifier: '220101002',
        password: 'password123',
        deviceId: 'android_dev_1',
        deviceName: 'Pixel',
      ),
      throwsA(
        isA<ApiException>().having((e) => e.code, 'code', 'DEVICE_MISMATCH'),
      ),
    );

    // 2. Profile & Face Lock error
    final profile = await api.getMyProfile(
      accessToken: 'jwt_token_123',
      deviceId: 'android_dev_1',
    );
    expect(profile.user.identifier, '220101001');
    await expectLater(
      () => api.enrollFace(
        accessToken: 'jwt_token_123',
        deviceId: 'android_dev_1',
        embedding: const [0.1, 0.2],
        sampleCount: 3,
      ),
      throwsA(isA<ApiException>().having((e) => e.code, 'code', 'FACE_LOCKED')),
    );

    // 3. Classes, Challenge, Attend (TERLAMBAT) & History (terlambatCount)
    final classes = await api.getStudentTodayClasses(
      accessToken: 'jwt_token_123',
      deviceId: 'android_dev_1',
    );
    expect(classes.single.session?.status, SessionStatus.open);

    final chal = await api.requestSessionChallenge(
      accessToken: 'jwt_token_123',
      deviceId: 'android_dev_1',
      sessionId: '10',
    );
    expect(chal.challengeToken, 'chal_abc');

    final attend = await api.attendSession(
      accessToken: 'jwt_token_123',
      deviceId: 'android_dev_1',
      request: const AttendSessionRequest(
        sessionId: '10',
        challengeToken: 'chal_abc',
        deviceId: 'android_dev_1',
        similarityScore: 0.91,
        livenessPassed: true,
        livenessActions: ['BLINK', 'TURN_LEFT'],
        latitude: -3.29861,
        longitude: 114.58911,
        accuracyMeters: 10,
        isMockLocation: false,
      ),
    );
    expect(attend.record.status, AttendanceStatus.terlambat);

    final history = await api.getAttendanceHistory(
      accessToken: 'jwt_token_123',
      deviceId: 'android_dev_1',
    );
    expect(history.summaries.single.terlambatCount, 1);
    expect(history.records.single.status, AttendanceStatus.terlambat);

    // 4. Multipart leave upload uses multipart/form-data (not application/json)
    final leave = await api.submitLeaveRequest(
      accessToken: 'jwt_token_123',
      deviceId: 'android_dev_1',
      sessionId: '10',
      leaveType: LeaveType.sakit,
      reason: 'Demam tinggi',
      fileName: 'surat.pdf',
      mimeType: 'application/pdf',
      fileBytes: Uint8List.fromList([37, 80, 68, 70]),
    );
    expect(leave.status, LeaveReviewStatus.pending);
    final leaveReqIndex = adapter.capturedRequests.indexWhere(
      (r) => r.path == '/leaves' && r.method == 'POST',
    );
    expect(
      adapter.capturedRequests[leaveReqIndex].contentType,
      contains('multipart/form-data'),
    );
    expect(adapter.capturedBodies[leaveReqIndex], contains('name="attachment"'));

    // 5. Lecturer flow + Logout revocation
    final session = await api.openSession(
      accessToken: 'jwt_token_123',
      deviceId: 'android_dev_1',
      request: const OpenSessionRequest(
        classId: '1',
        locationId: '1',
        durationMinutes: 45,
        lateToleranceMinutes: 15,
      ),
    );
    expect(session.status, SessionStatus.open);

    final roster = await api.getSessionRoster(
      accessToken: 'jwt_token_123',
      deviceId: 'android_dev_1',
      sessionId: '10',
    );
    expect(roster.single.status, AttendanceStatus.terlambat);

    final manual = await api.markManualAttendance(
      accessToken: 'jwt_token_123',
      deviceId: 'android_dev_1',
      sessionId: '10',
      studentId: '3',
      status: AttendanceStatus.terlambat,
      note: 'Kamera rusak',
    );
    expect(manual.status, AttendanceStatus.terlambat);

    final closed = await api.closeSession(
      accessToken: 'jwt_token_123',
      deviceId: 'android_dev_1',
      sessionId: '10',
    );
    expect(closed.status, SessionStatus.closed);

    final reviewed = await api.reviewLeaveRequest(
      accessToken: 'jwt_token_123',
      deviceId: 'android_dev_1',
      leaveId: '5',
      decision: LeaveReviewStatus.approved,
      reviewNote: 'Cepat sembuh',
    );
    expect(reviewed.status, LeaveReviewStatus.approved);

    await api.logout(accessToken: 'jwt_token_123', deviceId: 'android_dev_1');
    expect(
      adapter.capturedRequests.last.path,
      '/auth/logout',
    );
  });
}
