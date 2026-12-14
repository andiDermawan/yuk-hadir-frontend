import 'package:flutter/material.dart';
import 'theme/app_theme.dart';
import 'screens/splash_screen.dart';
import 'screens/onboarding_screen.dart';
import 'screens/login_screen.dart';
import 'screens/permission_screen.dart';
import 'screens/face_guide_screen.dart';
import 'screens/face_scan_screen.dart';
import 'screens/face_registered_screen.dart';
import 'screens/main_nav_screen.dart';
import 'screens/notification_screen.dart';
import 'screens/course_detail_screen.dart';
import 'screens/attendance_check_screen.dart';
import 'screens/attendance_out_of_radius_screen.dart';
import 'screens/face_verify_screen.dart';
import 'screens/face_verify_failed_screen.dart';
import 'screens/attendance_success_screen.dart';
import 'screens/history_detail_screen.dart';
import 'screens/settings_screen.dart';

void main() {
  runApp(const YukHadirApp());
}

class YukHadirApp extends StatelessWidget {
  const YukHadirApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'YUKHADIR!',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      initialRoute: '/splash',
      routes: {
        '/splash': (context) => const SplashScreen(),
        '/onboarding': (context) => const OnboardingScreen(),
        '/login': (context) => const LoginScreen(),
        '/permission': (context) => const PermissionScreen(),
        '/face-guide': (context) => const FaceGuideScreen(),
        '/face-scan': (context) => const FaceScanScreen(),
        '/face-registered': (context) => const FaceRegisteredScreen(),
        '/main': (context) => const MainNavScreen(),
        '/notifications': (context) => const NotificationScreen(),
        '/course-detail': (context) => const CourseDetailScreen(),
        '/attendance-check': (context) => const AttendanceCheckScreen(),
        '/attendance-out-of-radius': (context) =>
            const AttendanceOutOfRadiusScreen(),
        '/face-verify': (context) => const FaceVerifyScreen(),
        '/face-verify-failed': (context) => const FaceVerifyFailedScreen(),
        '/attendance-success': (context) => const AttendanceSuccessScreen(),
        '/history-detail': (context) => const HistoryDetailScreen(),
        '/settings': (context) => const SettingsScreen(),
      },
    );
  }
}
