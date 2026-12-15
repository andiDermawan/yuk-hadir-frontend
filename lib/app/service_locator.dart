import '../data/repositories/attendance_repository.dart';
import '../data/repositories/auth_repository.dart';
import '../data/repositories/leave_repository.dart';
import '../data/services/api_service.dart';
import '../data/services/device_security_service.dart';
import '../data/services/face_detector_service.dart';
import '../data/services/face_recognizer_service.dart';
import '../data/services/location_service.dart';
import '../data/services/remote_api_service.dart';
import '../data/services/secure_storage_service.dart';
import '../data/services/server_time_service.dart';

/// Container Dependency Injection sederhana untuk menyatukan Service & Repository.
class ServiceLocator {
  ServiceLocator({
    required this.serverTimeService,
    required this.secureStorageService,
    required this.deviceSecurityService,
    required this.locationService,
    required this.faceRecognizerService,
    required this.apiService,
    required this.authRepository,
    required this.attendanceRepository,
    required this.leaveRepository,
  });

  final ServerTimeService serverTimeService;
  final SecureStorageService secureStorageService;
  final DeviceSecurityService deviceSecurityService;
  final LocationService locationService;
  final FaceRecognizerService faceRecognizerService;
  final ApiService apiService;
  final AuthRepository authRepository;
  final AttendanceRepository attendanceRepository;
  final LeaveRepository leaveRepository;

  /// Membuat instance [ServiceLocator] aplikasi (dengan opsi injeksi dependency untuk testing).
  factory ServiceLocator.create({
    bool forTesting = false,
    ApiService? apiService,
    LocationService? locationService,
  }) {
    final serverTime = ServerTimeService();
    final secureStorage = forTesting
        ? InMemorySecureStorageService()
        : FlutterSecureStorageService();
    final deviceSecurity = DeviceSecurityService(
      secureStorage: secureStorage,
      skipPlatformChecks: forTesting,
    );
    final resolvedLocationService = locationService ?? LocationService();
    final faceRecognizer = FaceRecognizerService(skipAssetLoad: forTesting);
    final ApiService resolvedApiService =
        apiService ?? RemoteApiService(serverTimeService: serverTime);

    final authRepo = AuthRepository(
      apiService: resolvedApiService,
      secureStorage: secureStorage,
      deviceSecurityService: deviceSecurity,
    );
    final attendanceRepo = AttendanceRepository(
      apiService: resolvedApiService,
      authRepository: authRepo,
    );
    final leaveRepo = LeaveRepository(
      apiService: resolvedApiService,
      authRepository: authRepo,
    );

    return ServiceLocator(
      serverTimeService: serverTime,
      secureStorageService: secureStorage,
      deviceSecurityService: deviceSecurity,
      locationService: resolvedLocationService,
      faceRecognizerService: faceRecognizer,
      apiService: resolvedApiService,
      authRepository: authRepo,
      attendanceRepository: attendanceRepo,
      leaveRepository: leaveRepo,
    );
  }

  /// Membuat [FaceDetectorService] baru per layar kamera agar lifecycle detector terisolasi rapi.
  FaceDetectorService createFaceDetectorService() => FaceDetectorService();
}
