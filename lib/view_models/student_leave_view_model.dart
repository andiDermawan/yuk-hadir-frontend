import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';

import '../app/app_config.dart';
import '../data/models/api_exception.dart';
import '../data/repositories/attendance_repository.dart';
import '../data/repositories/leave_repository.dart';
import '../domain/models/attendance_session.dart';
import '../domain/models/leave_request.dart';

/// File lampiran surat sakit/izin yang sudah divalidasi (maks 5 MB).
class SelectedAttachment {
  const SelectedAttachment({
    required this.fileName,
    required this.mimeType,
    required this.bytes,
  });

  final String fileName;
  final String mimeType;
  final Uint8List bytes;
}

/// ViewModel pengajuan surat sakit/izin mahasiswa & daftar statusnya.
class StudentLeaveViewModel extends ChangeNotifier {
  StudentLeaveViewModel({
    required this._leaveRepository,
    required this._attendanceRepository,
  });

  final LeaveRepository _leaveRepository;
  final AttendanceRepository _attendanceRepository;
  final ImagePicker _imagePicker = ImagePicker();

  bool _isLoading = false;
  bool _isSubmitting = false;
  String? _errorMessage;
  String? _successMessage;
  List<LeaveRequest> _leaves = const <LeaveRequest>[];
  List<TodayClassSchedule> _availableClasses = const <TodayClassSchedule>[];
  String? _selectedSessionId;
  LeaveType _leaveType = LeaveType.sakit;
  SelectedAttachment? _attachment;

  bool get isLoading => _isLoading;
  bool get isSubmitting => _isSubmitting;
  String? get errorMessage => _errorMessage;
  String? get successMessage => _successMessage;
  List<LeaveRequest> get leaves => _leaves;
  List<TodayClassSchedule> get availableClasses => _availableClasses;
  String? get selectedSessionId => _selectedSessionId;
  LeaveType get leaveType => _leaveType;
  SelectedAttachment? get attachment => _attachment;

  Future<void> load() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final classes = await _attendanceRepository.getStudentTodayClasses();
      _availableClasses = classes
          .where((c) => c.session != null)
          .toList(growable: false);
      if (_availableClasses.isNotEmpty &&
          !_availableClasses.any((c) => c.session?.id == _selectedSessionId)) {
        _selectedSessionId = _availableClasses.first.session!.id;
      }
      _leaves = await _leaveRepository.getStudentLeaves();
    } catch (e) {
      _errorMessage = 'Gagal memuat daftar pengajuan surat: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void setSelectedSessionId(String? sessionId) {
    _selectedSessionId = sessionId;
    notifyListeners();
  }

  void setLeaveType(LeaveType type) {
    _leaveType = type;
    notifyListeners();
  }

  Future<void> pickDocumentFile() async {
    _errorMessage = null;
    _successMessage = null;
    try {
      final file = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: const <String>['pdf', 'jpg', 'jpeg', 'png'],
      );
      if (file == null) return;

      final size = await file.length();
      if (size != null && size > AppConfig.maxAttachmentBytes) {
        _errorMessage = 'Ukuran berkas melebihi batas maksimal 5 MB.';
        notifyListeners();
        return;
      }

      final bytes = await file.readAsBytes();
      if (bytes.length > AppConfig.maxAttachmentBytes) {
        _errorMessage = 'Ukuran berkas melebihi batas maksimal 5 MB.';
        notifyListeners();
        return;
      }

      final ext = (file.extension ?? '').toLowerCase();
      final mime = ext == 'pdf' ? 'application/pdf' : 'image/$ext';
      _attachment = SelectedAttachment(
        fileName: file.name,
        mimeType: mime,
        bytes: bytes,
      );
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Gagal memilih berkas surat: $e';
      notifyListeners();
    }
  }

  Future<void> pickPhotoFromCamera() async {
    _errorMessage = null;
    _successMessage = null;
    try {
      final xFile = await _imagePicker.pickImage(
        source: ImageSource.camera,
        imageQuality: 85,
      );
      if (xFile == null) return;

      final bytes = await xFile.readAsBytes();
      if (bytes.length > AppConfig.maxAttachmentBytes) {
        _errorMessage = 'Ukuran foto surat melebihi batas 5 MB.';
        notifyListeners();
        return;
      }

      _attachment = SelectedAttachment(
        fileName: xFile.name,
        mimeType: 'image/jpeg',
        bytes: bytes,
      );
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Gagal mengambil foto surat: $e';
      notifyListeners();
    }
  }

  /// Memasang lampiran contoh khusus mode demo jika pengujian dilakukan tanpa berkas lokal.
  void attachSamplePdfForDemo() {
    _attachment = SelectedAttachment(
      fileName: 'surat_keterangan_dokter.pdf',
      mimeType: 'application/pdf',
      bytes: Uint8List.fromList(List<int>.filled(1024, 37)),
    );
    _errorMessage = null;
    notifyListeners();
  }

  Future<bool> submit(String reason) async {
    final sessionId = _selectedSessionId;
    final file = _attachment;
    if (sessionId == null) {
      _errorMessage = 'Belum ada sesi kuliah aktif untuk pengajuan surat.';
      notifyListeners();
      return false;
    }
    if (reason.trim().length < 5) {
      _errorMessage = 'Tuliskan alasan ketidakhadiran minimal 5 karakter.';
      notifyListeners();
      return false;
    }
    if (file == null) {
      _errorMessage =
          'Lampirkan surat dokter/izin (PDF, JPG, atau PNG) terlebih dahulu.';
      notifyListeners();
      return false;
    }

    _isSubmitting = true;
    _errorMessage = null;
    _successMessage = null;
    notifyListeners();

    try {
      await _leaveRepository.submitLeaveRequest(
        sessionId: sessionId,
        leaveType: _leaveType,
        reason: reason,
        fileName: file.fileName,
        mimeType: file.mimeType,
        fileBytes: file.bytes,
      );
      _attachment = null;
      _successMessage =
          'Surat ${leaveType.displayName} berhasil diunggah dan menunggu persetujuan dosen.';
      _leaves = await _leaveRepository.getStudentLeaves();
      return true;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      return false;
    } catch (e) {
      _errorMessage = 'Gagal mengirim pengajuan: $e';
      return false;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }
}
