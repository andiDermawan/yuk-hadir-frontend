import '../data/repositories/attendance_repository.dart';
import '../data/repositories/auth_repository.dart';
import '../data/repositories/leave_repository.dart';
import '../data/services/api_service.dart';
import '../data/services/device_security_service.dart';
import '../data/services/face_detector_service.dart';
import '../data/services/face_recognizer_service.dart';
import '../data/services/location_service.dart';
import '../data/services/mock_api_service.dart';
import '../data/services/remote_api_service.dart';
import '../data/services/secure_storage_service.dart';
import '../data/services/server_time_service.dart';
import 'app_config.dart';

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

  /// Membuat instance [ServiceLocator] standar aplikasi atau versi in-memory untuk testing.
  factory ServiceLocator.create({bool? useMockApi, bool forTesting = false}) {
    final mockEnabled = useMockApi ?? (forTesting ? true : AppConfig.useMockApi);
    final serverTime = ServerTimeService();
    final secureStorage = forTesting
        ? InMemorySecureStorageService()
        : FlutterSecureStorageService();
    final deviceSecurity = DeviceSecurityService(
      secureStorage: secureStorage,
      skipPlatformChecks: forTesting,
    );
    final locationService = LocationService(allowSimulation: mockEnabled);
    final faceRecognizer = FaceRecognizerService(skipAssetLoad: forTesting);
    final ApiService apiService = mockEnabled
        ? MockApiService(serverTimeService: serverTime)
        : RemoteApiService(serverTimeService: serverTime);

    final authRepo = AuthRepository(
      apiService: apiService,
      secureStorage: secureStorage,
      deviceSecurityService: deviceSecurity,
    );
    final attendanceRepo = AttendanceRepository(
      apiService: apiService,
      authRepository: authRepo,
    );
    final leaveRepo = LeaveRepository(
      apiService: apiService,
      authRepository: authRepo,
    );

    return ServiceLocator(
      serverTimeService: serverTime,
      secureStorageService: secureStorage,
      deviceSecurityService: deviceSecurity,
      locationService: locationService,
      faceRecognizerService: faceRecognizer,
      apiService: apiService,
      authRepository: authRepo,
      attendanceRepository: attendanceRepo,
      leaveRepository: leaveRepo,
    );
  }

  /// Membuat [FaceDetectorService] baru per layar kamera agar lifecycle detector terisolasi rapi.
  FaceDetectorService createFaceDetectorService() => FaceDetectorService();
}
