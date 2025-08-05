// lib/services/google_sheets_service.dart

import 'package:canteen_app_pro/config/config.dart';
import 'package:canteen_app_pro/models/item.dart';
import 'package:canteen_app_pro/models/user.dart';
import 'package:flutter/services.dart';
import 'package:gsheets/gsheets.dart';

class GoogleSheetsService {
  static const String _spreadsheetId =
      '1bXf86AyzETCH_TvvVz2-IuKQRASSRiNfOgzAfzQLyCc'; // YOUR SPREADSHEET ID

  static late String _credentials; // Will be loaded from assets
  static GSheets? _gsheets;
  static Spreadsheet? _spreadsheet;
  static Worksheet? _usersWorksheet;
  static Worksheet? _itemsWorksheet;
  static Worksheet? _transactionsWorksheet;

  static Future<bool> init() async {
    try {
      logger.d('🚀 Initializing Google Sheets connection...');

      // Ensure that 'assets/credentials/canteen.json' is correctly placed
      // and added to your pubspec.yaml assets section.
      final credentialsJson =
          await rootBundle.loadString('assets/credentials/canteen.json');

      _credentials = credentialsJson;

      _gsheets = GSheets(_credentials);

      _spreadsheet = await _gsheets!.spreadsheet(_spreadsheetId);

      logger.d('✅ Connected to spreadsheet with ID: $_spreadsheetId');

      // Get worksheets by title (create if they don't exist)
      _usersWorksheet = _spreadsheet!.worksheetByTitle('Users');
      if (_usersWorksheet == null) {
        logger.d('📊 Creating Users worksheet and setting headers...');
        _usersWorksheet = await _spreadsheet!.addWorksheet('Users');
        await _setupUsersSheet();
      } else {
        final firstRow = await _usersWorksheet!.values.row(1);
        // Assuming your setup expects 9 columns for full user data including rewards.
        if (firstRow.length < 9 || firstRow[8] != 'rewards' || firstRow[7] != 'balance') {
          logger.d(
              '⚠️ "rewards" or "balance" column missing or misplaced in Users sheet headers. Please ensure column I is "rewards" and column H is "balance".');
        }
      }

      _itemsWorksheet = _spreadsheet!.worksheetByTitle('Items');
      if (_itemsWorksheet == null) {
        logger.d('📊 Creating Items worksheet and setting headers...');
        _itemsWorksheet = await _spreadsheet!.addWorksheet('Items');
        await _setupItemsSheet();
      }

      _transactionsWorksheet = _spreadsheet!.worksheetByTitle('Transactions');
      if (_transactionsWorksheet == null) {
        logger.d('📊 Creating Transactions worksheet and setting headers...');
        _transactionsWorksheet = await _spreadsheet!.addWorksheet('Transactions');
        await _setupTransactionsSheet();
      }

      logger.d('✅ All worksheets ready');
      return true;
    } catch (e, st) {
      logger.d('💥 Error initializing Google Sheets: $e');
      logger.d('📍 Stack trace: $st');
      _gsheets = null; // Mark as not initialized on error
      return false;
    }
  }

  static bool hasValidCredentials() {
    return _gsheets != null;
  }

  static Future<void> _setupUsersSheet() async {
    logger.d('Setting up Users sheet with headers.');
    await _usersWorksheet!.values.insertRow(1, [
      'user_id', // Column A (0)
      'email', // Column B (1)
      'password', // Column C (2)
      'name', // Column D (3) - Full name
      'user_name', // Column E (4) - Display name for app
      'is_admin', // Column F (5)
      'created_at', // Column G (6)
      'balance', // Column H (7) - Current due amount
      'rewards', // Column I (8) - Rewards balance
    ]);
    logger.d('👥 Users sheet headers added.');
  }

  static Future<void> _setupItemsSheet() async {
    logger.d('Setting up Items sheet...');
    await _itemsWorksheet!.values.insertRow(1, [
      'item_id',
      'item_name',
      'price',
      'qr_code',
      'category',
      'available'
    ]);
    logger.d('🍽️ Items sheet headers added.');
  }

  static Future<void> _setupTransactionsSheet() async {
    logger.d('Setting up Transactions sheet...');
    await _transactionsWorksheet!.values.insertRow(1, [
      'transaction_id',
      'user_id',
      'item_id',
      'item_name',
      'price',
      'date',
      'month',
      'year'
    ]);
    logger.d('💲 Transactions sheet headers added.');
  }

  static Future<List<Item>> getAllItems() async {
    try {
      logger.d('Attempting to get all items from sheet...');
      if (_itemsWorksheet == null) {
        bool initialized = await init();
        if (!initialized || _itemsWorksheet == null) {
          logger.d('Items worksheet still not ready after re-initialization.');
          return [];
        }
      }

      final allRows = await _itemsWorksheet!.values.allRows();
      List<Item> itemList = [];

      if (allRows.isEmpty) {
        return [];
      }

      final headers = allRows[0];

      for (int i = 1; i < allRows.length; i++) {
        final row = allRows[i];
        if (row.length >= headers.length) {
          Map<String, dynamic> itemMap = {};
          for (int j = 0; j < headers.length; j++) {
            if (headers[j].isNotEmpty) {
              itemMap[headers[j]] = row[j];
            }
          }
          try {
            itemList.add(Item.fromSheets(itemMap));
          } catch (e) {
            logger.d('Error parsing item row $i: $row. Error: $e');
          }
        } else {
          logger.d('Skipping malformed item row at index $i: $row (fewer columns than headers)');
        }
      }
      logger.d('Successfully retrieved ${itemList.length} items.');
      return itemList;
    } catch (e, st) {
      logger.d('💥 Error getting all items: $e');
      logger.d('📍 Stack trace: $st');
      return [];
    }
  }

  static Future<List<User>> getAllUsers() async {
    try {
      logger.d('Attempting to get all users from sheet...');
      if (_usersWorksheet == null) {
        bool initialized = await init();
        if (!initialized || _usersWorksheet == null) {
          logger.d('Users worksheet still not ready after re-initialization.');
          return [];
        }
      }

      final allRows = await _usersWorksheet!.values.allRows();
      List<User> userList = [];

      if (allRows.isEmpty || allRows.length == 1) { // Only header row
        return [];
      }

      for (int i = 1; i < allRows.length; i++) {
        final row = allRows[i];
        try {
          final List<String?> stringRow = row.map((e) => e.toString()).toList();
          userList.add(User.fromSheets(stringRow));
        } catch (e) {
          logger.d('Error parsing user row $i: $row. Error: $e');
        }
      }
      logger.d('Successfully retrieved ${userList.length} users.');
      return userList;
    } catch (e, st) {
      logger.d('💥 Error getting all users: $e');
      logger.d('📍 Stack trace: $st');
      return [];
    }
  }

  static Future<User?> getUserById(String userId) async {
    try {
      logger.d('Attempting to get user by ID: $userId');
      if (_usersWorksheet == null) {
        await init();
      }
      if (_usersWorksheet == null) {
        return null;
      }

      final allRows = await _usersWorksheet!.values.allRows();

      if (allRows.isEmpty) {
        return null;
      }

      final headers = allRows[0];
      final userIdColumnIndex = headers.indexOf('user_id');

      if (userIdColumnIndex == -1) {
        logger.d('Error: "user_id" column not found in Users sheet headers.');
        return null;
      }

      for (int i = 1; i < allRows.length; i++) {
        final row = allRows[i];
        if (row.length > userIdColumnIndex && row[userIdColumnIndex].toString() == userId) {
          final List<String?> stringRow = row.map((e) => e.toString()).toList();
          return User.fromSheets(stringRow);
        }
      }
      logger.d('User with ID $userId not found.');
      return null;
    } catch (e, st) {
      logger.d('💥 Error getting user by ID: $e');
      logger.d('📍 Stack trace: $st');
      return null;
    }
  }

  static Future<User?> getUserByEmail(String email) async {
    try {
      logger.d('Attempting to get user by email: $email');
      if (_usersWorksheet == null) {
        await init();
      }
      if (_usersWorksheet == null) {
        return null;
      }

      final allRows = await _usersWorksheet!.values.allRows();

      if (allRows.isEmpty) {
        return null;
      }

      final headers = allRows[0];
      final emailColumnIndex = headers.indexOf('email');

      if (emailColumnIndex == -1) {
        logger.d('Error: "email" column not found in Users sheet headers.');
        return null;
      }

      for (int i = 1; i < allRows.length; i++) {
        final row = allRows[i];
        if (row.length > emailColumnIndex && row[emailColumnIndex].toString() == email) {
          final List<String?> stringRow = row.map((e) => e.toString()).toList();
          return User.fromSheets(stringRow);
        }
      }
      logger.d('User with email $email not found.');
      return null;
    } catch (e, st) {
      logger.d('💥 Error getting user by email: $e');
      logger.d('📍 Stack trace: $st');
      return null;
    }
  }

  static Future<User?> authenticateUser(String email, String password) async {
    try {
      logger.d('Attempting to authenticate user: $email');
      if (_usersWorksheet == null) {
        await init();
      }
      if (_usersWorksheet == null) {
        return null;
      }

      final allRows = await _usersWorksheet!.values.allRows();
      if (allRows.isEmpty) {
        logger.d('No users found in sheet.');
        return null;
      }

      final headers = allRows[0];
      final emailColIndex = headers.indexOf('email');
      final passwordColIndex = headers.indexOf('password');

      if (emailColIndex == -1 || passwordColIndex == -1) {
        logger.d('Error: "email" or "password" column not found in Users sheet headers.');
        return null;
      }

      for (int i = 1; i < allRows.length; i++) {
        final row = allRows[i];
        if (row.length > emailColIndex && row.length > passwordColIndex) {
          if (row[emailColIndex].toString() == email && row[passwordColIndex].toString() == password) {
            final List<String?> stringRow = row.map((e) => e.toString()).toList();
            logger.d('User $email authenticated successfully.');
            return User.fromSheets(stringRow);
          }
        }
      }
      logger.d('Authentication failed for user: $email (+lid credentials).');
      return null;
    } catch (e, st) {
      logger.d('💥 Error during user authentication: $e');
      logger.d('📍 Stack trace: $st');
      return null;
    }
  }

  static Future<User?> createUser({
    required String email,
    required String password,
    required String fullName,
    required String userName,
    required bool isAdmin,
  }) async {
    try {
      if (_usersWorksheet == null) {
        await init();
      }
      if (_usersWorksheet == null) {
        return null;
      }

      final existingUser = await getUserByEmail(email);
      if (existingUser != null) {
        logger.d('User with email $email already exists.');
        return null;
      }

      final newUserId = await _generateUniqueUserId();
      final now = DateTime.now();
      final createdAt = now.toIso8601String();

      final row = [
        newUserId,
        email,
        password,
        fullName,
        userName,
        isAdmin.toString(),
        createdAt,
        '0.0', // Initial balance
        '0.0', // Initial rewards
      ];

      final success = await _usersWorksheet!.values.appendRow(row);
      if (success) {
        logger.d('Successfully created user: $userName ($email)');
        return User(
          id: newUserId,
          email: email,
          name: userName,
          isAdmin: isAdmin,
          createdAt: createdAt,
          currentBill: 0.0,
          rewards: 0.0,
        );
      } else {
        logger.d('Failed to create user: $userName ($email)');
        return null;
      }
    } catch (e, st) {
      logger.d('💥 Error creating user: $e');
      logger.d('📍 Stack trace: $st');
      return null;
    }
  }

  static Future<String> _generateUniqueUserId() async {
    final allRows = await _usersWorksheet!.values.allRows();
    final int currentCount = allRows.length > 1 ? allRows.length - 1 : 0;
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    return 'user-$timestamp-$currentCount';
  }

  static Future<bool> updateUserBalance(String userId, double newBalance) async {
    try {
      if (_usersWorksheet == null) {
        await init();
      }
      if (_usersWorksheet == null) {
        return false;
      }

      final allRows = await _usersWorksheet!.values.allRows();
      if (allRows.isEmpty) {
        logger.d('No data in Users sheet to update balance.');
        return false;
      }

      final headers = allRows[0];
      final userIdColumnIndex = headers.indexOf('user_id');
      final balanceColumnIndex = headers.indexOf('balance');

      if (userIdColumnIndex == -1 || balanceColumnIndex == -1) {
        logger.d('Error: "user_id" or "balance" column not found in Users sheet headers.');
        return false;
      }

      int? targetRowIndex;
      for (int i = 1; i < allRows.length; i++) {
        final row = allRows[i];
        if (row.length > userIdColumnIndex && row[userIdColumnIndex].toString() == userId) {
          targetRowIndex = i + 1; // Convert to 1-based index for GSheets API
          break;
        }
      }

      if (targetRowIndex != null) {
        await _usersWorksheet!.values.insertValue(
            newBalance.toStringAsFixed(3),
            column: balanceColumnIndex + 1, // Convert to 1-based index
            row: targetRowIndex
        );
        logger.d('Updated balance for user $userId to ${newBalance.toStringAsFixed(3)}');
        return true;
      } else {
        logger.d('User with ID $userId not found for balance update.');
        return false;
      }
    } catch (e, st) {
      logger.d('💥 Error updating user balance: $e');
      logger.d('📍 Stack trace: $st');
      return false;
    }
  }

  static Future<bool> updateUserRewards(String userId, double newRewards) async {
    try {
      if (_usersWorksheet == null) {
        await init();
      }
      if (_usersWorksheet == null) {
        return false;
      }

      final allRows = await _usersWorksheet!.values.allRows();
      if (allRows.isEmpty) {
        logger.d('No data in Users sheet to update rewards.');
        return false;
      }

      final headers = allRows[0];
      final userIdColumnIndex = headers.indexOf('user_id');
      final rewardsColumnIndex = headers.indexOf('rewards');

      if (userIdColumnIndex == -1 || rewardsColumnIndex == -1) {
        logger.d('Error: "user_id" or "rewards" column not found in Users sheet headers.');
        return false;
      }

      int? targetRowIndex;
      for (int i = 1; i < allRows.length; i++) {
        final row = allRows[i];
        if (row.length > userIdColumnIndex && row[userIdColumnIndex].toString() == userId) {
          targetRowIndex = i + 1; // Convert to 1-based index for GSheets API
          break;
        }
      }

      if (targetRowIndex != null) {
        await _usersWorksheet!.values.insertValue(
            newRewards.toStringAsFixed(3),
            column: rewardsColumnIndex + 1, // Convert to 1-based index
            row: targetRowIndex
        );
        logger.d('Updated rewards for user $userId to ${newRewards.toStringAsFixed(3)}');
        return true;
      } else {
        logger.d('User with ID $userId not found for rewards update.');
        return false;
      }
    } catch (e, st) {
      logger.d('💥 Error updating user rewards: $e');
      logger.d('📍 Stack trace: $st');
      return false;
    }
  }

  static Future<bool> updateUserBillAndRewards(String userId, double newBill, double newRewards) async {
    try {
      logger.d('Attempting to update bill and rewards for user $userId...');
      bool billUpdated = await updateUserBalance(userId, newBill);
      bool rewardsUpdated = await updateUserRewards(userId, newRewards);
      return billUpdated && rewardsUpdated;
    } catch (e, st) {
      logger.d('💥 Error updating user bill and rewards: $e');
      logger.d('📍 Stack trace: $st');
      return false;
    }
  }

  /// NEWLY UPDATED: Redeems rewards by reducing the user's rewards AND their current bill.
  /// If the bill is less than or equal to the amount redeemed, the bill becomes zero.
  static Future<bool> redeemRewards(String userId, double amountToRedeem) async {
    try {
      if (_usersWorksheet == null) {
        await init();
      }
      if (_usersWorksheet == null) {
        return false;
      }

      final user = await getUserById(userId);
      if (user == null) {
        logger.d('User $userId not found for rewards redemption.');
        return false;
      }

      if (amountToRedeem <= 0) {
        logger.d('Redemption amount must be positive.');
        return false;
      }
      if (user.rewards < amountToRedeem) {
        logger.d('User $userId has insufficient rewards (${user.rewards.toStringAsFixed(3)} KD) to redeem ${amountToRedeem.toStringAsFixed(3)} KD.');
        return false;
      }

      double updatedRewards = user.rewards - amountToRedeem;
      double updatedBill = user.currentBill - amountToRedeem;

      // If the bill becomes negative after redemption, set it to 0.0
      if (updatedBill < 0) {
        updatedBill = 0.0;
      }

      // Update both bill and rewards using the combined function
      return await updateUserBillAndRewards(userId, updatedBill, updatedRewards);
    } catch (e, st) {
      logger.d('💥 Error redeeming rewards for user $userId: $e');
      logger.d('📍 Stack trace: $st');
      return false;
    }
  }


  static Future<double> getTotalBillsForAllUsers() async {
    try {
      logger.d('Attempting to get total bills for all users...');
      if (_usersWorksheet == null) {
        await init();
      }
      if (_usersWorksheet == null) {
        return 0.0;
      }

      final allRows = await _usersWorksheet!.values.allRows();
      if (allRows.isEmpty || allRows.length == 1) {
        return 0.0;
      }

      final headers = allRows[0];
      final balanceColumnIndex = headers.indexOf('balance');

      if (balanceColumnIndex == -1) {
        logger.d('Error: "balance" column not found in Users sheet headers.');
        return 0.0;
      }

      double totalBill = 0.0;
      for (int i = 1; i < allRows.length; i++) {
        final row = allRows[i];
        if (row.length > balanceColumnIndex) {
          totalBill += double.tryParse(row[balanceColumnIndex].toString() ?? '0.0') ?? 0.0;
        }
      }
      logger.d('Total bills for all users: ${totalBill.toStringAsFixed(3)} KD');
      return totalBill;
    } catch (e, st) {
      logger.d('💥 Error getting total bills for all users: $e');
      logger.d('📍 Stack trace: $st');
      return 0.0;
    }
  }


  static Future<List<Map<String, dynamic>>> getUserMonthlyTransactions(String userId, int month, int year) async {
    try {
      logger.d('Attempting to get monthly transactions for user $userId for $month/$year...');
      if (_transactionsWorksheet == null) {
        await init();
      }
      if (_transactionsWorksheet == null) {
        return [];
      }

      final allRows = await _transactionsWorksheet!.values.allRows();
      List<Map<String, dynamic>> transactions = [];

      if (allRows.isEmpty || allRows.length == 1) {
        return [];
      }

      final headers = allRows[0];
      final userIdColIndex = headers.indexOf('user_id');
      final monthColIndex = headers.indexOf('month');
      final yearColIndex = headers.indexOf('year');
      final itemIdColIndex = headers.indexOf('item_id');
      final itemNameColIndex = headers.indexOf('item_name');
      final priceColIndex = headers.indexOf('price');
      final dateColIndex = headers.indexOf('date');

      if (userIdColIndex == -1 || monthColIndex == -1 || yearColIndex == -1 ||
          itemIdColIndex == -1 || itemNameColIndex == -1 || priceColIndex == -1 ||
          dateColIndex == -1) {
        logger.d('Error: One or more required columns missing in Transactions sheet headers.');
        return [];
      }

      for (int i = 1; i < allRows.length; i++) {
        final row = allRows[i];
        if (row.length > userIdColIndex && row[userIdColIndex].toString() == userId &&
            int.tryParse(row[monthColIndex].toString() ?? '') == month &&
            int.tryParse(row[yearColIndex].toString() ?? '') == year) {
          transactions.add({
            'transaction_id': row[0].toString(),
            'user_id': row[userIdColIndex].toString(),
            'item_id': row[itemIdColIndex].toString(),
            'item_name': row[itemNameColIndex].toString(),
            'price': double.tryParse(row[priceColIndex].toString() ?? '0.0') ?? 0.0,
            'date': row[dateColIndex].toString(),
            'month': int.tryParse(row[monthColIndex].toString() ?? '0') ?? 0,
            'year': int.tryParse(row[yearColIndex].toString() ?? '0') ?? 0,
          });
        }
      }
      logger.d('Retrieved ${transactions.length} monthly transactions for user $userId.');
      return transactions;
    } catch (e, st) {
      logger.d('💥 Error getting user monthly transactions: $e');
      logger.d('📍 Stack trace: $st');
      return [];
    }
  }

  static Future<Map<String, double>> getAllUsersMonthlyBills(int month, int year) async {
    try {
      logger.d('Attempting to get monthly bills for all users for $month/$year...');
      if (_transactionsWorksheet == null) {
        await init();
      }
      if (_transactionsWorksheet == null) {
        return {};
      }

      final allRows = await _transactionsWorksheet!.values.allRows();
      Map<String, double> monthlyBills = {};

      if (allRows.isEmpty || allRows.length == 1) {
        return {};
      }

      final headers = allRows[0];
      final userIdColIndex = headers.indexOf('user_id');
      final priceColIndex = headers.indexOf('price');
      final monthColIndex = headers.indexOf('month');
      final yearColIndex = headers.indexOf('year');

      if (userIdColIndex == -1 || priceColIndex == -1 || monthColIndex == -1 || yearColIndex == -1) {
        logger.d('Error: One or more required columns missing in Transactions sheet headers for monthly bills.');
        return {};
      }

      for (int i = 1; i < allRows.length; i++) {
        final row = allRows[i];
        if (row.length > userIdColIndex && row.length > priceColIndex &&
            int.tryParse(row[monthColIndex].toString() ?? '') == month &&
            int.tryParse(row[yearColIndex].toString() ?? '') == year) {
          final userId = row[userIdColIndex].toString() ?? 'unknown_user';
          final price = double.tryParse(row[priceColIndex].toString() ?? '0.0') ?? 0.0;
          monthlyBills.update(userId, (value) => value + price, ifAbsent: () => price);
        }
      }
      logger.d('Retrieved monthly bills for ${monthlyBills.length} users for $month/$year.');
      return monthlyBills;
    } catch (e, st) {
      logger.d('💥 Error getting all users monthly bills: $e');
      logger.d('📍 Stack trace: $st');
      return {};
    }
  }


  static Future<bool> recordTransaction({
    required String userId,
    required String itemId,
    required String itemName,
    required double price,
  }) async {
    try {
      if (_transactionsWorksheet == null) {
        await init();
      }
      if (_transactionsWorksheet == null) {
        return false;
      }

      final transactionId = DateTime.now().millisecondsSinceEpoch.toString();
      final now = DateTime.now();
      final date = '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
      final month = now.month.toString();
      final year = now.year.toString();

      final row = [
        transactionId,
        userId,
        itemId,
        itemName,
        price.toStringAsFixed(3), // Use 3 decimal places for Kuwaiti Dinar
        date,
        month,
        year,
      ];

      final success = await _transactionsWorksheet!.values.appendRow(row);
      if (success) {
        logger.d('Recorded transaction for user $userId: $itemName at $price');
        return true;
      } else {
        logger.d('Failed to record transaction for user $userId: $itemName');
        return false;
      }
    } catch (e, st) {
      logger.d('💥 Error recording transaction: $e');
      logger.d('📍 Stack trace: $st');
      return false;
    }
  }
}