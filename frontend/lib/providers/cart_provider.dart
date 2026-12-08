import 'package:flutter/material.dart';
import '../models/cart_item.dart';
import '../models/menu.dart';

class CartProvider extends ChangeNotifier {
  final List<CartItem> _items = [];

  List<CartItem> get items => List.unmodifiable(_items);
  bool get isEmpty => _items.isEmpty;
  int get totalItems => _items.fold(0, (sum, i) => sum + i.quantity);
  double get totalPrice => _items.fold(0.0, (sum, i) => sum + i.subtotal);

  // Tambah ke keranjang. Menu yang sama dengan level pedas yang sama digabung.
  void add(MenuModel menu, int quantity, int spiceLevel) {
    final index = _items.indexWhere(
      (i) => i.menu.id == menu.id && i.spiceLevel == spiceLevel,
    );

    if (index >= 0) {
      var baru = _items[index].quantity + quantity;
      if (baru > 99) baru = 99;
      _items[index].quantity = baru;
    } else {
      _items.add(CartItem(menu: menu, quantity: quantity, spiceLevel: spiceLevel));
    }
    notifyListeners();
  }

  void increase(CartItem item) {
    if (item.quantity < 99) {
      item.quantity++;
      notifyListeners();
    }
  }

  // Kalau jumlah tinggal 1 lalu dikurangi, item dihapus
  void decrease(CartItem item) {
    if (item.quantity > 1) {
      item.quantity--;
    } else {
      _items.remove(item);
    }
    notifyListeners();
  }

  void remove(CartItem item) {
    _items.remove(item);
    notifyListeners();
  }

  void clear() {
    _items.clear();
    notifyListeners();
  }
}