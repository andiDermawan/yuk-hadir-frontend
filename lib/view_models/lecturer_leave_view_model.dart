import 'package:flutter/foundation.dart';

import '../data/models/api_exception.dart';
import '../data/repositories/leave_repository.dart';
import '../domain/models/leave_request.dart';

/// ViewModel Dosen untuk meninjau & menyetujui/menolak surat sakit/izin mahasiswa.
class LecturerLeaveViewModel extends ChangeNotifier {
  LecturerLeaveViewModel({required this._leaveRepository});

  final LeaveRepository _leaveRepository;

  bool _isLoading = false;
  bool _isSubmitting = false;
  String? _errorMessage;
  List<LeaveRequest> _leaves = const <LeaveRequest>[];

  bool get isLoading => _isLoading;
  bool get isSubmitting => _isSubmitting;
  String? get errorMessage => _errorMessage;
  List<LeaveRequest> get leaves => _leaves;

  int get pendingCount =>
      _leaves.where((l) => l.status == LeaveReviewStatus.pending).length;

  Future<void> load() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _leaves = await _leaveRepository.getLecturerLeaves();
    } catch (e) {
      _errorMessage = 'Gagal memuat pengajuan surat: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> reviewLeave({
    required String leaveId,
    required LeaveReviewStatus decision,
    String? note,
  }) async {
    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _leaveRepository.reviewLeaveRequest(
        leaveId: leaveId,
        decision: decision,
        reviewNote: note,
      );
      _leaves = await _leaveRepository.getLecturerLeaves();
      return true;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      return false;
    } catch (e) {
      _errorMessage = 'Gagal memproses persetujuan: $e';
      return false;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }
}
