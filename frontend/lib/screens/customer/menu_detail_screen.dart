import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/cart_item.dart';
import '../../models/menu.dart';
import '../../providers/cart_provider.dart';
import '../../widgets/menu_image.dart';

class MenuDetailScreen extends StatefulWidget {
  final MenuModel menu;

  const MenuDetailScreen({super.key, required this.menu});

  @override
  State<MenuDetailScreen> createState() => _MenuDetailScreenState();
}

class _MenuDetailScreenState extends State<MenuDetailScreen> {
  int _quantity = 1;
  int _spice = 0;

  bool get _hasSpice => widget.menu.categoryId == kategoriMieId;

  void _addToCart() {
    context.read<CartProvider>().add(
          widget.menu,
          _quantity,
          _hasSpice ? _spice : 0,
        );

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${widget.menu.name} ditambahkan ke keranjang'),
        backgroundColor: Colors.green,
      ),
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final menu = widget.menu;

    return Scaffold(
      appBar: AppBar(title: Text(menu.name)),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AspectRatio(
              aspectRatio: 4 / 3,
              child: MenuImage(url: menu.image),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    menu.name,
                    style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    menu.priceText,
                    style: const TextStyle(
                      fontSize: 22,
                      color: Colors.deepOrange,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Chip(
                    label: Text(menu.isAvailable ? 'Tersedia' : 'Habis'),
                    backgroundColor:
                        menu.isAvailable ? Colors.green.shade100 : Colors.red.shade100,
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Deskripsi',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    (menu.description == null || menu.description!.isEmpty)
                        ? 'Belum ada deskripsi untuk menu ini.'
                        : menu.description!,
                  ),
                  if (_hasSpice && menu.isAvailable) ...[
                    const SizedBox(height: 20),
                    const Text(
                      'Level Pedas',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    const Text(
                      '0 = tidak pedas, 5 = sangat pedas',
                      style: TextStyle(color: Colors.grey, fontSize: 12),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: [
                        for (var level = 0; level <= 5; level++)
                          ChoiceChip(
                            label: Text('$level'),
                            selected: _spice == level,
                            onSelected: (_) => setState(() => _spice = level),
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: menu.isAvailable
              ? Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.remove_circle_outline),
                      onPressed: _quantity > 1
                          ? () => setState(() => _quantity--)
                          : null,
                    ),
                    Text('$_quantity', style: const TextStyle(fontSize: 18)),
                    IconButton(
                      icon: const Icon(Icons.add_circle_outline),
                      onPressed: _quantity < 99
                          ? () => setState(() => _quantity++)
                          : null,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: SizedBox(
                        height: 48,
                        child: ElevatedButton(
                          onPressed: _addToCart,
                          child: Text(
                            'Tambah • ${formatRupiah(menu.price * _quantity)}',
                          ),
                        ),
                      ),
                    ),
                  ],
                )
              : const SizedBox(
                  height: 48,
                  child: Center(child: Text('Menu ini sedang habis')),
                ),
        ),
      ),
    );
  }
}