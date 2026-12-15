import 'package:flutter/material.dart';
import 'nav.dart';
import 'screens/attendance.dart';
import 'screens/history.dart';
import 'screens/leave.dart';
import 'screens/lecturer.dart';
import 'screens/onboarding.dart';
import 'screens/student.dart';
import 'theme.dart';

void main() => runApp(const YukHadirApp());

final Map<String, WidgetBuilder> screens = {
  ...onboardingScreens,
  ...studentScreens,
  ...attendanceScreens,
  ...historyScreens,
  ...leaveScreens,
  ...lecturerScreens,
};

class YukHadirApp extends StatelessWidget {
  const YukHadirApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'YUKHADIR!',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      navigatorObservers: [StackObserver()],
      initialRoute: '/Main',
      onGenerateInitialRoutes: (name) => [_route(RouteSettings(name: name))],
      onGenerateRoute: _route,
    );
  }

  Route<dynamic> _route(RouteSettings settings) => MaterialPageRoute(
        settings: settings,
        builder: screens[settings.name!.substring(1)]!,
      );
}
