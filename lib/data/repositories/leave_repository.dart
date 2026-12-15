import 'dart:typed_data';

import '../../domain/models/leave_request.dart';
import '../services/api_service.dart';
import 'auth_repository.dart';

/// Repository pengajuan dan peninjauan surat sakit/izin mahasiswa.
class LeaveRepository {
  LeaveRepository({required this._apiService, required this._authRepository});

  final ApiService _apiService;
  final AuthRepository _authRepository;

  Future<LeaveRequest> submitLeaveRequest({
    required String sessionId,
    required LeaveType leaveType,
    required String reason,
    required String fileName,
    required String mimeType,
    required Uint8List fileBytes,
  }) async {
    return _apiService.submitLeaveRequest(
      accessToken: _authRepository.requireToken(),
      deviceId: await _authRepository.requireDeviceId(),
      sessionId: sessionId,
      leaveType: leaveType,
      reason: reason,
      fileName: fileName,
      mimeType: mimeType,
      fileBytes: fileBytes,
    );
  }

  Future<List<LeaveRequest>> getStudentLeaves() async {
    return _apiService.getStudentLeaves(
      accessToken: _authRepository.requireToken(),
      deviceId: await _authRepository.requireDeviceId(),
    );
  }

  Future<List<LeaveRequest>> getLecturerLeaves({
    LeaveReviewStatus? filterStatus,
  }) async {
    return _apiService.getLecturerLeaves(
      accessToken: _authRepository.requireToken(),
      deviceId: await _authRepository.requireDeviceId(),
      filterStatus: filterStatus,
    );
  }

  Future<LeaveRequest> reviewLeaveRequest({
    required String leaveId,
    required LeaveReviewStatus decision,
    String? reviewNote,
  }) async {
    return _apiService.reviewLeaveRequest(
      accessToken: _authRepository.requireToken(),
      deviceId: await _authRepository.requireDeviceId(),
      leaveId: leaveId,
      decision: decision,
      reviewNote: reviewNote,
    );
  }
}
