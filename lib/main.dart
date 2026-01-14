import 'package:flutter/material.dart';
import 'slide_screen.dart';
import 'login.dart';
import 'sign_up.dart';
import 'dashboard.dart';
import 'splash_screen.dart';
import 'password_reset.dart';
import 'create_password.dart';
import 'forget_password.dart';
import 'otp_verification.dart';
import 'profile_setup.dart';
import 'resources.dart';
import 'services/local_storage_service.dart';
import 'services/sync_service.dart';
// import 'services/data_manager.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize data management services
  final storageService = await LocalStorageService.getInstance();
  
  // Initialize default data only - NO DataManager initialization
  await storageService.initializeDefaultData();
  
  // Initialize sync service for offline data synchronization
  SyncService.initialize();
  
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'PAAM Digital Hub',
      // Start with Splash Screen
      initialRoute: '/splash',
      routes: {
        '/splash': (context) => SplashScreen(),
        '/slides': (context) => SlideScreen(),
        '/login': (context) => LoginScreen(),
        '/signup': (context) => SignUpScreen(),
        '/home': (context) => DashboardScreen(),
          '/reset-password': (context) => PasswordResetScreen(),
          '/create-password': (context) => CreatePasswordScreen(),
          '/forget-password': (context) => ForgetPasswordScreen(),
    '/otp-verification': (context) => const OtpVerificationScreen(),
        '/profile-setup': (context) => const ProfileSetupScreen(),
        '/resources': (context) => const ResourcesScreen(),
      },
    );
  }
}
