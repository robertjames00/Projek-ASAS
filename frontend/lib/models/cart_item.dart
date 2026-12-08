import 'menu.dart';

// Menu dengan category_id ini dianggap bisa diberi level pedas
const int kategoriMieId = 1;

// Contoh hasil: Rp45.000
String formatRupiah(num value) {
  final angka = value.toInt().toString().replaceAllMapped(
        RegExp(r'\B(?=(\d{3})+(?!\d))'),
        (match) => '.',
      );
  return 'Rp$angka';
}

class CartItem {
  final MenuModel menu;
  int quantity;
  final int spiceLevel;

  CartItem({
    required this.menu,
    required this.quantity,
    required this.spiceLevel,
  });

  bool get hasSpice => menu.categoryId == kategoriMieId;
  double get subtotal => menu.price * quantity;

  // Bentuk yang dikirim ke Backend (harga TIDAK ikut dikirim)
  Map<String, dynamic> toJson() => {
        'product_id': menu.id,
        'quantity': quantity,
        'spice_level': spiceLevel,
      };
}