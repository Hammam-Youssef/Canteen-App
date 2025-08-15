// lib/main.dart
import 'package:canteen_app_pro/config/config.dart';
import 'package:canteen_app_pro/helpers/lazy_singletons.dart';
import 'package:canteen_app_pro/screens/splash_screen.dart';
import 'package:canteen_app_pro/services/google_sheets_service.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized(); // Ensure Flutter binding is initialized

  // Initialize GoogleSheetsService
  bool sheetsInitialized = await GoogleSheetsService.init();
  await Firebase.initializeApp();

  if (!sheetsInitialized) {
    logger.d("WARNING: Google Sheets service could not be initialized.");
    // Optionally, handle this error, e.g., show an alert to the user.
  } else {
    logger.d("Google Sheets service initialized successfully.");
  }
  LazySingletons.instance.session.setupDefaultSession();

  runApp(const CanteenAppPro());
}

class CanteenAppPro extends StatelessWidget {
  const CanteenAppPro({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Canteen App',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        visualDensity: VisualDensity.adaptivePlatformDensity,
      ),
      // Directly set the LoginScreen as the home page
      home: const SplashScreen(), // Set SplashScreen as the initial home
      debugShowCheckedModeBanner: false,
    );
  }
}