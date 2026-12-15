import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'app/app_state.dart';
import 'app/service_locator.dart';
import 'nav.dart';
import 'screens/attendance.dart';
import 'screens/history.dart';
import 'screens/leave.dart';
import 'screens/lecturer.dart';
import 'screens/onboarding.dart';
import 'screens/student.dart';
import 'theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations(const <DeviceOrientation>[
    DeviceOrientation.portraitUp,
  ]);
  runApp(const YukHadirApp());
}

final Map<String, WidgetBuilder> screens = {
  ...onboardingScreens,
  ...studentScreens,
  ...attendanceScreens,
  ...historyScreens,
  ...leaveScreens,
  ...lecturerScreens,
};

class YukHadirApp extends StatefulWidget {
  const YukHadirApp({super.key, this.locator});

  final ServiceLocator? locator;

  @override
  State<YukHadirApp> createState() => _YukHadirAppState();
}

class _YukHadirAppState extends State<YukHadirApp> {
  late final AppState _appState;

  @override
  void initState() {
    super.initState();
    routeStack.clear();
    _appState = AppState(locator: widget.locator ?? ServiceLocator.create());
    AppState.setInstance(_appState);
  }

  @override
  void dispose() {
    AppState.clearInstanceIf(_appState);
    _appState.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppScope(
      appState: _appState,
      child: MaterialApp(
        navigatorKey: _appState.navigatorKey,
        title: 'YUKHADIR!',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        navigatorObservers: [StackObserver()],
        initialRoute: '/Main',
        onGenerateInitialRoutes: (name) => [_route(RouteSettings(name: name))],
        onGenerateRoute: _route,
      ),
    );
  }

  Route<dynamic> _route(RouteSettings settings) => PageRouteBuilder<dynamic>(
        settings: settings,
        transitionDuration: Duration.zero,
        reverseTransitionDuration: Duration.zero,
        pageBuilder: (context, animation, secondaryAnimation) =>
            screens[settings.name!.substring(1)]!(context),
      );
}
