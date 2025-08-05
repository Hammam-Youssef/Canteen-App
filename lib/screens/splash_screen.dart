// lib/screens/splash_screen.dart
import 'package:canteen_app_pro/helpers/preferences_manager.dart';
import 'package:canteen_app_pro/screens/home/admin_home_screen.dart';
import 'package:canteen_app_pro/screens/home/employee_home_screen.dart';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'package:canteen_app_pro/screens/login/login_screen.dart'; // Or your initial screen
import 'package:canteen_app_pro/config/config.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({Key? key}) : super(key: key);

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  late VideoPlayerController _controller;
  bool _isInitialized = false;
  bool _hasNavigated = false; // Flag to prevent multiple navigations

  @override
  void initState() {
    super.initState();
    _controller = VideoPlayerController.asset('assets/video/splash_screen.mp4');

    _controller.initialize().then((_) {
      if (mounted) {
        // Ensure the widget is still in the tree
        setState(() {
          _isInitialized = true;
        });
        _controller.play();
        _controller.setLooping(false); // Ensure it plays only once
      }
    }).catchError((error) {
      // Handle video initialization errors, e.g., video not found, corrupted
      logger.d('Error initializing video: $error');
      // Optionally, navigate immediately or show a static splash screen
      if (mounted) {
        _navigateToNextScreen();
      }
    });

    _controller.addListener(() {
      // Check if the video has finished playing and if we haven't navigated yet
      if (_controller.value.position >= _controller.value.duration &&
          !_hasNavigated) {
        _navigateToNextScreen();
      }
    });
  }

  void _navigateToNextScreen() {
    // Only navigate if the widget is still mounted and we haven't navigated previously
    if (mounted && !_hasNavigated) {
      _hasNavigated = true; // Set the flag immediately to prevent re-navigation
      if (PreferencesManager.isLoggedIn()) {
        // Navigate to the appropriate screen based on user type
        if (PreferencesManager.isAdminUser()) {
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(
                builder: (context) => AdminHomeScreen(
                      userId: PreferencesManager.getLoggedInUserId()!,
                      userName: PreferencesManager.loggedInUserName()!,
                    )),
          );
        } else {
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(
                builder: (context) => EmployeeHomeScreen(
                      userId: PreferencesManager.getLoggedInUserId()!,
                      userName: PreferencesManager.loggedInUserName()!,
                    )),
          );
        }
      } else {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
              builder: (context) =>
                  const LoginScreen()), // Navigate to your login screen
        );
      }
    }
  }

  @override
  void dispose() {
    _controller.removeListener(
        _navigateToNextScreen); // Important: remove listener to prevent leaks
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white, // Or your desired background color
      body: _isInitialized
          ? Stack(
              children: <Widget>[
                // This ensures the video fills the entire screen, maintaining aspect ratio
                // and cropping if necessary, which is ideal for "cover" behavior.
                SizedBox.expand(
                  child: FittedBox(
                    fit: BoxFit.cover,
                    child: SizedBox(
                      // We give a sized box to respect the video's intrinsic aspect ratio
                      // while allowing FittedBox to handle the scaling and positioning.
                      // If the video's aspect ratio is 16:9, and the screen is 9:16,
                      // FittedBox.cover will make the 16:9 video fill the width and crop height.
                      width: _controller.value.aspectRatio > 0
                          ? _controller.value.aspectRatio *
                              _controller.value.size.height
                          : MediaQuery.of(context).size.width,
                      height: _controller.value.size.height > 0
                          ? _controller.value.size.height
                          : MediaQuery.of(context).size.height,
                      child: VideoPlayer(_controller),
                    ),
                  ),
                ),
                // Optional: Add a logo or loading indicator on top
                // Center(
                //   child: Image.asset('assets/your_logo.png', width: 100, height: 100),
                // ),
              ],
            )
          : const Center(
              // Show a simple loading indicator while video initializes
              child: CircularProgressIndicator(),
            ),
    );
  }
}
