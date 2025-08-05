// lib/screens/employee_items_list_screen.dart
import 'package:canteen_app_pro/models/item.dart';
import 'package:canteen_app_pro/models/user.dart';
import 'package:canteen_app_pro/services/google_sheets_service.dart';
import 'package:flutter/material.dart';
import 'package:canteen_app_pro/config/config.dart';

// Define a type for the callback function for clarity
typedef VoidCallback = void Function();

class EmployeeItemsListScreen extends StatefulWidget {
  // These parameters are essential and will be passed from EmployeeHomeScreen
  final String userId;
  final VoidCallback
      onUpdate; // Callback to notify EmployeeHomeScreen of data changes

  const EmployeeItemsListScreen({
    Key? key,
    required this.userId,
    required this.onUpdate,
    required String userName,
  }) : super(key: key);

  @override
  State<EmployeeItemsListScreen> createState() =>
      _EmployeeItemsListScreenState();
}

class _EmployeeItemsListScreenState extends State<EmployeeItemsListScreen> {
  List<Item> _items = [];
  Map<String, int> _selectedQuantities = {}; // Map of itemId to quantity
  bool _isLoading = true;
  String _searchQuery = '';
  double _totalSelectedValue = 0.0;
  User? _currentUser; // To store current user data for bill/rewards

  @override
  void initState() {
    super.initState();
    _fetchItemsAndUserData(); // Fetch both items and user data
  }

  Future<void> _fetchItemsAndUserData() async {
    setState(() {
      _isLoading = true;
    });
    try {
      final items = await GoogleSheetsService.getAllItems();
      final user = await GoogleSheetsService.getUserById(
          widget.userId); // Fetch user data using passed userId

      setState(() {
        _items = items
            .where((item) => item.available)
            .toList(); // Only show available items
        // Initialize quantities to 0 for all items
        _selectedQuantities = {
          for (var item in _items) item.id: 0
        }; // Using item.id as key
        _currentUser = user; // Store fetched user data
        _calculateTotalSelectedValue(); // Calculate initial total
      });
    } catch (e) {
      logger.d('Error fetching items or user data: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to load items or user data.')),
        );
      }
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _updateQuantity(String itemId, int change) {
    setState(() {
      int currentQuantity = _selectedQuantities[itemId] ?? 0;
      int newQuantity = currentQuantity + change;
      if (newQuantity >= 0) {
        _selectedQuantities[itemId] = newQuantity;
      }
      _calculateTotalSelectedValue();
    });
  }

  void _calculateTotalSelectedValue() {
    double total = 0.0;
    _selectedQuantities.forEach((itemId, quantity) {
      if (quantity > 0) {
        // Find the item by ID. Using firstWhere to ensure we get the correct item object.
        final item = _items.firstWhere((i) => i.id == itemId,
            orElse: () => Item(
                itemId: '',
                itemName: '',
                price: 0.0,
                qrCode: '',
                category: '',
                available: false)); // Fallback
        if (item.id.isNotEmpty) {
          total += item.price * quantity;
        }
      }
    });
    setState(() {
      _totalSelectedValue = total;
    });
  }

  List<Item> get _filteredItems {
    if (_searchQuery.isEmpty) {
      return _items;
    } else {
      return _items
          .where((item) =>
              item.name.toLowerCase().contains(_searchQuery.toLowerCase()))
          .toList();
    }
  }

  Future<void> _confirmSelection() async {
    if (_totalSelectedValue <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select items before confirming.')),
      );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Confirm Purchase'),
          content: Text(
              'Total amount: ${_totalSelectedValue.toStringAsFixed(3)} KD. Confirm purchase?'),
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
        _isLoading = true; // Show loading indicator
      });

      try {
        if (_currentUser == null) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                  content: Text(
                      'Error: User data not available. Please try again.')),
            );
          }
          return;
        }

        double newBill = _currentUser!.currentBill;
        double newRewards = _currentUser!.rewards;
        const double rewardRate = 0.01; // 0.01 KD reward for every 1 KD spent

        bool allTransactionsSuccessful = true;

        // Iterate through selected quantities and record transactions
        for (var entry in _selectedQuantities.entries) {
          final itemId = entry.key;
          final quantity = entry.value;

          if (quantity > 0) {
            final item =
                _items.firstWhere((i) => i.id == itemId); // Using item.id
            for (int i = 0; i < quantity; i++) {
              bool transactionRecorded =
                  await GoogleSheetsService.recordTransaction(
                userId: widget.userId, // Use the userId passed to the widget
                itemId: item.id,
                itemName: item.name,
                price: item.price,
              );

              if (transactionRecorded) {
                newBill += item.price;
                newRewards += item.price * rewardRate;
              } else {
                allTransactionsSuccessful = false;
                logger.d('Failed to record transaction for ${item.name}');
              }
            }
          }
        }

        if (allTransactionsSuccessful) {
          // Update the user's bill and rewards in Google Sheets
          bool userUpdateSuccess =
              await GoogleSheetsService.updateUserBillAndRewards(
            widget.userId,
            newBill,
            newRewards,
          );

          if (userUpdateSuccess) {
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                  content: Text(
                    'Purchase successful! Bill updated. Earned ${newRewards.toStringAsFixed(3)} rewards.',
                    style: const TextStyle(
                      color: Color(0xFF000000),
                    ),
                  ),
                  backgroundColor: const Color(0xFFC8E6C9)));
            }
            // Clear selected quantities after successful confirmation
            setState(() {
              _selectedQuantities.updateAll((key, value) => 0);
              _totalSelectedValue = 0.0;
            });
            // Trigger the onUpdate callback to refresh EmployeeHomeScreen
            widget.onUpdate();
            // Re-fetch items and user data to ensure local state is consistent
            // This will also update _currentUser for subsequent transactions
            _fetchItemsAndUserData();
          } else {
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                    content: Text(
                        'Purchase recorded, but failed to update user bill/rewards.')),
              );
            }
          }
        } else {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                  content:
                      Text('Some transactions failed. Please check logs.')),
            );
          }
        }
      } catch (e) {
        logger.d('Error confirming selection: $e');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
                content: Text('An error occurred during confirmation.')),
          );
        }
      } finally {
        setState(() {
          _isLoading = false; // Hide loading indicator
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // Note: No Scaffold, AppBar, or BottomNavigationBar here.
    // This widget provides only the body content for the EmployeeHomeScreen tab.
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: TextField(
            decoration: InputDecoration(
              hintText: 'Search items...',
              prefixIcon: const Icon(Icons.search),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(
                  color: Colors.black,
                  width: 1.0,
                ),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(
                  color: Colors.black,
                  width: 1.0,
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(
                  color: Colors.black,
                  width: 2.0,
                ),
              ),
              filled: true,
              fillColor: Colors.white.withValues(alpha: 0.8),
            ),
            onChanged: (value) {
              setState(() {
                _searchQuery = value;
              });
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Total Selected value',
                style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.deepPurple),
              ),
              Text(
                '${_totalSelectedValue.toStringAsFixed(3)} KD',
                style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.green),
              ),
            ],
          ),
        ),
        Expanded(
          child: _isLoading
              ? const Center(child: CircularProgressIndicator())
              : _filteredItems.isEmpty
                  ? const Center(child: Text('No items found.'))
                  : ListView.builder(
                      itemCount: _filteredItems.length,
                      itemBuilder: (context, index) {
                        final item = _filteredItems[index];
                        final quantity = _selectedQuantities[item.id] ?? 0;
                        return Card(
                          margin: const EdgeInsets.symmetric(
                              horizontal: 16.0, vertical: 8.0),
                          elevation: 2,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10)),
                          child: Padding(
                            padding: const EdgeInsets.all(12.0),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        item.name,
                                        style: const TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.bold),
                                      ),
                                      Text(
                                        'Price: ${item.price.toStringAsFixed(3)} KD',
                                        style: TextStyle(
                                            fontSize: 14,
                                            color: Colors.grey[700]),
                                      ),
                                    ],
                                  ),
                                ),
                                Row(
                                  children: [
                                    IconButton(
                                      icon: const Icon(Icons.remove_circle,
                                          color: Colors.red),
                                      onPressed: () =>
                                          _updateQuantity(item.id, -1),
                                    ),
                                    Text(
                                      quantity.toString(),
                                      style: const TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold),
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.add_circle,
                                          color: Colors.green),
                                      onPressed: () =>
                                          _updateQuantity(item.id, 1),
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.delete,
                                          color: Colors.grey),
                                      onPressed: () {
                                        setState(() {
                                          _selectedQuantities[item.id] = 0;
                                          _calculateTotalSelectedValue();
                                        });
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                          SnackBar(
                                              content: Text(
                                                  '${item.name} quantity reset to 0.')),
                                        );
                                      },
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
        ),
        // Confirm and Dismiss Buttons
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              Expanded(
                child: ElevatedButton(
                  onPressed: () {
                    // Clear all selected quantities and total
                    setState(() {
                      _selectedQuantities.updateAll((key, value) => 0);
                      _totalSelectedValue = 0.0;
                    });
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Selection dismissed.')),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.redAccent,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('Dismiss', style: TextStyle(fontSize: 18)),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _confirmSelection,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                    foregroundColor: Colors.white,
                  ),
                  child: _isLoading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                              color: Colors.white, strokeWidth: 2),
                        )
                      : const Text('Confirm', style: TextStyle(fontSize: 18)),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(
            height:
                10), // Reduced height slightly as there's no FAB below this widget
      ],
    );
  }
}
