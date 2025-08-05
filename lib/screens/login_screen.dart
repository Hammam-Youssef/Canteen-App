// lib/screens/login_screen.dart

import 'package:canteen_app_pro/models/user.dart';
import 'package:canteen_app_pro/screens/admin_home_screen.dart';
import 'package:canteen_app_pro/screens/employee_home_screen.dart';
import 'package:canteen_app_pro/services/google_sheets_service.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart'; // Import this
import 'package:canteen_app_pro/config/config.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({Key? key}) : super(key: key);

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  bool _isAdminLogin =
      false; // State for the 'Login as Admin' checkbox (though login logic handles isAdmin from User model)
  bool _isLoading = false; // To show loading indicator
  bool _isPasswordVisible = false; // State for password visibility

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _loginUser() async {
    setState(() {
      _isLoading = true; // Show loading indicator
    });

    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();

    if (email.isEmpty || password.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter email and password')),
      );
      setState(() {
        _isLoading = false;
      });
      return;
    }

    try {
      // Explicitly type loggedInUser as User?
      final User? loggedInUser =
          await GoogleSheetsService.authenticateUser(email, password);

      if (loggedInUser != null) {
        // Authentication successful!

        // Define common arguments once to avoid duplication
        final String userId = loggedInUser.id;
        final String userName = loggedInUser.name;

        // --- START Persistent Login: Save User ID and Login Status ---
        final SharedPreferences prefs = await SharedPreferences.getInstance();
        await prefs.setBool('isLoggedIn', true);
        await prefs.setString('loggedInUserId', userId);
        await prefs.setString(
            'loggedInUserName', userName); // Save the user's name
        await prefs.setBool(
            'isAdminUser', loggedInUser.isAdmin); // Save admin status
        // --- END Persistent Login ---
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
                content: Text(
                  'Login Successful!',
                  style: TextStyle(color: Color(0xFF000000)),
                ),
                backgroundColor: Color(0xFFC8E6C9)),
          );
        }
        // Now, check if the user is an admin and navigate accordingly.
        if (loggedInUser.isAdmin) {
          if (mounted) {
            // Navigate to Admin Home Screen
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (context) => AdminHomeScreen(
                  userId: userId,
                  userName: userName,
                ),
              ),
            );
          }
        } else {
          if (mounted) {
            // Navigate to Employee Home Screen
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (context) => EmployeeHomeScreen(
                  userId: userId,
                  userName: userName,
                ),
              ),
            );
          }
        }
      } else {
        if (mounted) {
          // Authentication failed
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Invalid email or password')),
          );
        }
      }
    } catch (e) {
      logger.d('Login Error: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('An error occurred during login: $e')),
        );
      }
    } finally {
      setState(() {
        _isLoading = false; // Hide loading indicator
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[200], // Or your desired background color
      appBar: AppBar(
        title: const Text(
          'Canteen Login',
          style: TextStyle(color: Color(0xFFFFFFFF)),
        ),
        backgroundColor: const Color(0xFF6A5ACD), // Example AppBar color
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              // Assuming you have an image at assets/icons/Canteen.png
              Container(
                height: 200, // Match the height of your image
                width:
                    200, // You might want to define a width for the container too,
                // or let the image define its width proportionally.
                // If the image is square and height is 200, width 200 makes sense.
                // Adjust as needed for your image's aspect ratio.
                decoration: BoxDecoration(
                  color: Colors
                      .transparent, // Background color of the container, usually transparent if only for shadow
                  borderRadius: BorderRadius.circular(
                      50.0), // Optional: if you want rounded corners on the shadow
                  boxShadow: [
                    BoxShadow(
                      color: Colors.grey
                          .withValues(alpha: 0.4), // Shadow color and opacity
                      spreadRadius: 1, // How much the shadow spreads outwards
                      blurRadius: 100, // How blurry the shadow is
                      offset: const Offset(0, 8), // Offset of the shadow (x, y)
                    ),
                  ],
                ),
                child:
                    Image.asset('assets/icons/canteen.png'), // The image itself
              ),
              const SizedBox(height: 16.0),
              const Text(
                'Canteen App',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF6A5ACD), // Matching the AppBar color
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 48.0),

              TextField(
                controller: _emailController,
                decoration: InputDecoration(
                  labelText: 'Email',
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10)),
                  prefixIcon: const Icon(Icons.email),
                ),
                keyboardType: TextInputType.emailAddress,
              ),
              const SizedBox(height: 16.0),
              TextField(
                controller: _passwordController,
                decoration: InputDecoration(
                  labelText: 'Password',
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10)),
                  prefixIcon: const Icon(Icons.lock),
                  suffixIcon: IconButton(
                    // Updated for show/hide password functionality
                    icon: Icon(
                      _isPasswordVisible
                          ? Icons.visibility
                          : Icons.visibility_off,
                    ),
                    onPressed: () {
                      setState(() {
                        _isPasswordVisible = !_isPasswordVisible;
                      });
                    },
                  ),
                ),
                obscureText:
                    !_isPasswordVisible, // Toggles based on _isPasswordVisible
              ),
              const SizedBox(height: 16.0),

              // The "Login as Admin" checkbox in your original code is still here,
              // but remember the actual admin check is now based on loggedInUser.isAdmin.
              // This checkbox might be redundant or used for a different purpose if not affecting auth logic.
              Row(
                children: [
                  Checkbox(
                    value: _isAdminLogin,
                    onChanged: (bool? value) {
                      setState(() {
                        _isAdminLogin = value ?? false;
                      });
                    },
                  ),
                  const Text('Login as Admin'),
                ],
              ),
              const SizedBox(height: 24.0),

              _isLoading
                  ? const CircularProgressIndicator()
                  : SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        onPressed: _loginUser, // Calls the _loginUser method
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(
                              0xFF6A5ACD), // Button background color
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: const Text(
                          'Login',
                          style: TextStyle(fontSize: 18, color: Colors.white),
                        ),
                      ),
                    ),
              const SizedBox(height: 16.0),
              // Test Google Sheets Connection
              TextButton(
                onPressed: () async {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Checking connection...')),
                  );
                  bool connected = GoogleSheetsService.hasValidCredentials();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(connected
                          ? 'Connection Successful!'
                          : 'Connection Failed!'),
                      backgroundColor: connected ? Colors.green : Colors.red,
                    ),
                  );
                },
                child: const Text(
                  'Test Google Sheets Connection',
                  style: TextStyle(color: Color(0xFF6A5ACD)), // Matching color
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
