class MenuModel {
  final int id;
  final int categoryId;
  final String name;
  final String? description;
  final double price;
  final String? image;
  final bool isAvailable;

  MenuModel({
    required this.id,
    required this.categoryId,
    required this.name,
    this.description,
    required this.price,
    this.image,
    required this.isAvailable,
  });

  factory MenuModel.fromJson(Map<String, dynamic> json) {
    return MenuModel(
      id: json['id'],
      categoryId: json['category_id'],
      name: json['name'],
      description: json['description'],
      // Server mengirim harga sebagai teks ("20000.00"), jadi diubah ke angka
      price: double.parse(json['price'].toString()),
      image: json['image'],
      // Database menyimpan 1 atau 0
      isAvailable: json['is_available'] == 1 || json['is_available'] == true,
    );
  }

  // Contoh hasil: Rp20.000
  String get priceText {
    final angka = price.toInt().toString().replaceAllMapped(
          RegExp(r'\B(?=(\d{3})+(?!\d))'),
          (match) => '.',
        );
    return 'Rp$angka';
  }
}