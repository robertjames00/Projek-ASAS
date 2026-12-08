import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart'; // Tambahkan ini

import '../../models/menu.dart';
import '../../models/category.dart';
import '../../providers/auth_provider.dart';
import '../../services/menu_service.dart';

class MenuFormScreen extends StatefulWidget {
  final MenuModel? menu;

  const MenuFormScreen({super.key, this.menu});

  @override
  State<MenuFormScreen> createState() => _MenuFormScreenState();
}

class _MenuFormScreenState extends State<MenuFormScreen> {
  final formKey = GlobalKey<FormState>();

  late TextEditingController nameController;
  late TextEditingController priceController;
  late TextEditingController descriptionController;

  List<CategoryModel> categories = [];
  int? selectedCategoryId;

  bool isAvailable = true;
  bool isSaving = false;
  bool isLoadingCategories = true;
  String? categoryError;

  // State untuk Gambar
  File? selectedImage;
  String? existingImageUrl; // Untuk menampilkan gambar lama saat edit

  bool get isEdit => widget.menu != null;

  @override
  void initState() {
    super.initState();

    final menu = widget.menu;

    nameController = TextEditingController(text: menu?.name ?? '');
    priceController = TextEditingController(
      text: menu?.price.toStringAsFixed(0) ?? '',
    );
    descriptionController = TextEditingController(
      text: menu?.description ?? '',
    );

    selectedCategoryId = menu?.categoryId;
    isAvailable = menu?.isAvailable ?? true;
    existingImageUrl = menu?.image; // Ambil URL gambar lama jika edit

    loadCategories();
  }

  @override
  void dispose() {
    nameController.dispose();
    priceController.dispose();
    descriptionController.dispose();
    super.dispose();
  }

  // FUNGSI PILIH GAMBAR DARI GALERI
  Future<void> pickImage() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 80, // Kompresi agar tidak terlalu besar
    );

    if (pickedFile != null) {
      setState(() {
        selectedImage = File(pickedFile.path);
      });
    }
  }

  // MENGAMBIL KATEGORI DARI DATABASE
  Future<void> loadCategories() async {
    final token = context.read<AuthProvider>().token;

    if (token == null) {
      setState(() {
        isLoadingCategories = false;
        categoryError = 'Silakan login kembali';
      });
      return;
    }

    final result = await MenuService.getCategories(token);

    if (!mounted) return;

    setState(() {
      isLoadingCategories = false;

      if (result.success) {
        categories = List<CategoryModel>.from(result.data);

        if (selectedCategoryId != null &&
            !categories.any((c) => c.id == selectedCategoryId)) {
          selectedCategoryId = null;
        }
      } else {
        categoryError = result.message;
      }
    });
  }

  // SIMPAN MENU (DIPERBARUI UNTUK UPLOAD GAMBAR)
  Future<void> saveMenu() async {
    if (!formKey.currentState!.validate()) return;

    if (selectedCategoryId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Silakan pilih kategori')),
      );
      return;
    }

    final token = context.read<AuthProvider>().token;

    if (token == null) return;

    setState(() => isSaving = true);

    final data = <String, dynamic>{
      'name': nameController.text.trim(),
      'category_id': selectedCategoryId,
      'price': double.parse(priceController.text.trim()),
      'description': descriptionController.text.trim(),
      'is_available': isAvailable ? 1 : 0,
    };

    // 1. Simpan/Update Data Menu
    final result = isEdit
        ? await MenuService.updateMenu(token, widget.menu!.id, data)
        : await MenuService.createMenu(token, data);

    if (!mounted) return;

    if (result.success) {
      // 2. Jika berhasil simpan data, dan ada gambar baru yang dipilih, upload gambarnya
      if (selectedImage != null) {
        // Ambil ID menu (jika tambah baru, ID didapat dari response backend)
        final int menuId = isEdit ? widget.menu!.id : result.data['id']; 
        
        final uploadResult = await MenuService.uploadMenuImage(
          token,
          menuId,
          selectedImage!.path,
        );

        if (!mounted) return;

        if (!uploadResult.success) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Menu disimpan, tapi gagal upload foto: ${uploadResult.message}')),
          );
        }
      }

      setState(() => isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result.message)),
      );
      Navigator.pop(context, true);
      
    } else {
      setState(() => isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result.message)),
      );
    }
  }

  // INPUT FIELD
  Widget buildField({
    required String label,
    required TextEditingController controller,
    required String hint,
    TextInputType keyboardType = TextInputType.text,
    int maxLines = 1,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          maxLines: maxLines,
          decoration: InputDecoration(
            hintText: hint,
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          validator: (value) {
            if (value == null || value.trim().isEmpty) {
              return '$label wajib diisi';
            }
            if (label == 'Harga') {
              final price = double.tryParse(value.trim());
              if (price == null || price <= 0) {
                return 'Harga harus lebih dari 0';
              }
            }
            return null;
          },
        ),
      ],
    );
  }

  // DROPDOWN KATEGORI
  Widget buildCategoryDropdown() {
    if (isLoadingCategories) {
      return const Center(child: CircularProgressIndicator());
    }
    if (categoryError != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(categoryError!, style: const TextStyle(color: Colors.red)),
          TextButton(onPressed: loadCategories, child: const Text('Coba Muat Ulang')),
        ],
      );
    }

    return DropdownButtonFormField<int>(
      value: selectedCategoryId,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: 'Kategori Menu',
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      hint: const Text('Pilih kategori'),
      items: categories.map((category) {
        return DropdownMenuItem<int>(
          value: category.id,
          child: Text(category.name),
        );
      }).toList(),
      onChanged: (value) {
        setState(() {
          selectedCategoryId = value;
        });
      },
      validator: (value) {
        if (value == null) {
          return 'Kategori wajib dipilih';
        }
        return null;
      },
    );
  }

  // UI UNTUK GAMBAR
  Widget buildImagePicker() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Foto Menu',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        GestureDetector(
          onTap: pickImage,
          child: Container(
            height: 150,
            width: double.infinity,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey.shade300),
            ),
            child: selectedImage != null
                // Tampilkan gambar baru yang dipilih
                ? ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.file(selectedImage!, fit: BoxFit.cover),
                  )
                // Tampilkan gambar lama dari server (jika edit)
                : existingImageUrl != null && existingImageUrl!.isNotEmpty
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.network(
                          existingImageUrl!,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) =>
                              const Center(child: Text('Gagal memuat gambar')),
                        ),
                      )
                    // Tampilan jika belum ada gambar
                    : const Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.add_a_photo, size: 40, color: Colors.grey),
                          SizedBox(height: 8),
                          Text('Pilih Foto', style: TextStyle(color: Colors.grey)),
                        ],
                      ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFF8F3),
      appBar: AppBar(
        title: Text(isEdit ? 'Edit Menu' : 'Tambah Menu'),
        backgroundColor: Colors.deepOrange,
        foregroundColor: Colors.white,
      ),
      body: Form(
        key: formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            buildField(
              label: 'Nama Menu',
              controller: nameController,
              hint: 'Contoh: Mie Aceh',
            ),
            const SizedBox(height: 18),
            
            // TAMBAHKAN UI GAMBAR DI SINI
            buildImagePicker(),
            const SizedBox(height: 18),

            const Text(
              'Kategori',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            buildCategoryDropdown(),
            const SizedBox(height: 18),

            buildField(
              label: 'Harga',
              controller: priceController,
              hint: 'Contoh: 20000',
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 18),

            buildField(
              label: 'Deskripsi',
              controller: descriptionController,
              hint: 'Deskripsi makanan...',
              maxLines: 4,
            ),
            const SizedBox(height: 18),

            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text(
                'Menu tersedia',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: const Text(
                'Aktifkan jika menu bisa dipesan pelanggan',
              ),
              activeThumbColor: Colors.deepOrange,
              value: isAvailable,
              onChanged: (value) {
                setState(() => isAvailable = value);
              },
            ),
            const SizedBox(height: 25),

            SizedBox(
              height: 52,
              child: ElevatedButton(
                onPressed: isSaving || isLoadingCategories || categoryError != null
                    ? null
                    : saveMenu,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.deepOrange,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: isSaving
                    ? const CircularProgressIndicator(color: Colors.white)
                    : Text(
                        isEdit ? 'Simpan Perubahan' : 'Simpan Menu',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}