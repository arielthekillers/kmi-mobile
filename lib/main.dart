import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'screens/home_shell.dart';
import 'screens/login_screen.dart';
import 'screens/splash_screen.dart';
import 'services/api_service.dart';
import 'services/push_notification_service.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarDividerColor: Colors.transparent,
    ),
  );
  final themeController = ThemeController();
  final apiService = ApiService();
  await Future.wait([
    themeController.load(),
    apiService.loadSession(),
    PushNotificationService.instance.init(),
  ]);
  runApp(KmiMobileApp(
    themeController: themeController,
    apiService: apiService,
  ));
}

class KmiMobileApp extends StatefulWidget {
  final ThemeController themeController;
  final ApiService apiService;
  final bool showSplash;

  const KmiMobileApp({
    super.key,
    required this.themeController,
    required this.apiService,
    this.showSplash = true,
  });

  @override
  State<KmiMobileApp> createState() => _KmiMobileAppState();
}

class _KmiMobileAppState extends State<KmiMobileApp> {
  late bool _splashDone = !widget.showSplash;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.themeController,
      builder: (context, _) {
        Widget screen;
        if (!_splashDone) {
          screen = SplashScreen(
            onFinished: () => setState(() => _splashDone = true),
          );
        } else if (widget.apiService.isLoggedIn) {
          screen = HomeShell(
            api: widget.apiService,
            themeController: widget.themeController,
            onLogout: () => setState(() {}),
          );
        } else {
          screen = LoginScreen(
            api: widget.apiService,
            themeController: widget.themeController,
            onLoginSuccess: () => setState(() {}),
          );
        }

        return MaterialApp(
          title: 'Darussalam Mobile',
          debugShowCheckedModeBanner: false,
          scrollBehavior: const MaterialScrollBehavior().copyWith(
            dragDevices: {
              PointerDeviceKind.touch,
              PointerDeviceKind.mouse,
              PointerDeviceKind.stylus,
              PointerDeviceKind.trackpad,
            },
          ),
          themeMode: widget.themeController.themeMode,
          theme: widget.themeController.buildTheme(Brightness.light),
          darkTheme: widget.themeController.buildTheme(Brightness.dark),
          home: AnimatedSwitcher(
            duration: const Duration(milliseconds: 350),
            child: screen,
          ),
        );
      },
    );
  }
}
