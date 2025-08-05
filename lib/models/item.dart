// lib/models/item.dart
class Item {
  final String itemId;
  final String itemName;
  final double price;
  final String qrCode;
  final String category;
  final bool available;

  Item({
    required this.itemId,
    required this.itemName,
    required this.price,
    required this.qrCode,
    required this.category,
    required this.available,
  });

  // Add getters for 'id' and 'name' to resolve the errors
  // These will map to your existing itemId and itemName
  String get id => itemId;
  String get name => itemName;


  factory Item.fromSheets(Map<String, dynamic> json) {
    return Item(
      itemId: json['item_id'] ?? '',
      itemName: json['item_name'] ?? '',
      price: double.tryParse(json['price']?.toString() ?? '0.0') ?? 0.0,
      qrCode: json['qr_code'] ?? '',
      category: json['category'] ?? '',
      available: json['available']?.toLowerCase() == 'true',
    );
  }

  Map<String, dynamic> toSheets() {
    return {
      'item_id': itemId,
      'item_name': itemName,
      'price': price.toStringAsFixed(3), // Ensure consistent formatting
      'qr_code': qrCode,
      'category': category,
      'available': available.toString(),
    };
  }
}