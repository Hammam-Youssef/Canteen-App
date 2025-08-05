// lib/screens/admin_home_screen.dart

import 'package:canteen_app_pro/config/config.dart';
import 'package:canteen_app_pro/helpers/preferences_manager.dart';
import 'package:canteen_app_pro/screens/all_users.dart';
import 'package:canteen_app_pro/screens/login/login_screen.dart';
import 'package:canteen_app_pro/services/google_sheets_service.dart';
import 'package:flutter/material.dart';
import 'package:canteen_app_pro/widgets/custom_app_bar.dart'; // Import the custom app bar

class AdminHomeScreen extends StatefulWidget {
  final String userId;
  final String userName;

  const AdminHomeScreen({
    super.key,
    required this.userId,
    required this.userName,
  });

  @override
  State<AdminHomeScreen> createState() => _AdminHomeScreenState();
}

class _AdminHomeScreenState extends State<AdminHomeScreen> {
  double _totalBills = 0.0;
  bool _isLoadingBills = true;

  @override
  void initState() {
    super.initState();
    _fetchTotalBills();
  }

  Future<void> _fetchTotalBills() async {
    setState(() {
      _isLoadingBills = true;
    });
    try {
      final total = await GoogleSheetsService.getTotalBillsForAllUsers();
      setState(() {
        _totalBills = total;
      });
    } catch (e) {
      logger.d('Error fetching total bills: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to load total bills: $e')),
        );
      }
    } finally {
      setState(() {
        _isLoadingBills = false;
      });
    }
  }

  void _navigateToAllUsers() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const AllUsersScreen()),
    );
    _fetchTotalBills();
  }

  void _logout() {
    PreferencesManager.clearSharedPreferences();
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => const LoginScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: CustomAppBar(
        // Using the custom app bar
        userName: widget.userName,
        backgroundColor: Colors.redAccent, // Admin specific color
        actions: [
          IconButton(
            icon: const Icon(Icons.logout, color: Colors.white),
            onPressed: _logout,
            tooltip: 'Logout',
          ),
        ],
      ),
      body: Stack(
        children: [
          Container(
            decoration: const BoxDecoration(
              image: DecorationImage(
                image: AssetImage('assets/icons/Background.png'),
                fit: BoxFit.cover,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // REMOVED: The welcome message Container is now handled by CustomAppBar.
                // const SizedBox(height: 20), // Adjust spacing if needed after CustomAppBar

                // Total Bills Card
                Card(
                  elevation: 4,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15)),
                  child: Padding(
                    padding: const EdgeInsets.all(20.0),
                    child: Row(
                      children: [
                        Image.asset(
                          'assets/icons/Bill.png',
                          height: 50,
                        ),
                        const SizedBox(width: 15),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Total Bills',
                              style:
                                  TextStyle(fontSize: 18, color: Colors.grey),
                            ),
                            _isLoadingBills
                                ? const CircularProgressIndicator()
                                : Text(
                                    '${_totalBills.toStringAsFixed(2)} KD',
                                    style: const TextStyle(
                                      fontSize: 28,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.black87,
                                    ),
                                  ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                // All Users Button
                InkWell(
                  onTap: _navigateToAllUsers,
                  child: Card(
                    elevation: 4,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(15)),
                    child: Padding(
                      padding: const EdgeInsets.all(20.0),
                      child: Row(
                        children: [
                          Image.asset(
                            'assets/icons/users.png',
                            height: 50,
                          ),
                          const SizedBox(width: 15),
                          const Text(
                            'Manage Users',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: Colors.black87,
                            ),
                          ),
                          const Spacer(),
                          const Icon(Icons.arrow_forward_ios,
                              color: Colors.grey),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
