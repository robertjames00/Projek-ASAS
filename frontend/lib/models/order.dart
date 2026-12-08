class OrderItemModel {
  final String name;
  final int quantity;
  final double price;
  final int spiceLevel;

  OrderItemModel({
    required this.name,
    required this.quantity,
    required this.price,
    required this.spiceLevel,
  });

  factory OrderItemModel.fromJson(Map<String, dynamic> json) {
    return OrderItemModel(
      name: json['name'],
      quantity: json['quantity'],
      price: double.parse(json['price'].toString()),
      spiceLevel: json['spice_level'] ?? 0,
    );
  }

  double get subtotal => price * quantity;
}

class OrderModel {
  final int id;
  final int tableNumber;
  final double totalPrice;
  final String? notes;
  final String status;
  final DateTime createdAt;
  final List<OrderItemModel> items;

  OrderModel({
    required this.id,
    required this.tableNumber,
    required this.totalPrice,
    this.notes,
    required this.status,
    required this.createdAt,
    required this.items,
  });

  factory OrderModel.fromJson(Map<String, dynamic> json) {
    final rawItems = (json['items'] as List?) ?? [];
    return OrderModel(
      id: json['id'],
      tableNumber: json['table_number'],
      totalPrice: double.parse(json['total_price'].toString()),
      notes: json['notes'],
      status: json['status'],
      createdAt: DateTime.tryParse(json['created_at'].toString()) ?? DateTime.now(),
      items: rawItems
          .map((e) => OrderItemModel.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
    );
  }

  // Contoh hasil: 24/11/2026 13:38
  String get dateText {
    final d = createdAt.toLocal();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(d.day)}/${two(d.month)}/${d.year} ${two(d.hour)}:${two(d.minute)}';
  }
}