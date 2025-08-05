// lib/main.dart
import 'package:canteen_app_pro/screens/login_screen.dart';
import 'package:canteen_app_pro/screens/splash_screen.dart';
import 'package:canteen_app_pro/services/google_sheets_service.dart';
import 'package:flutter/material.dart';


void main() async {
  WidgetsFlutterBinding.ensureInitialized(); // Ensure Flutter binding is initialized

  // Initialize GoogleSheetsService
  bool sheetsInitialized = await GoogleSheetsService.init();

  if (!sheetsInitialized) {
    print("WARNING: Google Sheets service could not be initialized.");
    // Optionally, handle this error, e.g., show an alert to the user.
  } else {
    print("Google Sheets service initialized successfully.");
  }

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