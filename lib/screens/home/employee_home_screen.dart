// lib/screens/employee_home_screen.dart
import 'package:canteen_app_pro/helpers/preferences_manager.dart';
import 'package:canteen_app_pro/models/user.dart'; // Import the User model
import 'package:canteen_app_pro/screens/employee_items_list_screen.dart';
import 'package:canteen_app_pro/screens/employee_redeem_screen.dart';
import 'package:canteen_app_pro/screens/login/login_screen.dart'; // Import LoginScreen for logout
import 'package:canteen_app_pro/screens/monthly_bill_screen.dart'; // Import MonthlyBillScreen
import 'package:canteen_app_pro/services/google_sheets_service.dart';
import 'package:canteen_app_pro/widgets/custom_app_bar.dart'; // Import custom app bar
import 'package:canteen_app_pro/widgets/rewards_card.dart'; // Import rewards card
import 'package:flutter/material.dart';
import 'package:canteen_app_pro/config/config.dart';

class EmployeeHomeScreen extends StatefulWidget {
  final String userId;
  final String userName;

  const EmployeeHomeScreen({
    Key? key,
    required this.userId,
    required this.userName,
  }) : super(key: key);

  @override
  State<EmployeeHomeScreen> createState() => _EmployeeHomeScreenState();
}

class _EmployeeHomeScreenState extends State<EmployeeHomeScreen> {
  int _selectedIndex = 0;
  User? _currentUser;
  bool _isLoading = true;
  String _errorMessage = '';

  @override
  void initState() {
    super.initState();
    _fetchUserData();
  }

  Future<void> _fetchUserData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = '';
    });
    try {
      final user = await GoogleSheetsService.getUserById(widget.userId);
      if (user != null) {
        setState(() {
          _currentUser = user;
        });
      } else {
        _errorMessage = 'User data not found.';
      }
    } catch (e) {
      _errorMessage = 'Failed to load user data: $e';
      logger.d('Error fetching user data: $e');
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  void _logout() {
    PreferencesManager.clearSharedPreferences();
    // Navigate back to the login screen and remove all other routes
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (context) => const LoginScreen()),
      (Route<dynamic> route) => false,
    );
  }

  // Define screens that can be displayed by BottomNavigationBar
  List<Widget> _getScreens(BuildContext context) {
    return [
      // Home Screen Content (0)
      RefreshIndicator(
        onRefresh: _fetchUserData,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Display welcome message via CustomAppBar
              // const SizedBox(height: 20), // Adjust spacing if needed after CustomAppBar

              _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _errorMessage.isNotEmpty
                      ? Center(
                          child: Text(_errorMessage,
                              style: const TextStyle(color: Colors.red)))
                      : Column(
                          children: [
                            RewardsCard(
                              title: 'Current Bill',
                              value:
                                  'KD ${_currentUser!.currentBill.toStringAsFixed(3)}',
                              iconData: Icons.money,
                              iconColor: Colors.deepOrange,
                              iconBackgroundColor:
                                  Colors.deepOrange.withValues(alpha: 0.1),
                            ),
                            const SizedBox(height: 16),
                            RewardsCard(
                              title: 'Rewards',
                              value:
                                  '${_currentUser!.rewards.toStringAsFixed(3)} Points',
                              iconData: Icons.star,
                              iconColor: Colors.amber,
                              iconBackgroundColor:
                                  Colors.amber.withValues(alpha: 0.1),
                            ),
                            const SizedBox(height: 24),
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton.icon(
                                onPressed: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) => MonthlyBillScreen(
                                        userId: widget.userId,
                                        userName: widget.userName,
                                      ),
                                    ),
                                  );
                                },
                                icon: const Icon(Icons.history,
                                    color: Colors.white),
                                label: const Text('View Monthly Bill',
                                    style: TextStyle(color: Colors.white)),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.blueAccent,
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 15),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
            ],
          ),
        ),
      ),
      // Items List Screen (1)
      EmployeeItemsListScreen(
        userId: widget.userId,
        userName: widget.userName,
        onUpdate: _fetchUserData, // Callback to refresh data on home screen
      ),
      // Redeem Screen (2)
      EmployeeRedeemScreen(
        userId: widget.userId,
        userName: widget.userName,
        onUpdate: _fetchUserData, // Callback to refresh data on home screen
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: CustomAppBar(
        userName:
            widget.userName, // Use widget.userName passed from LoginScreen
        backgroundColor: Colors.blueAccent, // Employee specific color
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
          _getScreens(context).elementAt(_selectedIndex),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        items: const <BottomNavigationBarItem>[
          BottomNavigationBarItem(
            icon: Icon(Icons.home),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.shopping_cart),
            label: 'Items',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.card_giftcard),
            label: 'Redeem',
          ),
        ],
        currentIndex: _selectedIndex,
        selectedItemColor: Colors.blueAccent,
        onTap: _onItemTapped,
      ),
    );
  }
}
