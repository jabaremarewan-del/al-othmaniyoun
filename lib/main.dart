import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'config/app_config.dart';
import 'screens/auth/phone_auth_screen.dart';
import 'screens/auth/profile_setup_screen.dart';
import 'screens/home/home_shell.dart';
import 'services/app_state.dart';
import 'services/notification_service.dart';
import 'theme/ottoman_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Attempt Firebase initialization cleanly. If google-services.json has not yet
  // been added, the app gracefully runs in local preview mode while keeping real
  // native Android Notification Channels & custom tones active.
  bool firebaseReady = false;
  try {
    await Firebase.initializeApp();
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
    firebaseReady = true;
  } catch (e) {
    debugPrint('Firebase not yet configured (Preview Mode active): $e');
  }

  await NotificationService.instance.initialize(firebaseReady: firebaseReady);

  final appState = AppState(firebaseReady: firebaseReady);
  await appState.initialize();

  runApp(AlOthmaniyounRoot(appState: appState));
}

class AlOthmaniyounRoot extends StatelessWidget {
  final AppState appState;

  const AlOthmaniyounRoot({super.key, required this.appState});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        return MaterialApp(
          title: AppConfig.appName,
          debugShowCheckedModeBanner: false,
          theme: OttomanTheme.light(),
          darkTheme: OttomanTheme.dark(),
          themeMode: appState.isDarkMode ? ThemeMode.dark : ThemeMode.light,
          locale: const Locale('ar'),
          supportedLocales: const [Locale('ar'), Locale('en')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          builder: (context, child) {
            return Directionality(
              textDirection: TextDirection.rtl,
              child: child ?? const SizedBox.shrink(),
            );
          },
          home: _buildHome(),
        );
      },
    );
  }

  Widget _buildHome() {
    if (appState.isLoading) {
      return const Scaffold(
        backgroundColor: OttomanColors.emerald,
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.nights_stay_rounded, color: OttomanColors.gold, size: 58),
              SizedBox(height: 14),
              Text(
                AppConfig.appName,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                ),
              ),
              SizedBox(height: 20),
              CircularProgressIndicator(color: OttomanColors.gold),
            ],
          ),
        ),
      );
    }

    if (!appState.isAuthenticated) {
      return PhoneAuthScreen(appState: appState);
    }
    if (appState.needsProfileSetup) {
      return ProfileSetupScreen(appState: appState);
    }
    return HomeShell(appState: appState);
  }
}
