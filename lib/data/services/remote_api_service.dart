import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../app/app_config.dart';
import '../../domain/models/attendance_record.dart';
import '../../domain/models/attendance_session.dart';
import '../../domain/models/leave_request.dart';
import '../../domain/models/user.dart';
import '../models/api_exception.dart';
import '../models/api_models.dart';
import 'api_service.dart';
import 'server_time_service.dart';

/// Implementasi produksi REST API menggunakan [Dio] sesuai kontrak API Hadira.
class RemoteApiService implements ApiService {
  RemoteApiService({
    required this._serverTimeService,
    Dio? dio,
    String baseUrl = AppConfig.apiBaseUrl,
  }) : _dio =
           dio ??
           Dio(
             BaseOptions(
               baseUrl: baseUrl,
               connectTimeout: const Duration(seconds: 12),
               receiveTimeout: const Duration(seconds: 20),
               contentType: Headers.jsonContentType,
               headers: const <String, dynamic>{
                 'Accept': 'application/json',
               },
             ),
           );

  final Dio _dio;
  final ServerTimeService _serverTimeService;

  Options _authOptions(String accessToken, String deviceId) {
    return Options(
      headers: <String, dynamic>{
        'Authorization': 'Bearer $accessToken',
        'X-Device-Id': deviceId,
      },
    );
  }

  DateTime _syncServerTime(Map<String, dynamic> data) {
    final rawTime = data['server_time'] as String?;
    if (rawTime != null) {
      final parsed = DateTime.parse(rawTime);
      _serverTimeService.syncFromServerTime(parsed);
      return parsed;
    }
    return _serverTimeService.nowUtc;
  }

  ApiException _mapDioError(DioException error) {
    final statusCode = error.response?.statusCode ?? 500;
    final body = error.response?.data;
    if (body is Map<String, dynamic>) {
      return ApiException(
        statusCode: statusCode,
        code: body['code'] as String? ?? 'API_ERROR',
        message: body['message'] as String? ?? 'Terjadi kesalahan pada server.',
      );
    }
    return ApiException(
      statusCode: statusCode,
      code: 'NETWORK_ERROR',
      message: error.message ?? 'Gagal terhubung ke server Hadira.',
    );
  }

  @override
  Future<AuthResult> login({
    required String identifier,
    required String password,
    required String deviceId,
    required String deviceName,
  }) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/auth/login',
        data: <String, dynamic>{
          'identifier': identifier,
          'password': password,
          'device_id': deviceId,
          'device_name': deviceName,
        },
      );
      final data = response.data!;
      final serverTime = _syncServerTime(data);
      final faceRaw = data['face_embedding'] as List<dynamic>?;
      final locationsRaw = data['campus_locations'] as List<dynamic>? ?? [];
      return AuthResult(
        accessToken: data['access_token'] as String,
        user: ApiJsonMapper.userFromJson(data['user'] as Map<String, dynamic>),
        faceEmbedding: faceRaw
            ?.map((e) => (e as num).toDouble())
            .toList(growable: false),
        campusLocations: locationsRaw
            .map(
              (e) => ApiJsonMapper.locationFromJson(e as Map<String, dynamic>),
            )
            .toList(growable: false),
        serverTime: serverTime,
      );
    } on DioException catch (e) {
      throw _mapDioError(e);
    }
  }

  @override
  Future<UserProfileBundle> getMyProfile({
    required String accessToken,
    required String deviceId,
  }) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/me',
        options: _authOptions(accessToken, deviceId),
      );
      final data = response.data!;
      final serverTime = _syncServerTime(data);
      final faceRaw = data['face_embedding'] as List<dynamic>?;
      final locationsRaw = data['campus_locations'] as List<dynamic>? ?? [];
      return UserProfileBundle(
        user: ApiJsonMapper.userFromJson(data['user'] as Map<String, dynamic>),
        faceEmbedding: faceRaw
            ?.map((e) => (e as num).toDouble())
            .toList(growable: false),
        campusLocations: locationsRaw
            .map(
              (e) => ApiJsonMapper.locationFromJson(e as Map<String, dynamic>),
            )
            .toList(growable: false),
        serverTime: serverTime,
      );
    } on DioException catch (e) {
      throw _mapDioError(e);
    }
  }

  @override
  Future<void> logout({
    required String accessToken,
    required String deviceId,
  }) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/auth/logout',
        options: _authOptions(accessToken, deviceId),
      );
      final data = response.data;
      if (data != null) {
        _syncServerTime(data);
      }
    } on DioException catch (e) {
      throw _mapDioError(e);
    }
  }

  @override
  Future<User> enrollFace({
    required String accessToken,
    required String deviceId,
    required List<double> embedding,
    required int sampleCount,
  }) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/face/enroll',
        options: _authOptions(accessToken, deviceId),
        data: <String, dynamic>{
          'model_version': AppConfig.modelVersion,
          'sample_count': sampleCount,
          'embedding': embedding,
        },
      );
      final data = response.data!;
      _syncServerTime(data);
      return ApiJsonMapper.userFromJson(data['user'] as Map<String, dynamic>);
    } on DioException catch (e) {
      throw _mapDioError(e);
    }
  }

  @override
  Future<List<TodayClassSchedule>> getStudentTodayClasses({
    required String accessToken,
    required String deviceId,
  }) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/classes/today',
        options: _authOptions(accessToken, deviceId),
      );
      final data = response.data!;
      _syncServerTime(data);
      final list = data['classes'] as List<dynamic>? ?? [];
      return list
          .map(
            (e) => ApiJsonMapper.todayClassFromJson(e as Map<String, dynamic>),
          )
          .toList(growable: false);
    } on DioException catch (e) {
      throw _mapDioError(e);
    }
  }

  @override
  Future<SessionChallenge> requestSessionChallenge({
    required String accessToken,
    required String deviceId,
    required String sessionId,
  }) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/sessions/$sessionId/challenge',
        options: _authOptions(accessToken, deviceId),
        data: <String, dynamic>{'device_id': deviceId},
      );
      final data = response.data!;
      _syncServerTime(data);
      return SessionChallenge(
        challengeToken: data['challenge_token'] as String,
        sessionId: sessionId,
        expiresAt: DateTime.parse(data['expires_at'] as String),
      );
    } on DioException catch (e) {
      throw _mapDioError(e);
    }
  }

  @override
  Future<AttendanceSubmissionResult> attendSession({
    required String accessToken,
    required String deviceId,
    required AttendSessionRequest request,
  }) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/sessions/${request.sessionId}/attend',
        options: _authOptions(accessToken, deviceId),
        data: request.toJson(),
      );
      final data = response.data!;
      final serverTime = _syncServerTime(data);
      return AttendanceSubmissionResult(
        record: ApiJsonMapper.recordFromJson(
          data['record'] as Map<String, dynamic>,
        ),
        serverTime: serverTime,
      );
    } on DioException catch (e) {
      throw _mapDioError(e);
    }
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
    try {
      final formData = FormData.fromMap(<String, dynamic>{
        'session_id': sessionId,
        'leave_type': leaveType.apiValue,
        'reason': reason,
        'attachment': MultipartFile.fromBytes(
          fileBytes,
          filename: fileName,
          contentType: DioMediaType.parse(mimeType),
        ),
      });
      final response = await _dio.post<Map<String, dynamic>>(
        '/leaves',
        options: Options(
          headers: <String, dynamic>{
            'Authorization': 'Bearer $accessToken',
            'X-Device-Id': deviceId,
          },
          contentType: Headers.multipartFormDataContentType,
        ),
        data: formData,
      );
      final data = response.data!;
      _syncServerTime(data);
      return ApiJsonMapper.leaveFromJson(
        data['leave_request'] as Map<String, dynamic>,
      );
    } on DioException catch (e) {
      throw _mapDioError(e);
    }
  }

  @override
  Future<List<LeaveRequest>> getStudentLeaves({
    required String accessToken,
    required String deviceId,
  }) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/leaves',
        options: _authOptions(accessToken, deviceId),
      );
      final data = response.data!;
      _syncServerTime(data);
      final list = data['leaves'] as List<dynamic>? ?? [];
      return list
          .map((e) => ApiJsonMapper.leaveFromJson(e as Map<String, dynamic>))
          .toList(growable: false);
    } on DioException catch (e) {
      throw _mapDioError(e);
    }
  }

  @override
  Future<
    ({List<CourseAttendanceSummary> summaries, List<AttendanceRecord> records})
  >
  getAttendanceHistory({
    required String accessToken,
    required String deviceId,
  }) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/attendance/history',
        options: _authOptions(accessToken, deviceId),
      );
      final data = response.data!;
      _syncServerTime(data);
      final summariesRaw = data['summaries'] as List<dynamic>? ?? [];
      final recordsRaw = data['records'] as List<dynamic>? ?? [];
      final summaries = summariesRaw
          .map((raw) {
            final m = raw as Map<String, dynamic>;
            return CourseAttendanceSummary(
              courseCode: m['course_code'] as String,
              courseName: m['course_name'] as String,
              totalMeetings: m['total_meetings'] as int,
              hadirCount: m['hadir_count'] as int,
              terlambatCount: m['terlambat_count'] as int,
              sakitCount: m['sakit_count'] as int,
              izinCount: m['izin_count'] as int,
              alpaCount: m['alpa_count'] as int,
            );
          })
          .toList(growable: false);

      final records = recordsRaw
          .map((e) => ApiJsonMapper.recordFromJson(e as Map<String, dynamic>))
          .toList(growable: false);
      return (summaries: summaries, records: records);
    } on DioException catch (e) {
      throw _mapDioError(e);
    }
  }

  @override
  Future<List<TodayClassSchedule>> getLecturerTodayClasses({
    required String accessToken,
    required String deviceId,
  }) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/lecturer/classes/today',
        options: _authOptions(accessToken, deviceId),
      );
      final data = response.data!;
      _syncServerTime(data);
      final list = data['classes'] as List<dynamic>? ?? [];
      return list
          .map(
            (e) => ApiJsonMapper.todayClassFromJson(e as Map<String, dynamic>),
          )
          .toList(growable: false);
    } on DioException catch (e) {
      throw _mapDioError(e);
    }
  }

  @override
  Future<AttendanceSession> openSession({
    required String accessToken,
    required String deviceId,
    required OpenSessionRequest request,
  }) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/lecturer/sessions/open',
        options: _authOptions(accessToken, deviceId),
        data: request.toJson(),
      );
      final data = response.data!;
      _syncServerTime(data);
      return ApiJsonMapper.sessionFromJson(
        data['session'] as Map<String, dynamic>,
      );
    } on DioException catch (e) {
      throw _mapDioError(e);
    }
  }

  @override
  Future<AttendanceSession> closeSession({
    required String accessToken,
    required String deviceId,
    required String sessionId,
  }) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/lecturer/sessions/$sessionId/close',
        options: _authOptions(accessToken, deviceId),
      );
      final data = response.data!;
      _syncServerTime(data);
      return ApiJsonMapper.sessionFromJson(
        data['session'] as Map<String, dynamic>,
      );
    } on DioException catch (e) {
      throw _mapDioError(e);
    }
  }

  @override
  Future<List<SessionStudentRosterItem>> getSessionRoster({
    required String accessToken,
    required String deviceId,
    required String sessionId,
  }) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/lecturer/sessions/$sessionId/records',
        options: _authOptions(accessToken, deviceId),
      );
      final data = response.data!;
      _syncServerTime(data);
      final list = data['roster'] as List<dynamic>? ?? [];
      return list
          .map(
            (e) => ApiJsonMapper.rosterItemFromJson(e as Map<String, dynamic>),
          )
          .toList(growable: false);
    } on DioException catch (e) {
      throw _mapDioError(e);
    }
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
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/lecturer/sessions/$sessionId/manual-attend',
        options: _authOptions(accessToken, deviceId),
        data: <String, dynamic>{
          'student_id': studentId,
          'status': status.apiValue,
          'note': note,
        },
      );
      final data = response.data!;
      _syncServerTime(data);
      return ApiJsonMapper.rosterItemFromJson(
        data['item'] as Map<String, dynamic>,
      );
    } on DioException catch (e) {
      throw _mapDioError(e);
    }
  }

  @override
  Future<List<LeaveRequest>> getLecturerLeaves({
    required String accessToken,
    required String deviceId,
    LeaveReviewStatus? filterStatus,
  }) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/lecturer/leaves',
        queryParameters: filterStatus != null
            ? <String, dynamic>{'status': filterStatus.apiValue}
            : null,
        options: _authOptions(accessToken, deviceId),
      );
      final data = response.data!;
      _syncServerTime(data);
      final list = data['leaves'] as List<dynamic>? ?? [];
      return list
          .map((e) => ApiJsonMapper.leaveFromJson(e as Map<String, dynamic>))
          .toList(growable: false);
    } on DioException catch (e) {
      throw _mapDioError(e);
    }
  }

  @override
  Future<LeaveRequest> reviewLeaveRequest({
    required String accessToken,
    required String deviceId,
    required String leaveId,
    required LeaveReviewStatus decision,
    String? reviewNote,
  }) async {
    try {
      final response = await _dio.patch<Map<String, dynamic>>(
        '/lecturer/leaves/$leaveId/review',
        options: _authOptions(accessToken, deviceId),
        data: <String, dynamic>{
          'decision': decision.apiValue,
          'review_note': reviewNote,
        },
      );
      final data = response.data!;
      _syncServerTime(data);
      return ApiJsonMapper.leaveFromJson(
        data['leave_request'] as Map<String, dynamic>,
      );
    } on DioException catch (e) {
      throw _mapDioError(e);
    }
  }
}
