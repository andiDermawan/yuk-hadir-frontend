import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:yuk_hadir/app/service_locator.dart';
import 'package:yuk_hadir/data/models/api_exception.dart';
import 'package:yuk_hadir/data/models/api_models.dart';
import 'package:yuk_hadir/data/services/server_time_service.dart';
import 'package:yuk_hadir/domain/models/attendance_session.dart';
import 'package:yuk_hadir/domain/models/leave_request.dart';

import '../helpers/fake_api_service.dart';
import '../helpers/fake_location_service.dart';

void main() {
  group('MockApiService Anti-Cheat & Dual-Role Flows', () {
    late ServiceLocator locator;
    late MockApiService api;

    setUp(() {
      final fakeApi = MockApiService(serverTimeService: ServerTimeService());
      locator = ServiceLocator.create(
        forTesting: true,
        apiService: fakeApi,
        locationService: FakeLocationService(),
      );
      api = fakeApi;
    });

    test(
      'Device Binding menolak akun mahasiswa berbeda di HP yang sama',
      () async {
        await api.login(
          identifier: '220101001',
          password: 'mahasiswa123',
          deviceId: 'hp_budi',
          deviceName: 'Pixel 8',
        );

        await expectLater(
          () => api.login(
            identifier: '220101002',
            password: 'mahasiswa123',
            deviceId: 'hp_budi',
            deviceName: 'Pixel 8',
          ),
          throwsA(
            isA<ApiException>().having(
              (e) => e.code,
              'code',
              'DEVICE_MISMATCH',
            ),
          ),
        );
      },
    );

    test('Face Lock menolak pendaftaran wajah ulang oleh mahasiswa', () async {
      final auth = await api.login(
        identifier: '220101001',
        password: 'mahasiswa123',
        deviceId: 'hp_budi',
        deviceName: 'Pixel 8',
      );

      final embedding = List<double>.filled(192, 0.1);
      final enrolledUser = await api.enrollFace(
        accessToken: auth.accessToken,
        deviceId: 'hp_budi',
        embedding: embedding,
        sampleCount: 3,
      );
      expect(enrolledUser.faceIsLocked, isTrue);

      await expectLater(
        () => api.enrollFace(
          accessToken: auth.accessToken,
          deviceId: 'hp_budi',
          embedding: embedding,
          sampleCount: 3,
        ),
        throwsA(
          isA<ApiException>().having((e) => e.code, 'code', 'FACE_LOCKED'),
        ),
      );
    });

    test('Dosen membuka sesi -> Mahasiswa meminta challenge sekali pakai -> Presensi Hadir & Anti-Replay', () async {
      final lecturerAuth = await api.login(
        identifier: '0412088901',
        password: 'dosen123',
        deviceId: 'tab_dosen',
        deviceName: 'iPad Pro',
      );
      final openedSession = await api.openSession(
        accessToken: lecturerAuth.accessToken,
        deviceId: 'tab_dosen',
        request: const OpenSessionRequest(
          classId: 'cls_if402',
          locationId: 'loc_gku',
          durationMinutes: 45,
          lateToleranceMinutes: 15,
        ),
      );
      expect(openedSession.status, SessionStatus.open);

      final studentAuth = await api.login(
        identifier: '220101002',
        password: 'mahasiswa123',
        deviceId: 'hp_siti',
        deviceName: 'iPhone 15',
      );
      final challenge = await api.requestSessionChallenge(
        accessToken: studentAuth.accessToken,
        deviceId: 'hp_siti',
        sessionId: openedSession.id,
      );

      final req = AttendSessionRequest(
        sessionId: openedSession.id,
        challengeToken: challenge.challengeToken,
        deviceId: 'hp_siti',
        similarityScore: 0.88,
        livenessPassed: true,
        livenessActions: const ['BLINK', 'SMILE'],
        latitude: openedSession.location.latitude,
        longitude: openedSession.location.longitude,
        accuracyMeters: 12.0,
        isMockLocation: false,
      );

      final submission = await api.attendSession(
        accessToken: studentAuth.accessToken,
        deviceId: 'hp_siti',
        request: req,
      );
      expect(submission.record.status, AttendanceStatus.hadir);

      // Replay attack dengan challenge token yang sama harus ditolak.
      await expectLater(
        () => api.attendSession(
          accessToken: studentAuth.accessToken,
          deviceId: 'hp_siti',
          request: req,
        ),
        throwsA(
          isA<ApiException>().having(
            (e) => e.code,
            'code',
            'CHALLENGE_EXPIRED',
          ),
        ),
      );
    });

    test(
      'Server menolak presensi apabila di luar radius kampus atau Fake GPS',
      () async {
        final studentAuth = await api.login(
          identifier: '220101002',
          password: 'mahasiswa123',
          deviceId: 'hp_siti',
          deviceName: 'iPhone 15',
        );
        final challenge = await api.requestSessionChallenge(
          accessToken: studentAuth.accessToken,
          deviceId: 'hp_siti',
          sessionId: 'ses_if401_today',
        );

        await expectLater(
          () => api.attendSession(
            accessToken: studentAuth.accessToken,
            deviceId: 'hp_siti',
            request: AttendSessionRequest(
              sessionId: 'ses_if401_today',
              challengeToken: challenge.challengeToken,
              deviceId: 'hp_siti',
              similarityScore: 0.85,
              livenessPassed: true,
              livenessActions: const ['BLINK', 'SMILE'],
              latitude: -6.980000, // ~770 m di luar kampus
              longitude: 107.630392,
              accuracyMeters: 10.0,
              isMockLocation: false,
            ),
          ),
          throwsA(
            isA<ApiException>().having(
              (e) => e.code,
              'code',
              'OUTSIDE_CAMPUS_RADIUS',
            ),
          ),
        );
      },
    );

    test('Upload surat sakit oleh Mahasiswa -> disetujui Dosen -> kehadiran berubah menjadi SAKIT', () async {
      final studentAuth = await api.login(
        identifier: '220101002',
        password: 'mahasiswa123',
        deviceId: 'hp_siti',
        deviceName: 'iPhone 15',
      );
      final leave = await api.submitLeaveRequest(
        accessToken: studentAuth.accessToken,
        deviceId: 'hp_siti',
        sessionId: 'ses_if401_today',
        leaveType: LeaveType.sakit,
        reason: 'Rawat jalan demam berdarah, terlampir surat dokter.',
        fileName: 'surat_sakit_siti.pdf',
        mimeType: 'application/pdf',
        fileBytes: Uint8List.fromList(<int>[1, 2, 3, 4]),
      );
      expect(leave.status, LeaveReviewStatus.pending);

      final lecturerAuth = await api.login(
        identifier: '0412088901',
        password: 'dosen123',
        deviceId: 'tab_dosen',
        deviceName: 'iPad Pro',
      );
      final reviewed = await api.reviewLeaveRequest(
        accessToken: lecturerAuth.accessToken,
        deviceId: 'tab_dosen',
        leaveId: leave.id,
        decision: LeaveReviewStatus.approved,
        reviewNote: 'Semoga lekas sembuh.',
      );
      expect(reviewed.status, LeaveReviewStatus.approved);

      final roster = await api.getSessionRoster(
        accessToken: lecturerAuth.accessToken,
        deviceId: 'tab_dosen',
        sessionId: 'ses_if401_today',
      );
      final sitiRoster = roster.firstWhere(
        (r) => r.studentId == studentAuth.user.id,
      );
      expect(sitiRoster.status, AttendanceStatus.sakit);
      expect(sitiRoster.method, VerificationMethod.leaveApproved);
    });

    test(
      'Pengajuan daftar ulang wajah tidak membuka kunci sebelum reset admin, dan reset admin membersihkan cache embedding lokal',
      () async {
        final user = await locator.authRepository.login(
          identifier: '220101001',
          password: 'mahasiswa123',
        );
        final token = locator.authRepository.requireToken();
        final deviceId = await locator.authRepository.requireDeviceId();

        final embedding = List<double>.filled(192, 0.25);
        final enrolled = await locator.authRepository.enrollFace(
          centroidEmbedding: embedding,
          sampleCount: 3,
        );
        expect(enrolled.hasFaceProfile, isTrue);
        expect(enrolled.faceIsLocked, isTrue);
        expect(
          await locator.secureStorageService.readFaceEmbedding(user.id),
          isNotNull,
        );

        await api.requestFaceReregister(
          accessToken: token,
          deviceId: deviceId,
          reason: 'Ganti kacamata baru',
        );

        await expectLater(
          () => api.enrollFace(
            accessToken: token,
            deviceId: deviceId,
            embedding: embedding,
            sampleCount: 3,
          ),
          throwsA(
            isA<ApiException>().having((e) => e.code, 'code', 'FACE_LOCKED'),
          ),
        );

        api.adminResetFaceForTesting('220101001');
        final restored = await locator.authRepository.restoreSession();
        expect(restored, isNotNull);
        expect(restored!.hasFaceProfile, isFalse);
        expect(locator.authRepository.cachedFaceEmbedding, isNull);
        expect(
          await locator.secureStorageService.readFaceEmbedding(user.id),
          isNull,
        );
      },
    );
  });
}
