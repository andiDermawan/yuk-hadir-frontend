import 'package:flutter/foundation.dart';

import '../data/repositories/attendance_repository.dart';
import '../domain/models/attendance_record.dart';

/// ViewModel Riwayat & Rekap Persentase Kehadiran Mahasiswa.
class StudentHistoryViewModel extends ChangeNotifier {
  StudentHistoryViewModel({required this._attendanceRepository});

  final AttendanceRepository _attendanceRepository;

  bool _isLoading = false;
  String? _errorMessage;
  List<CourseAttendanceSummary> _summaries = const <CourseAttendanceSummary>[];
  List<AttendanceRecord> _records = const <AttendanceRecord>[];

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  List<CourseAttendanceSummary> get summaries => _summaries;
  List<AttendanceRecord> get records => _records;

  Future<void> load() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await _attendanceRepository.getAttendanceHistory();
      _summaries = result.summaries;
      _records = result.records;
    } catch (e) {
      _errorMessage = 'Gagal memuat riwayat kehadiran: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
