// lib/screens/employee_redeem_screen.dart
import 'package:canteen_app_pro/models/user.dart';
import 'package:canteen_app_pro/services/google_sheets_service.dart';
import 'package:flutter/material.dart';
import 'package:canteen_app_pro/config/config.dart';

// Define a type for the callback function for clarity
typedef VoidCallback = void Function();

class EmployeeRedeemScreen extends StatefulWidget {
  final String userId;
  final VoidCallback
      onUpdate; // Callback to notify EmployeeHomeScreen of data changes

  const EmployeeRedeemScreen({
    Key? key,
    required this.userId,
    required this.onUpdate,
    required String userName,
  }) : super(key: key);

  @override
  State<EmployeeRedeemScreen> createState() => _EmployeeRedeemScreenState();
}

class _EmployeeRedeemScreenState extends State<EmployeeRedeemScreen> {
  User? _currentUser;
  bool _isLoading = true;
  double _redeemAmount = 0.0;
  final TextEditingController _redeemController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _fetchUserData();
  }

  Future<void> _fetchUserData() async {
    setState(() {
      _isLoading = true;
    });
    try {
      _currentUser = await GoogleSheetsService.getUserById(widget.userId);
    } catch (e) {
      logger.d('Error fetching user data for redeem: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Failed to load user data for redemption.')),
        );
      }
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _onRedeemAmountChanged(String value) {
    setState(() {
      _redeemAmount = double.tryParse(value) ?? 0.0;
    });
  }

  Future<void> _confirmRedemption() async {
    if (_currentUser == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('User data not available. Cannot redeem.')),
      );
      return;
    }

    if (_redeemAmount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a valid amount to redeem.')),
      );
      return;
    }

    if (_redeemAmount > _currentUser!.rewards) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Redemption amount exceeds available rewards.')),
      );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Confirm Redemption'),
          content: Text(
              'Redeem ${_redeemAmount.toStringAsFixed(3)} KD from your rewards?'),
          actions: <Widget>[
            TextButton(
              child: const Text('Cancel'),
              onPressed: () {
                Navigator.of(context).pop(false);
              },
            ),
            ElevatedButton(
              child: const Text('Confirm'),
              onPressed: () {
                Navigator.of(context).pop(true);
              },
            ),
          ],
        );
      },
    );

    if (confirmed == true) {
      setState(() {
        _isLoading = true;
      });
      try {
        double newRewards = _currentUser!.rewards - _redeemAmount;
        // Assuming current bill needs to be reduced by the redeemed amount.
        // It's crucial to confirm if redemption affects the *current bill* or is a separate transaction.
        // For now, I'm assuming it reduces the bill, capping at 0.
        double newBill = _currentUser!.currentBill - _redeemAmount;
        if (newBill < 0) {
          newBill =
              0; // Ensure bill doesn't go negative if redeeming more than bill
        }

        // Update user's rewards and bill in Google Sheets
        bool success = await GoogleSheetsService.updateUserBillAndRewards(
          widget.userId,
          newBill,
          newRewards,
        );

        if (success) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                  content: Text(
                    'Successfully redeemed ${_redeemAmount.toStringAsFixed(3)} KD!',
                    style: const TextStyle(color: Color(0xFF000000)),
                  ),
                  backgroundColor: const Color(0xFFC8E6C9)),
            );
          }
          _redeemController.clear();
          _onRedeemAmountChanged('0.0'); // Reset local state
          widget.onUpdate(); // Trigger refresh on EmployeeHomeScreen
          _fetchUserData(); // Refresh local user data
        } else {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                  content: Text('Failed to redeem rewards. Please try again.')),
            );
          }
        }
      } catch (e) {
        logger.d('Error during redemption: $e');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
                content: Text('An error occurred during redemption.')),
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
  void dispose() {
    _redeemController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Card(
            margin: const EdgeInsets.only(bottom: 16.0),
            elevation: 4,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Your Rewards Balance',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${_currentUser!.rewards.toStringAsFixed(3)} KD',
                    style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Colors.orange),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          TextField(
            controller: _redeemController,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              labelText: 'Amount to Redeem (KD)',
              hintText: 'e.g., 0.500',
              border:
                  OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
              filled: true,
              fillColor: Colors.white.withValues(alpha: 0.8),
            ),
            onChanged: _onRedeemAmountChanged,
          ),
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: _isLoading ? null : _confirmRedemption,
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.deepPurple,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 15),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
              minimumSize:
                  const Size(double.infinity, 50), // Make button full width
            ),
            child: _isLoading
                ? const CircularProgressIndicator(color: Colors.white)
                : const Text('Redeem Rewards', style: TextStyle(fontSize: 18)),
          ),
          const SizedBox(height: 80), // Added space for the bottom nav bar
        ],
      ),
    );
  }
}
