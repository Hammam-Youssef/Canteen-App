// lib/screens/monthly_bill_screen.dart
import 'package:canteen_app_pro/helpers/date_helpers.dart';
import 'package:canteen_app_pro/services/google_sheets_service.dart';
import 'package:flutter/material.dart';
import 'package:canteen_app_pro/config/config.dart';

class MonthlyBillScreen extends StatefulWidget {
  final String? userId; // Null if admin wants to view all, specific ID for employee
  final String userName; // Display name for the screen title

  const MonthlyBillScreen({Key? key, this.userId, required this.userName}) : super(key: key);

  @override
  State<MonthlyBillScreen> createState() => _MonthlyBillScreenState();
}

class _MonthlyBillScreenState extends State<MonthlyBillScreen> {
  List<Map<String, dynamic>> _transactions = [];
  bool _isLoading = true;
  String _errorMessage = '';
  int _selectedMonth = DateTime.now().month;
  int _selectedYear = DateTime.now().year;

  @override
  void initState() {
    super.initState();
    _fetchTransactions();
  }

  Future<void> _fetchTransactions() async {
    setState(() {
      _isLoading = true;
      _errorMessage = '';
      _transactions = []; // Clear previous transactions
    });

    try {
      if (widget.userId != null) {
        // Fetch for a specific user
        _transactions = await GoogleSheetsService.getUserMonthlyTransactions(
          widget.userId!,
          _selectedMonth,
          _selectedYear,
        );
      } else {
        // Fetch for all users (Admin view)
        final Map<String, Map<String, dynamic>> allBills = (await GoogleSheetsService.getAllUsersMonthlyBills(
          _selectedMonth,
          _selectedYear,
        )).cast<String, Map<String, dynamic>>();

        // Flatten the data for display in a ListView
        allBills.forEach((userId, billData) {
          final userName = billData['user_name'] ?? 'Unknown User';
          final totalAmount = billData['total_amount'] ?? 0.0;
          final itemCount = billData['item_count'] ?? 0;

          // Add a summary entry for each user
          _transactions.add({
            'type': 'summary',
            'user_id': userId,
            'user_name': userName,
            'total_amount': totalAmount,
            'item_count': itemCount,
            'date': 'Summary',
          });

          // Add individual transactions under each user's summary
          if (billData['transactions'] is List) {
            for (var trans in billData['transactions']) {
              _transactions.add({
                'type': 'detail',
                'user_id': userId,
                'user_name': userName, // To help with grouping/display
                ...trans,
              });
            }
          }
        });

        // Sort transactions, e.g., by user name then by date for better readability
        _transactions.sort((a, b) {
          if (a['user_name'] != null && b['user_name'] != null) {
            int userCompare = (a['user_name'] as String).compareTo(b['user_name'] as String);
            if (userCompare != 0) return userCompare;

            // Sort summary entries first, then details
            if (a['type'] == 'summary' && b['type'] == 'detail') return -1;
            if (a['type'] == 'detail' && b['type'] == 'summary') return 1;

            // Then by date for details
            if (a['date'] is String && b['date'] is String) {
              return a['date'].compareTo(b['date']);
            }
          }
          return 0;
        });
      }
      if (_transactions.isEmpty) {
        _errorMessage = 'No transactions found for ${widget.userName} in selected month/year.';
      }
    } catch (e, st) {
      _errorMessage = 'Failed to load transactions: $e';
      logger.d('Error fetching transactions: $e\n$st'); // Print stack trace for more detail
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('${widget.userName}\'s Monthly Bill'),
        backgroundColor: widget.userId != null ? Colors.blueAccent : Colors.redAccent,
        actions: [
          // Month picker
          DropdownButton<int>(
            value: _selectedMonth,
            items: List.generate(12, (index) => index + 1).map((month) {
              return DropdownMenuItem(
                value: month,
                child: Text(
                  month == 1 ? 'Jan' : month == 2 ? 'Feb' : month == 3 ? 'Mar' :
                  month == 4 ? 'Apr' : month == 5 ? 'May' : month == 6 ? 'Jun' :
                  month == 7 ? 'Jul' : month == 8 ? 'Aug' : month == 9 ? 'Sep' :
                  month == 10 ? 'Oct' : month == 11 ? 'Nov' : 'Dec',
                ),
              );
            }).toList(),
            onChanged: (int? newValue) {
              if (newValue != null) {
                setState(() {
                  _selectedMonth = newValue;
                });
                _fetchTransactions(); // Re-fetch when month changes
              }
            },
          ),
          // Year picker
          DropdownButton<int>(
            value: _selectedYear,
            items: List.generate(5, (index) => DateTime.now().year - 2 + index).map((year) {
              return DropdownMenuItem(
                value: year,
                child: Text('$year'),
              );
            }).toList(),
            onChanged: (int? newValue) {
              if (newValue != null) {
                setState(() {
                  _selectedYear = newValue;
                });
                _fetchTransactions(); // Re-fetch when year changes
              }
            },
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage.isNotEmpty
              ? Center(child: Text(_errorMessage, style: const TextStyle(color: Colors.red)))
              : ListView.builder(
                  padding: const EdgeInsets.all(8.0),
                  itemCount: _transactions.length,
                  itemBuilder: (context, index) {
                    final transaction = _transactions[index];
                    if (transaction['type'] == 'summary') {
                      return Card(
                        color: Colors.grey[200],
                        margin: const EdgeInsets.symmetric(vertical: 8.0),
                        child: Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'User: ${transaction['user_name']}',
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                              ),
                              Text(
                                'Total Amount: \$${(transaction['total_amount'] as double).toStringAsFixed(2)}',
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.green),
                              ),
                              Text('Items Purchased: ${transaction['item_count']}'),
                            ],
                          ),
                        ),
                      );
                    } else {
                      // Detail transaction entry
                      return Card(
                        margin: const EdgeInsets.symmetric(vertical: 4.0, horizontal: 8.0),
                        child: Padding(
                          padding: const EdgeInsets.all(12.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (widget.userId == null) // Only show user name for admin's detailed view
                                Text('User: ${transaction['user_name'] ?? 'N/A'}', style: const TextStyle(fontStyle: FontStyle.italic)),
                              Text('Item: ${transaction['item_name']}'),
                              Text('Price: \$${(transaction['price'] as double).toStringAsFixed(2)}'),
                              Text('Date: ${DateHelpers.formatDate(transaction['date'])}',),
                            ],
                          ),
                        ),
                      );
                    }
                  },
                ),
    );
  }
}