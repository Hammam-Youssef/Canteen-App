// lib/screens/all_users.dart
import 'package:canteen_app_pro/config/config.dart';
import 'package:canteen_app_pro/models/user.dart'; // Make sure this path is correct
import 'package:canteen_app_pro/services/google_sheets_service.dart'; // Make sure this path is correct
import 'package:flutter/material.dart';

class AllUsersScreen extends StatefulWidget {
  const AllUsersScreen({super.key});

  @override
  State<AllUsersScreen> createState() => _AllUsersScreenState();
}

class _AllUsersScreenState extends State<AllUsersScreen> {
  List<User> _users = [];
  bool _isLoading = true;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _fetchUsers();
  }

  Future<void> _fetchUsers() async {
    setState(() {
      _isLoading = true;
    });
    try {
      final fetchedUsers = await GoogleSheetsService.getAllUsers();
      // Sort users: admins first, then by name
      fetchedUsers.sort((a, b) {
        if (a.isAdmin && !b.isAdmin) return -1;
        if (!a.isAdmin && b.isAdmin) return 1;
        return a.name.compareTo(b.name);
      });
      setState(() {
        _users = fetchedUsers;
      });
    } catch (e) {
      logger.d('Error fetching users: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to load users: $e')),
        );
      }
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _onSearchChanged(String query) {
    setState(() {
      _searchQuery = query;
    });
  }

  List<User> get _filteredUsers {
    if (_searchQuery.isEmpty) {
      return _users;
    }
    return _users.where((user) {
      return user.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          user.email.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          user.id.toLowerCase().contains(_searchQuery.toLowerCase());
    }).toList();
  }

  Future<void> _clearUserBill(String userId, String userName) async {
    final bool? confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear User Bill'),
        content: Text(
            'Are you sure you want to clear the bill for $userName? This will set their current bill to 0.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Clear Bill'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      setState(() {
        _isLoading = true;
      });
      try {
        // 1. Fetch the specific user to get their current rewards
        // This is necessary because we need the current rewards value to pass
        // to updateUserBillAndRewards.
        final allUsers = await GoogleSheetsService.getAllUsers();
        User? userToClearBill = allUsers.firstWhere(
          (user) => user.id == userId,
          orElse: () => throw Exception(
              'User with ID $userId not found.'), // Handle case where user is not found
        );

        // 2. Call the correct method: updateUserBillAndRewards
        //    Pass userId, newBill (0.0), and the user's current rewards.
        final success = await GoogleSheetsService.updateUserBillAndRewards(
          userId,
          0.0, // Set new bill to 0.0
          userToClearBill.rewards, // Keep current rewards as they are
        );

        if (success) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Bill for $userName cleared successfully!')),
            );
          }
          _fetchUsers(); // Refresh the list to show the updated bill
        } else {
          if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Failed to clear bill for $userName.')),
          );
          }
        }
      } catch (e) {
        logger.d('Error clearing user bill: $e');
        if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('An error occurred while clearing bill: $e')),
        );
        }
      } finally {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('All Users'),
        backgroundColor: Theme.of(context).primaryColor,
        foregroundColor: Colors.white,
        elevation: 0,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(60.0),
          child: Padding(
            padding: const EdgeInsets.all(8.0),
            child: TextField(
              onChanged: _onSearchChanged,
              decoration: InputDecoration(
                hintText: 'Search users by ID, name, or email...',
                hintStyle: const TextStyle(color: Colors.white70),
                prefixIcon: const Icon(Icons.search, color: Colors.white),
                filled: true,
                fillColor: Colors.white.withValues(alpha: 0.2),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(30.0),
                  borderSide: BorderSide.none,
                ),
                contentPadding:
                    const EdgeInsets.symmetric(vertical: 0, horizontal: 10),
              ),
              style: const TextStyle(color: Colors.white),
            ),
          ),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _filteredUsers.isEmpty && _searchQuery.isEmpty
              ? const Center(child: Text('No users found.'))
              : _filteredUsers.isEmpty && _searchQuery.isNotEmpty
                  ? Center(
                      child: Text('No users matching "$_searchQuery" found.'))
                  : ListView.builder(
                      padding: const EdgeInsets.all(8.0),
                      itemCount: _filteredUsers.length,
                      itemBuilder: (context, index) {
                        final user = _filteredUsers[index];
                        return Card(
                          margin: const EdgeInsets.symmetric(
                              vertical: 8.0, horizontal: 4.0),
                          elevation: 3,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12)),
                          child: Padding(
                            padding: const EdgeInsets.all(16.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Icon(
                                      user.isAdmin
                                          ? Icons.person_add_alt_1
                                          : Icons.person,
                                      color: user.isAdmin
                                          ? Colors.redAccent
                                          : Colors.deepPurple,
                                      size: 28,
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        user.name,
                                        style: TextStyle(
                                          fontSize: 20,
                                          fontWeight: FontWeight.bold,
                                          color: user.isAdmin
                                              ? Colors.redAccent
                                              : Colors.black87,
                                        ),
                                      ),
                                    ),
                                    // Display admin tag if applicable
                                    if (user.isAdmin)
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 8, vertical: 4),
                                        decoration: BoxDecoration(
                                          color:
                                              Colors.redAccent.withValues(alpha: 0.2),
                                          borderRadius:
                                              BorderRadius.circular(5),
                                        ),
                                        child: const Text(
                                          'Admin',
                                          style: TextStyle(
                                              color: Colors.redAccent,
                                              fontSize: 12,
                                              fontWeight: FontWeight.bold),
                                        ),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'ID: ${user.id}',
                                  style: const TextStyle(
                                      fontSize: 14, color: Colors.grey),
                                ),
                                Text(
                                  'Email: ${user.email}',
                                  style: const TextStyle(
                                      fontSize: 14, color: Colors.grey),
                                ),
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    const Icon(Icons.account_balance_wallet,
                                        color: Colors.blueGrey, size: 20),
                                    const SizedBox(width: 5),
                                    Text(
                                      'Current Bill: ${user.currentBill.toStringAsFixed(2)} KD',
                                      style: const TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 5),
                                Row(
                                  children: [
                                    const Icon(Icons.star,
                                        color: Colors.amber, size: 20),
                                    const SizedBox(width: 5),
                                    Text(
                                      'Rewards: ${user.rewards.toStringAsFixed(2)} KD',
                                      style: const TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                // Only show "Clear Bill" button for non-admin users with an outstanding bill
                                if (!user.isAdmin && user.currentBill > 0)
                                  Align(
                                    alignment: Alignment.centerRight,
                                    child: ElevatedButton.icon(
                                      onPressed: () =>
                                          _clearUserBill(user.id, user.name),
                                      icon: const Icon(
                                          Icons.check_circle_outline,
                                          color: Colors.white),
                                      label: const Text('Clear Bill',
                                          style:
                                              TextStyle(color: Colors.white)),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor:
                                            Colors.green, // Button color
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(10),
                                        ),
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 15, vertical: 10),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
    );
  }
}
