// lib/models/user.dart

class User {

final String id;
final String email;
final String name;
final bool isAdmin;
final String createdAt;
double currentBill;
double rewards; // Added rewards field



User({

required this.id,
required this.email,
required this.name,
required this.isAdmin,
required this.createdAt,
this.currentBill = 0.0,
this.rewards = 0.0, // Initialize rewards

});


factory User.fromSheets(List<String?> row) {

// Ensure the row has enough elements based on your Users sheet structure

// user_id (0), email (1), password (2), name (3), user_name (4), is_admin (5), created_at (6), balance (7), rewards (8)

// We now expect 9 columns for full user data.

if (row.length < 9) { // Now expecting at least 9 columns

throw Exception('Insufficient data in row to create User object. Expected 9 columns for User and Rewards.');

}



return User(

id: row[0]?.toString() ?? '',

email: row[1]?.toString() ?? '',
// Assuming 'name' (full name) is row[3] and 'user_name' (display name) is row[4] as per _setupUsersSheet.

// For the User model, 'name' should probably map to 'user_name' if that's what you display.

name: row[4]?.toString() ?? 'Unknown User', // Use user_name as display name

isAdmin: (row[5]?.toString().toLowerCase() ?? 'false') == 'true',

createdAt: row[6]?.toString() ?? '',

currentBill: double.tryParse(row[7]?.toString() ?? '0.0') ?? 0.0, // Column H (index 7) for balance

rewards: double.tryParse(row[8]?.toString() ?? '0.0') ?? 0.0, // Column I (index 8) for rewards

 );

}



 User copyWith({

 String? id,

 String? email,
 String? name,

 bool? isAdmin,

String? createdAt,

 double? currentBill,

 double? rewards, // Added rewards to copyWith
}) {

return User(

 id: id ?? this.id,

email: email ?? this.email,

 name: name ?? this.name,

isAdmin: isAdmin ?? this.isAdmin,

createdAt: createdAt ?? this.createdAt,

currentBill: currentBill ?? this.currentBill,

rewards: rewards ?? this.rewards, // Copy rewards

);

}

}