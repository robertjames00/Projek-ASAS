import 'package:flutter/material.dart';

// Menampilkan foto menu. Kalau tidak ada foto atau gagal dimuat,
// tampilkan gambar pengganti supaya tampilan tidak rusak.
class MenuImage extends StatelessWidget {
  final String? url;
  final BoxFit fit;

  const MenuImage({super.key, required this.url, this.fit = BoxFit.cover});

  Widget _placeholder() {
    return Container(
      color: Colors.orange.shade50,
      child: Center(
        child: Icon(
          Icons.ramen_dining,
          size: 48,
          color: Colors.deepOrange.shade200,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (url == null || url!.isEmpty) return _placeholder();

    return Image.network(
      url!,
      fit: fit,
      loadingBuilder: (context, child, progress) {
        if (progress == null) return child;
        return const Center(child: CircularProgressIndicator(strokeWidth: 2));
      },
      errorBuilder: (context, error, stack) => _placeholder(),
    );
  }
}